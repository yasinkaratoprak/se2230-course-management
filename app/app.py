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
from flask import (Flask, abort, flash, redirect, render_template, request,
                   session, url_for)

load_dotenv(Path(__file__).resolve().parent.parent / ".env")

import db  # noqa: E402  (needs the environment loaded above)
from auth import bp as auth_bp, login_required, student_required  # noqa: E402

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


@app.template_filter("datetime")
def format_datetime(value):
    """19 Oct 2026, 23:59"""
    if value is None:
        return "–"
    return f"{value.day} {value:%b %Y, %H:%M}"


@app.template_filter("time_left")
def format_time_left(hours):
    """'in 5 hours' below two days, 'in 12 days' above."""
    if hours is None:
        return ""
    if hours < 1:
        return "in less than an hour"
    if hours < 48:
        return f"in {hours} hour{'s' if hours != 1 else ''}"
    return f"in {hours // 24} days"


# ---------------------------------------------------------------------
# Courses, course detail and assignment submission (use cases 2 and 6)
# ---------------------------------------------------------------------

TEACHER_COURSES_SQL = """
    SELECT c.course_id, c.course_code, c.course_name, c.semester,
           (SELECT COUNT(*) FROM enrollment e
            WHERE e.course_id = c.course_id)      AS student_count,
           fn_course_average(c.course_id)         AS average_percent
    FROM teaches t
    JOIN course c ON c.course_id = t.course_id
    WHERE t.teacher_id = %s
    ORDER BY c.semester DESC, c.course_code
"""

STUDENT_COURSES_SQL = """
    SELECT c.course_id, c.course_code, c.course_name, c.semester,
           (SELECT COUNT(*) FROM enrollment e2
            WHERE e2.course_id = c.course_id)     AS student_count,
           (SELECT COUNT(*) FROM v_upcoming_deadlines d
            WHERE d.student_id = e.student_id
              AND d.course_id = c.course_id
              AND d.submission_status = 'not submitted') AS to_submit
    FROM enrollment e
    JOIN course c ON c.course_id = e.course_id
    WHERE e.student_id = %s
    ORDER BY c.semester DESC, c.course_code
"""


@app.route("/courses")
@login_required
def courses():
    """Use case 6: the courses the signed-in user teaches or takes."""
    is_teacher = session["user_type"] == "T"
    conn = db.get_db()
    rows = []
    try:
        with conn.cursor() as cur:
            cur.execute(TEACHER_COURSES_SQL if is_teacher else STUDENT_COURSES_SQL,
                        (session["user_id"],))
            rows = cur.fetchall()
        conn.commit()
    except pymysql.MySQLError as err:
        conn.rollback()
        flash(db.db_error_message(err), "error")
    return render_template("courses.html", courses=rows, is_teacher=is_teacher)


def _course_for_user(cur, course_id):
    """The course row if the signed-in user teaches or takes it, else None.

    A course the user has nothing to do with answers 404, the same as a
    course that does not exist, so its existence is not revealed.
    """
    if session["user_type"] == "T":
        link = "JOIN teaches t ON t.course_id = c.course_id AND t.teacher_id = %s"
    else:
        link = "JOIN enrollment e ON e.course_id = c.course_id AND e.student_id = %s"
    # `link` is one of the two fixed strings above; the values are parameters.
    cur.execute(
        "SELECT c.course_id, c.course_code, c.course_name, c.semester, "
        "       (SELECT COUNT(*) FROM enrollment x "
        "        WHERE x.course_id = c.course_id) AS student_count "
        "FROM course c " + link + " WHERE c.course_id = %s",
        (session["user_id"], course_id),
    )
    return cur.fetchone()


