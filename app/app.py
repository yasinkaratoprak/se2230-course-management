"""SE 2230 course-management web application (Phase 4).

Run from this folder with `flask run` after filling in ../.env.

Team pages are added here as routes. Use the shared building blocks:
    from db import get_db, db_error_message
    from auth import login_required, teacher_required, student_required
and make every template extend base.html (see /style-guide).
"""
import os
from pathlib import Path

import pymysql
from dotenv import load_dotenv
from flask import Flask, redirect, render_template, request, session, url_for

load_dotenv(Path(__file__).resolve().parent.parent / ".env")

import db  # noqa: E402  (needs the environment loaded above)
from auth import bp as auth_bp, login_required  # noqa: E402

app = Flask(__name__)

secret_key = os.environ.get("FLASK_SECRET_KEY")
if not secret_key:
    raise RuntimeError(
        "FLASK_SECRET_KEY is not set. Copy .env.example to .env in the "
        "repository root and fill in the values."
    )
app.config.update(
    SECRET_KEY=secret_key,
    SESSION_COOKIE_HTTPONLY=True,
    SESSION_COOKIE_SAMESITE="Lax",
)

db.init_app(app)
app.register_blueprint(auth_bp)

# Left sidebar. Add an entry when you add a page:
#   label  text in the menu
#   path   URL; the entry is highlighted on this path and below it
#   roles  'S' and/or 'T': who sees the entry
NAV_ITEMS = [
    {"label": "Courses", "path": "/courses", "roles": ("S", "T")},
]

ROLE_NAMES = {"S": "Student", "T": "Teacher"}


@app.context_processor
def layout_context():
    user_type = session.get("user_type")
    nav = []
    for item in NAV_ITEMS:
        if user_type in item["roles"]:
            path = item["path"].rstrip("/")
            active = request.path == path or request.path.startswith(path + "/")
            nav.append({**item, "active": active})
    return {
        "nav_items": nav,
        "role_name": ROLE_NAMES.get(user_type, ""),
        "user_name": " ".join(filter(None, (session.get("first_name"), session.get("last_name")))),
    }


@app.route("/")
def index():
    if session.get("user_id"):
        return redirect(url_for("courses"))
    return redirect(url_for("auth.login"))


@app.route("/courses")
@login_required
def courses():
    # Placeholder for the login redirect. The course list itself is built
    # in feature/phase4-courses-submit, which replaces this view.
    return render_template("courses.html")


@app.route("/style-guide")
@login_required
def style_guide():
    return render_template("style_guide.html")


@app.errorhandler(403)
def forbidden(err):
    return render_template(
        "errors/error.html", code=403, title="Access denied",
        message="Your account does not have permission to open this page.",
    ), 403


@app.errorhandler(404)
def not_found(err):
    return render_template(
        "errors/error.html", code=404, title="Page not found",
        message="The page you asked for does not exist or is not available to you.",
    ), 404


# MySQL errors that mean the database cannot be reached or the .env
# settings are wrong (connection refused, access denied, unknown database,
# connection lost).
CONNECTION_ERRORS = {1045, 1049, 2002, 2003, 2005, 2006, 2013}


@app.errorhandler(pymysql.MySQLError)
def database_error(err):
    """Last resort for a MySQL error that a view did not catch.

    Views should catch pymysql.MySQLError themselves, roll back and flash
    db_error_message(err) on their own page.
    """
    code = err.args[0] if err.args else None
    if code in CONNECTION_ERRORS:
        app.logger.error("Database connection failed: %s", err)
        return render_template(
            "errors/error.html", code=503, title="Database unavailable",
            message="The application could not reach the database. Check that "
                    "MySQL is running and that the settings in .env are correct.",
        ), 503
    app.logger.error("Unhandled database error: %s", err)
    return render_template(
        "errors/error.html", code=500, title="The database rejected the request",
        message=db.db_error_message(err),
    ), 500


@app.errorhandler(500)
def server_error(err):
    return render_template(
        "errors/error.html", code=500, title="Something went wrong",
        message="The request could not be completed. Try again, and if it keeps "
                "happening, tell the course staff what you were doing.",
    ), 500
