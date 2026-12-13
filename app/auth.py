"""Login, logout and the access decorators.

Neither MySQL role may read app_user, so the password check happens in
the definer procedure sp_login (sql/04_objects.sql). The page connects as
student_user, hashes the password with SHA-256 (as in sql/02_data.sql)
and sends both values to the procedure as query parameters.

After a successful login the session holds:
    session['user_id']     app_user.user_id
    session['user_type']   'S' (student) or 'T' (teacher)
    session['first_name'], session['last_name']   for the top bar
"""
import hashlib
from functools import wraps

import pymysql
from flask import (Blueprint, abort, flash, redirect, render_template,
                   request, session, url_for)

from db import db_error_message, get_db

bp = Blueprint("auth", __name__)

LOGIN_FAILED = "Invalid e-mail address or password."


def hash_password(password):
    return hashlib.sha256(password.encode("utf-8")).hexdigest()


def find_user(email, password):
    """Return the user row from sp_login, or None when nothing matches."""
    conn = get_db("S")
    with conn.cursor() as cur:
        # Both values are parameters: PyMySQL escapes them and MySQL sees
        # them as two strings, so "' OR '1'='1" is just an unknown e-mail.
        cur.execute("CALL sp_login(%s, %s)", (email, hash_password(password)))
        user = cur.fetchone()
        while cur.nextset():   # read the procedure's final status result
            pass
    return user


@bp.route("/login", methods=["GET", "POST"])
def login():
    if session.get("user_id") and request.method == "GET":
        return redirect(url_for("courses"))

    email = ""
    if request.method == "POST":
        email = request.form.get("email", "").strip()
        password = request.form.get("password", "")

        if not email or not password:
            flash("Enter your e-mail address and password.", "error")
        else:
            try:
                user = find_user(email, password)
            except pymysql.MySQLError as err:
                flash(f"Could not sign in: {db_error_message(err)}", "error")
                user = None
            else:
                if user is None:
                    flash(LOGIN_FAILED, "error")

            if user is not None:
                session.clear()
                session["user_id"] = user["user_id"]
                session["user_type"] = user["user_type"]
                session["first_name"] = user["first_name"]
                session["last_name"] = user["last_name"]
                return redirect(url_for("courses"))

    return render_template("login.html", email=email)


@bp.route("/logout", methods=["POST"])
def logout():
    session.clear()
    flash("You have been signed out.", "info")
    return redirect(url_for("auth.login"))


def login_required(view):
    """Any logged-in user. Others are sent to the login page."""
    @wraps(view)
    def wrapped(*args, **kwargs):
        if not session.get("user_id"):
            flash("Please sign in to continue.", "info")
            return redirect(url_for("auth.login"))
        return view(*args, **kwargs)
    return wrapped


def _role_required(user_type):
    def decorator(view):
        @wraps(view)
        @login_required
        def wrapped(*args, **kwargs):
            if session.get("user_type") != user_type:
                abort(403)
            return view(*args, **kwargs)
        return wrapped
    return decorator


teacher_required = _role_required("T")
"""Logged-in teachers only; students get 403."""

student_required = _role_required("S")
"""Logged-in students only; teachers get 403."""
