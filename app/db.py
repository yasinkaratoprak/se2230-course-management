"""Database access for the web application.

Every request gets one PyMySQL connection, opened on first use and closed
when the request ends. The MySQL account depends on who is logged in:

* teacher (session['user_type'] == 'T')  -> TEACHER_DB_USER (teacher_role)
* student, or nobody logged in yet       -> STUDENT_DB_USER (student_role)

Both accounts are the limited users created by sql/05_roles.sql. The
application never connects as root, and the credentials come from the
environment (.env in the repository root), never from the code.

autocommit is off: call conn.commit() after a successful write and
conn.rollback() when something fails. Rows come back as dictionaries.

Always pass user input as parameters:

    cur.execute("SELECT * FROM course WHERE course_id = %s", (course_id,))

Never build SQL with f-strings, % or + on user input.
"""
import os

import pymysql
import pymysql.cursors
from flask import g, session

# user_type -> (environment variable with the user, ... with the password)
_ACCOUNTS = {
    "S": ("STUDENT_DB_USER", "STUDENT_DB_PASSWORD"),
    "T": ("TEACHER_DB_USER", "TEACHER_DB_PASSWORD"),
}


def _setting(name, default=None):
    value = os.environ.get(name, default)
    if value is None or value == "":
        raise RuntimeError(
            f"{name} is not set. Copy .env.example to .env in the repository "
            "root and fill in the values."
        )
    return value


def _connect(user_type):
    user_var, password_var = _ACCOUNTS[user_type]
    return pymysql.connect(
        host=_setting("DB_HOST", "localhost"),
        port=int(_setting("DB_PORT", "3306")),
        database=_setting("DB_NAME", "se2230_course_management"),
        user=_setting(user_var),
        password=_setting(password_var),
        charset="utf8mb4",
        cursorclass=pymysql.cursors.DictCursor,
        autocommit=False,
    )


def get_db(user_type=None):
    """Return this request's connection.

    Without an argument the logged-in user's type decides the MySQL
    account. The login page passes 'S' because nobody is logged in yet.
    """
    if user_type is None:
        user_type = session.get("user_type", "S")
    if user_type not in _ACCOUNTS:
        raise ValueError(f"Unknown user type: {user_type!r}")

    if g.get("db") is not None and g.db_user_type != user_type:
        close_db()
    if g.get("db") is None:
        g.db = _connect(user_type)
        g.db_user_type = user_type
    return g.db


def close_db(exc=None):
    """Close the request's connection. Uncommitted work is rolled back."""
    conn = g.pop("db", None)
    g.pop("db_user_type", None)
    if conn is not None:
        try:
            if exc is not None:
                conn.rollback()
        finally:
            conn.close()


def db_error_message(err):
    """Readable text of a MySQL error, for flash().

    Business-rule triggers raise messages such as
    'BR5: score must not exceed the assignment's max_points'; this
    returns that text without the error code.
    """
    if isinstance(err, pymysql.MySQLError) and len(err.args) > 1:
        return str(err.args[1])
    return str(err)


def init_app(app):
    app.teardown_appcontext(close_db)
