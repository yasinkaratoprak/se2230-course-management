"""Hidden admin page that rebuilds the database: /admin/reset.

It is off unless ADMIN_RESET_PASSWORD, RESET_DB_USER and RESET_DB_PASSWORD
are all set in .env; while it is off, the route answers 404 like any
unknown address. It is not linked from the menu.

The page never uses student_user or teacher_user, so their privileges stay
exactly as sql/05_roles.sql sets them. It signs in to MySQL with the
separate reset user from .env and runs the same rebuild as
`scripts/setup_app.py --rebuild-only`: sql/01 to sql/07, then the role
users get the passwords from .env again. The reset user and its grants are
described in README.md (Admin reset page).
"""
import hmac
import os
import secrets
import sys
import threading
from pathlib import Path

from flask import (Blueprint, abort, current_app, flash, redirect,
                   render_template, request, session, url_for)

sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "scripts"))
import setup_app  # noqa: E402  (standard library only, shared with the start scripts)

bp = Blueprint("admin", __name__)

MIN_PASSWORD_LENGTH = 12
CONFIRM_WORD = "RESET"
_reset_lock = threading.Lock()


def _settings():
    """The page's settings, or None while the page is off."""
    password = os.environ.get("ADMIN_RESET_PASSWORD", "")
    user = os.environ.get("RESET_DB_USER", "")
    db_password = os.environ.get("RESET_DB_PASSWORD", "")
    if not (password and user and db_password):
        return None
    if len(password) < MIN_PASSWORD_LENGTH:
        current_app.logger.warning(
            "ADMIN_RESET_PASSWORD is shorter than %d characters, so /admin/reset stays off.",
            MIN_PASSWORD_LENGTH)
        return None
    return {
        "password": password,
        "db_user": user,
        "db_password": db_password,
        "host": os.environ.get("DB_HOST", "localhost"),
        "port": os.environ.get("DB_PORT", ""),
        "mysql_bin": os.environ.get("RESET_MYSQL_BIN", "mysql"),
    }


def _csrf_token():
    token = session.get("admin_reset_csrf")
    if not token:
        token = secrets.token_urlsafe(32)
        session["admin_reset_csrf"] = token
    return token


def _same(given, expected):
    return hmac.compare_digest(given.encode("utf-8"), expected.encode("utf-8"))


def _rebuild(settings):
    """Runs the rebuild; returns None on success or a short error message."""
    admin, error = setup_app.admin_with_password(
        settings["mysql_bin"], settings["db_user"], settings["db_password"],
        host=settings["host"], port=settings["port"] or None)
    if admin is None:
        current_app.logger.error("Admin reset could not sign in to MySQL: %s", error)
        return "The reset user could not sign in to MySQL. See the server log."
    try:
        setup_app.check_server(admin)
        setup_app.rebuild_database(admin, dict(os.environ), skip_show_grants=True)
    except SystemExit:
        # setup_app stops with sys.exit on a MySQL error; the details are in setup.log.
        return "MySQL stopped during the rebuild. The details are in setup.log on the server."
    finally:
        admin.close()
    return None


@bp.route("/admin/reset", methods=["GET", "POST"])
def reset():
    settings = _settings()
    if settings is None:
        abort(404)

    if request.method == "POST":
        token = request.form.get("csrf_token", "")
        if not token or not _same(token, session.get("admin_reset_csrf", "")):
            abort(400)
        if not _same(request.form.get("password", ""), settings["password"]):
            flash("Wrong admin password. Nothing was changed.", "error")
        elif request.form.get("confirm", "").strip() != CONFIRM_WORD:
            flash(f"Type {CONFIRM_WORD} in the confirmation box. Nothing was changed.", "error")
        elif not _reset_lock.acquire(blocking=False):
            flash("A reset is already running. Try again in a minute.", "warning")
        else:
            try:
                error = _rebuild(settings)
            finally:
                _reset_lock.release()
            if error:
                flash(error, "error")
            else:
                current_app.logger.warning("Database rebuilt through /admin/reset from %s",
                                           request.remote_addr)
                session.clear()
                flash("The database was rebuilt from sql/01 to sql/07 with the sample data. "
                      "You have been signed out.", "success")
                return redirect(url_for("auth.login"))

    return render_template("admin_reset.html", csrf_token=_csrf_token(),
                           confirm_word=CONFIRM_WORD)