@app.route("/courses/<int:course_id>")
@login_required
def course_detail(course_id):
    """Assignments, students and polls of one course."""
    is_teacher = session["user_type"] == "T"
    conn = db.get_db()
    data = {"assignments": [], "students": [], "teachers": []}
    try:
        with conn.cursor() as cur:
            course = _course_for_user(cur, course_id)
            if course is None:
                abort(404)

            cur.execute(
                "SELECT u.title, u.first_name, u.last_name "
                "FROM teaches t JOIN v_public_user u ON u.user_id = t.teacher_id "
                "WHERE t.course_id = %s ORDER BY u.last_name, u.first_name",
                (course_id,),
            )
            data["teachers"] = cur.fetchall()

            if is_teacher:
                # Class-wide status of every assignment (view v_class_grades).
                cur.execute(
                    "SELECT assignment_id, assignment_title, due_date, max_points, "
                    "       enrolled_students, submitted, graded, waiting_for_grade, "
                    "       avg_percent, due_date > NOW() AS is_open "
                    "FROM v_class_grades WHERE course_id = %s "
                    "ORDER BY due_date, assignment_id",
                    (course_id,),
                )
                data["assignments"] = cur.fetchall()

                # Student list. v_public_user hides e-mail addresses, so the
                # student number identifies each student.
                cur.execute(
                    "SELECT u.user_id, u.student_no, u.first_name, u.last_name, "
                    "       e.enrolled_at "
                    "FROM enrollment e JOIN v_public_user u ON u.user_id = e.student_id "
                    "WHERE e.course_id = %s ORDER BY u.last_name, u.first_name",
                    (course_id,),
                )
                data["students"] = cur.fetchall()
            else:
                # The student's own open assignments (view v_upcoming_deadlines).
                cur.execute(
                    "SELECT assignment_id, assignment_title, due_date, max_points, "
                    "       hours_left, submission_status, last_submitted_at "
                    "FROM v_upcoming_deadlines "
                    "WHERE student_id = %s AND course_id = %s "
                    "ORDER BY due_date, assignment_id",
                    (session["user_id"], course_id),
                )
                data["assignments"] = cur.fetchall()
        conn.commit()
    except pymysql.MySQLError as err:
        conn.rollback()
        flash(db.db_error_message(err), "error")
        return redirect(url_for("courses"))
    return render_template("course_detail.html", course=course,
                           is_teacher=is_teacher, **data)


def _assignment_for_submit(cur, assignment_id):
    """The assignment with its course and the student's current submission."""
    cur.execute(
        "SELECT a.assignment_id, a.title, a.description, a.due_date, a.max_points, "
        "       a.published_at, a.due_date >= NOW() AND a.published_at <= NOW() AS is_open, "
        "       c.course_id, c.course_code, c.course_name, "
        "       e.student_id IS NOT NULL AS is_enrolled, "
        "       s.content AS current_content, "
        "       COALESCE(s.updated_at, s.submitted_at) AS last_submitted_at "
        "FROM assignment a "
        "JOIN course c ON c.course_id = a.course_id "
        "LEFT JOIN enrollment e ON e.course_id = a.course_id AND e.student_id = %s "
        "LEFT JOIN submission s ON s.assignment_id = a.assignment_id AND s.student_id = %s "
        "WHERE a.assignment_id = %s",
        (session["user_id"], session["user_id"], assignment_id),
    )
    return cur.fetchone()


@app.route("/assignments/<int:assignment_id>/submit", methods=["GET", "POST"])
@student_required
def submit_assignment(assignment_id):
    """Use case 2: submit or resubmit the text of an assignment.

    sp_submit_assignment does the insert or update in its own transaction;
    the triggers reject a student who is not enrolled (BR2), a submission
    outside the submission window (BR3) and a change after grading (BR4).
    Their messages are shown as flash errors.
    """
    conn = db.get_db()
    try:
        with conn.cursor() as cur:
            assignment = _assignment_for_submit(cur, assignment_id)
        conn.commit()
    except pymysql.MySQLError as err:
        conn.rollback()
        flash(db.db_error_message(err), "error")
        return redirect(url_for("courses"))

    # Students only see assignments of their own courses. A POST for any
    # other assignment still goes to the database, which refuses it (BR2).
    if assignment is None or (request.method == "GET" and not assignment["is_enrolled"]):
        abort(404)

    content = assignment["current_content"] or ""
    error = None
    if request.method == "POST":
        content = request.form.get("content", "")
        try:
            with conn.cursor() as cur:
                cur.callproc("sp_submit_assignment",
                             (session["user_id"], assignment_id, content))
                result = cur.fetchone()
                while cur.nextset():
                    pass
            conn.commit()
            if result and result["action"] == "updated":
                flash(f"Your submission for {assignment['title']} was updated.", "success")
            else:
                flash(f"{assignment['title']} submitted.", "success")
            return redirect(url_for("course_detail", course_id=assignment["course_id"]))
        except pymysql.MySQLError as err:
            conn.rollback()
            error = db.db_error_message(err)
            flash(error, "error")
            if not assignment["is_enrolled"]:
                return redirect(url_for("courses"))

    return render_template("submit.html", assignment=assignment,
                           content=content, error=error)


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
