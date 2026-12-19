"""SE 2230 course-management web application (Phase 4).

Run from this folder with `flask run` after filling in ../.env.

Team pages are added here as routes. Use the shared building blocks:
    from db import get_db, db_error_message
    from auth import login_required, teacher_required, student_required
and make every template extend base.html (see /style-guide).
"""
import os
from datetime import datetime, timedelta
from decimal import Decimal, InvalidOperation
from pathlib import Path

import pymysql
from dotenv import load_dotenv
from flask import (Flask, abort, flash, redirect, render_template, request,
                   session, url_for)

load_dotenv(Path(__file__).resolve().parent.parent / ".env")

import db  # noqa: E402  (needs the environment loaded above)
from auth import (bp as auth_bp, login_required, student_required,  # noqa: E402
                  teacher_required)
from admin import bp as admin_bp  # noqa: E402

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
app.register_blueprint(admin_bp)  # /admin/reset, off unless set in .env

# Left sidebar. Add an entry when you add a page:
#   label  text in the menu
#   path   URL; the entry is highlighted on this path and below it
#   roles  'S' and/or 'T': who sees the entry
NAV_ITEMS = [
    {"label": "Courses", "path": "/courses", "roles": ("S", "T")},
    {"label": "My grades", "path": "/my-grades", "roles": ("S",)},
    {"label": "Discussions", "path": "/discussions", "roles": ("S", "T")},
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


def _default_poll_closes_at():
    return (datetime.now() + timedelta(days=7)).strftime("%Y-%m-%dT23:59")


def _default_poll_form():
    return {
        "question": "",
        "closes_at": _default_poll_closes_at(),
        "options": ["", "", "", ""],
    }


def _load_course_detail_data(cur, course, is_teacher):
    """Fetch assignments, teachers, students (teacher only) and polls for a course."""
    course_id = course["course_id"]
    data = {"assignments": [], "students": [], "not_enrolled": [], "teachers": [], "polls": []}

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

        # Students who can still be enrolled (enroll form).
        cur.execute(
            "SELECT u.user_id, u.student_no, u.first_name, u.last_name "
            "FROM v_public_user u "
            "WHERE u.user_type = 'S' AND NOT EXISTS ("
            "    SELECT 1 FROM enrollment e "
            "    WHERE e.student_id = u.user_id AND e.course_id = %s) "
            "ORDER BY u.last_name, u.first_name",
            (course_id,),
        )
        data["not_enrolled"] = cur.fetchall()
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

    # Aggregated poll results from v_poll_results (BR14 / use case 5).
    cur.execute(
        "SELECT poll_id, question, closes_at, poll_status, "
        "       option_no, option_text, vote_count, vote_percent "
        "FROM v_poll_results "
        "WHERE course_code = %s AND semester = %s "
        "ORDER BY closes_at DESC, poll_id DESC, option_no ASC",
        (course["course_code"], course["semester"]),
    )
    poll_rows = cur.fetchall()

    student_votes = {}
    if not is_teacher:
        cur.execute(
            "SELECT v.poll_id, v.option_no, v.voted_at "
            "FROM vote v "
            "JOIN poll p ON p.poll_id = v.poll_id "
            "WHERE v.student_id = %s AND p.course_id = %s",
            (session["user_id"], course_id),
        )
        for row in cur.fetchall():
            student_votes[row["poll_id"]] = row

    polls_by_id = {}
    for row in poll_rows:
        pid = row["poll_id"]
        if pid not in polls_by_id:
            vote_info = student_votes.get(pid)
            polls_by_id[pid] = {
                "poll_id": pid,
                "question": row["question"],
                "closes_at": row["closes_at"],
                "poll_status": row["poll_status"],
                "user_option_no": vote_info["option_no"] if vote_info else None,
                "user_voted_at": vote_info["voted_at"] if vote_info else None,
                "total_votes": 0,
                "options": [],
            }
        polls_by_id[pid]["total_votes"] += int(row["vote_count"] or 0)
        polls_by_id[pid]["options"].append({
            "option_no": row["option_no"],
            "option_text": row["option_text"],
            "vote_count": row["vote_count"],
            "vote_percent": row["vote_percent"],
        })
    data["polls"] = list(polls_by_id.values())
    return data


@app.route("/courses/<int:course_id>")
@login_required
def course_detail(course_id):
    """Assignments, students and polls of one course."""
    is_teacher = session["user_type"] == "T"
    conn = db.get_db()
    try:
        with conn.cursor() as cur:
            course = _course_for_user(cur, course_id)
            if course is None:
                abort(404)
            data = _load_course_detail_data(cur, course, is_teacher)
        conn.commit()
    except pymysql.MySQLError as err:
        conn.rollback()
        flash(db.db_error_message(err), "error")
        return redirect(url_for("courses"))
    return render_template(
        "course_detail.html",
        course=course,
        is_teacher=is_teacher,
        poll_form=_default_poll_form(),
        poll_error=None,
        **data,
    )


def _student_work(cur, course_id=None):
    """The signed-in student's own work from sp_student_work.

    student_role cannot read submission or grade directly (05_roles.sql),
    so the student's submissions, grades and feedback come from this
    definer procedure, which returns only the rows of the given student.
    One row per published assignment of the student's courses
    (course_id=None: every course).
    """
    cur.callproc("sp_student_work", (session["user_id"], course_id))
    rows = cur.fetchall()
    while cur.nextset():   # read the procedure's final status result
        pass
    return rows


def _assignment_for_submit(cur, assignment_id):
    """The assignment with its course and the student's current submission."""
    cur.execute(
        "SELECT a.assignment_id, a.title, a.description, a.due_date, a.max_points, "
        "       a.published_at, a.due_date >= NOW() AND a.published_at <= NOW() AS is_open, "
        "       c.course_id, c.course_code, c.course_name, "
        "       e.student_id IS NOT NULL AS is_enrolled "
        "FROM assignment a "
        "JOIN course c ON c.course_id = a.course_id "
        "LEFT JOIN enrollment e ON e.course_id = a.course_id AND e.student_id = %s "
        "WHERE a.assignment_id = %s",
        (session["user_id"], assignment_id),
    )
    assignment = cur.fetchone()
    if assignment is None:
        return None
    mine = {}
    if assignment["is_enrolled"]:
        for row in _student_work(cur, assignment["course_id"]):
            if row["assignment_id"] == assignment_id:
                mine = row
                break
    assignment["current_content"] = mine.get("content")
    assignment["last_submitted_at"] = mine.get("last_submitted_at")
    return assignment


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
            if not assignment["is_enrolled"]:
                flash(error, "error")
                return redirect(url_for("courses"))

    return render_template("submit.html", assignment=assignment,
                           content=content, error=error)


@app.route("/my-grades")
@student_required
def my_grades():
    """Use case 6 (student side): the student's own grades and feedback.

    Every published assignment of the student's courses with the student's
    submission, score, feedback and grade discussions, grouped by course.
    The rows come from sp_student_work, because student_role cannot read
    submission or grade directly. ?course=<id> shows one course.
    """
    course_filter = request.args.get("course", type=int)
    conn = db.get_db()
    try:
        with conn.cursor() as cur:
            rows = _student_work(cur, course_filter)
        conn.commit()
    except pymysql.MySQLError as err:
        conn.rollback()
        flash(db.db_error_message(err), "error")
        return redirect(url_for("courses"))
    if course_filter is not None and not rows:
        abort(404)

    courses_by_id = {}
    for row in rows:
        course = courses_by_id.setdefault(row["course_id"], {
            "course_id": row["course_id"],
            "course_code": row["course_code"],
            "course_name": row["course_name"],
            "semester": row["semester"],
            "assignments": [],
        })
        course["assignments"].append(row)
    for course in courses_by_id.values():
        graded = [a for a in course["assignments"] if a["grade_id"] is not None]
        course["graded"] = len(graded)
        course["submitted"] = sum(1 for a in course["assignments"] if a["submission_no"] is not None)
        course["average_percent"] = (
            round(sum(a["score_percent"] for a in graded) / len(graded), 1) if graded else None
        )
    return render_template("my_grades.html", courses=list(courses_by_id.values()),
                           one_course=course_filter is not None)


# ---------------------------------------------------------------------
# Grade discussions (use case 4): a student asks about a grade or asks
# for a regrade, the course's teachers answer, a teacher resolves it.
# Students read and write only through definer procedures
# (sp_student_threads, sp_thread_view, sp_open_thread, sp_post_message);
# the triggers check BR7, BR8 and BR13.
# ---------------------------------------------------------------------

THREAD_TYPES = {"question": "Question", "regrade_request": "Regrade request"}

TEACHER_THREADS_SQL = """
    SELECT t.thread_id, t.subject, t.thread_type, t.status, t.opened_at, t.resolved_at,
           a.assignment_id, a.title AS assignment_title,
           c.course_id, c.course_code, c.course_name,
           u.first_name, u.last_name, st.student_no,
           (SELECT COUNT(*) FROM message m
            WHERE m.thread_id = t.thread_id)            AS message_count,
           (SELECT MAX(m.sent_at) FROM message m
            WHERE m.thread_id = t.thread_id)            AS last_message_at,
           (SELECT m.author_id FROM message m
            WHERE m.thread_id = t.thread_id
            ORDER BY m.message_no DESC LIMIT 1) = t.student_id AS student_wrote_last
    FROM teaches tc
    JOIN course c            ON c.course_id = tc.course_id
    JOIN assignment a        ON a.course_id = c.course_id
    JOIN grade g             ON g.assignment_id = a.assignment_id
    JOIN discussion_thread t ON t.grade_id = g.grade_id
    JOIN v_public_user u     ON u.user_id = t.student_id
    JOIN student st          ON st.user_id = t.student_id
    WHERE tc.teacher_id = %s
    ORDER BY t.status = 'resolved', last_message_at DESC, t.thread_id DESC
"""


def _call_rows(cur, procedure, args):
    """Run a stored procedure and return every result set it sends."""
    cur.callproc(procedure, args)
    results = [cur.fetchall()]
    while cur.nextset():
        results.append(cur.fetchall())
    return results


def _load_thread(cur, thread_id):
    """The thread and its messages if the signed-in user may see them.

    sp_thread_view returns nothing to anyone who is neither the thread's
    student nor a teacher of its course; that answers 404 below, the same
    as a thread that does not exist.
    """
    results = _call_rows(cur, "sp_thread_view", (thread_id, session["user_id"]))
    if not results or not results[0]:
        return None, []
    return results[0][0], (results[1] if len(results) > 1 else [])


@app.route("/discussions")
@login_required
def discussions():
    """Use case 4: the student's own threads, or the threads of every
    course the teacher teaches. Open threads come first."""
    conn = db.get_db()
    try:
        with conn.cursor() as cur:
            if session["user_type"] == "T":
                cur.execute(TEACHER_THREADS_SQL, (session["user_id"],))
                threads = cur.fetchall()
            else:
                threads = _call_rows(cur, "sp_student_threads", (session["user_id"],))[0]
        conn.commit()
    except pymysql.MySQLError as err:
        conn.rollback()
        flash(db.db_error_message(err), "error")
        return redirect(url_for("courses"))
    open_count = sum(1 for t in threads if t["status"] == "open")
    return render_template("discussions.html", threads=threads, open_count=open_count,
                           thread_types=THREAD_TYPES,
                           is_teacher=session["user_type"] == "T")


def _render_thread(thread_id, body="", error=None):
    conn = db.get_db()
    try:
        with conn.cursor() as cur:
            thread, messages = _load_thread(cur, thread_id)
        conn.commit()
    except pymysql.MySQLError as err:
        conn.rollback()
        flash(db.db_error_message(err), "error")
        return redirect(url_for("discussions"))
    if thread is None:
        abort(404)
    if error and thread["status"] != "open":
        # A resolved thread has no reply form to show the error under (BR13).
        flash(error, "error")
        error = None
    return render_template("thread.html", thread=thread, messages=messages,
                           body=body, error=error, thread_types=THREAD_TYPES)


@app.route("/discussions/<int:thread_id>")
@login_required
def thread_detail(thread_id):
    return _render_thread(thread_id)


@app.route("/discussions/<int:thread_id>/messages", methods=["POST"])
@login_required
def post_message(thread_id):
    """Write a message. sp_post_message gives it the next message_no
    (BR11); the triggers allow only the thread's student and the course's
    teachers (BR8) and only while the thread is open (BR13)."""
    body = request.form.get("body", "")
    conn = db.get_db()
    try:
        with conn.cursor() as cur:
            _call_rows(cur, "sp_post_message", (thread_id, session["user_id"], body))
        conn.commit()
    except pymysql.MySQLError as err:
        conn.rollback()
        error = db.db_error_message(err)
        return _render_thread(thread_id, body=body, error=error)
    flash("Message sent.", "success")
    return redirect(url_for("thread_detail", thread_id=thread_id) + "#latest")


@app.route("/discussions/<int:thread_id>/resolve", methods=["POST"])
@teacher_required
def resolve_thread(thread_id):
    """A teacher of the course marks the thread resolved. The UPDATE is
    sent only after sp_thread_view has shown that this teacher teaches the
    thread's course."""
    conn = db.get_db()
    try:
        with conn.cursor() as cur:
            thread, _ = _load_thread(cur, thread_id)
            if thread is None or not thread["viewer_is_teacher"]:
                conn.rollback()
                abort(404)
            cur.execute(
                "UPDATE discussion_thread SET status = 'resolved', resolved_at = NOW() "
                "WHERE thread_id = %s AND status = 'open'",
                (thread_id,),
            )
            changed = cur.rowcount
        conn.commit()
    except pymysql.MySQLError as err:
        conn.rollback()
        flash(db.db_error_message(err), "error")
        return redirect(url_for("thread_detail", thread_id=thread_id))
    if changed:
        flash("Thread marked as resolved. No new messages can be added.", "success")
    else:
        flash("This thread was already resolved.", "info")
    return redirect(url_for("thread_detail", thread_id=thread_id))


@app.route("/grades/<int:grade_id>/discussion", methods=["GET", "POST"])
@student_required
def open_thread(grade_id):
    """A student opens a thread about one of their own grades.

    sp_open_thread stores the thread and its first message in one
    transaction; BR7 (own grade) and BR13 (one open thread per grade) come
    from the triggers. If the grade already has an open thread, the
    student is sent to it.
    """
    conn = db.get_db()
    try:
        with conn.cursor() as cur:
            work = next((row for row in _student_work(cur)
                         if row["grade_id"] == grade_id), None)
        conn.commit()
    except pymysql.MySQLError as err:
        conn.rollback()
        flash(db.db_error_message(err), "error")
        return redirect(url_for("my_grades"))
    if work is None:
        abort(404)
    if work["open_thread_id"] is not None:
        return redirect(url_for("thread_detail", thread_id=work["open_thread_id"]))

    form = {
        "thread_type": "question",
        "subject": f"Question about {work['assignment_title']}",
        "body": "",
    }
    error = None
    if request.method == "POST":
        form = {key: request.form.get(key, "") for key in form}
        if form["thread_type"] not in THREAD_TYPES:
            form["thread_type"] = "question"
        try:
            with conn.cursor() as cur:
                result = _call_rows(cur, "sp_open_thread",
                                    (session["user_id"], grade_id, form["subject"],
                                     form["thread_type"], form["body"]))
            conn.commit()
            thread_id = result[0][0]["thread_id"]
            flash("Your message was sent to the course's teachers.", "success")
            return redirect(url_for("thread_detail", thread_id=thread_id))
        except pymysql.MySQLError as err:
            conn.rollback()
            error = db.db_error_message(err)
            if "ck_thread_subject" in error:
                error = "The subject must not be empty."
    return render_template("new_thread.html", work=work, form=form, error=error,
                           thread_types=THREAD_TYPES)


# ---------------------------------------------------------------------
# Grading (use case 3), course polls (use case 5) and enrollment removal
# ---------------------------------------------------------------------


def _assignment_for_grades(cur, assignment_id):
    """Return the assignment, its course, summary counts and teacher flag."""
    cur.execute(
        "SELECT a.assignment_id, a.title, a.due_date, a.max_points, "
        "       c.course_id, c.course_code, c.course_name, "
        "       t.teacher_id IS NOT NULL AS is_teacher, "
        "       cg.submitted, cg.graded, cg.waiting_for_grade, cg.avg_percent "
        "FROM assignment a "
        "JOIN course c ON c.course_id = a.course_id "
        "LEFT JOIN teaches t ON t.course_id = a.course_id AND t.teacher_id = %s "
        "LEFT JOIN v_class_grades cg ON cg.assignment_id = a.assignment_id "
        "WHERE a.assignment_id = %s",
        (session["user_id"], assignment_id),
    )
    return cur.fetchone()


def _load_assignment_grades(cur, assignment_id):
    """Return every submission (with its current grade) and the audit log."""
    cur.execute(
        "SELECT s.submission_no, s.student_id, s.content, s.file_url, "
        "       COALESCE(s.updated_at, s.submitted_at) AS submitted_at, "
        "       u.student_no, u.first_name, u.last_name, "
        "       g.grade_id, g.score, g.feedback, g.graded_at, g.updated_at "
        "FROM submission s "
        "JOIN v_public_user u ON u.user_id = s.student_id "
        "LEFT JOIN grade g ON g.assignment_id = s.assignment_id "
        "                 AND g.submission_no = s.submission_no "
        "WHERE s.assignment_id = %s "
        "ORDER BY s.submission_no",
        (assignment_id,),
    )
    submissions = cur.fetchall()

    cur.execute(
        "SELECT ga.audit_id, ga.grade_id, g.submission_no, "
        "       u.student_no, u.first_name, u.last_name, "
        "       ga.old_score, ga.new_score, ga.old_feedback, ga.new_feedback, "
        "       ga.changed_by, ga.changed_at "
        "FROM grade_audit ga "
        "JOIN grade g ON g.grade_id = ga.grade_id "
        "JOIN submission s ON s.assignment_id = g.assignment_id "
        "                 AND s.submission_no = g.submission_no "
        "JOIN v_public_user u ON u.user_id = s.student_id "
        "WHERE g.assignment_id = %s "
        "ORDER BY ga.changed_at DESC, ga.audit_id DESC",
        (assignment_id,),
    )
    audits = cur.fetchall()
    return submissions, audits


@app.route("/assignments/<int:assignment_id>/grades", methods=["GET", "POST"])
@teacher_required
def assignment_grades(assignment_id):
    """Use case 3: view submissions and insert or update grades and feedback.

    Teachers who do not teach the course get 404 on GET; a POST still runs
    against the database so trg_grade_before_insert / trg_grade_before_update
    enforce BR5 (score <= max_points) and BR6 (teacher teaches the course).
    Updates trigger trg_grade_audit automatically.
    """
    conn = db.get_db()
    try:
        with conn.cursor() as cur:
            assignment = _assignment_for_grades(cur, assignment_id)
        conn.commit()
    except pymysql.MySQLError as err:
        conn.rollback()
        flash(db.db_error_message(err), "error")
        return redirect(url_for("courses"))

    if assignment is None or (request.method == "GET" and not assignment["is_teacher"]):
        abort(404)

    error_submission_no = None
    error_score = None
    error_feedback = None
    error_message = None

    if request.method == "POST":
        raw_sub_no = request.form.get("submission_no", "").strip()
        raw_score = request.form.get("score", "").strip()
        feedback = request.form.get("feedback", "").strip()

        try:
            submission_no = int(raw_sub_no)
        except ValueError:
            flash("Invalid submission number.", "error")
            return redirect(url_for("assignment_grades", assignment_id=assignment_id))

        parsed_score = None
        if raw_score == "":
            error_message = "Please enter a numeric score."
        else:
            try:
                parsed_score = Decimal(raw_score)
            except InvalidOperation:
                error_message = "Score must be a valid number."

        if error_message is not None:
            error_submission_no = submission_no
            error_score = raw_score
            error_feedback = feedback
            flash(error_message, "error")
        else:
            stored_feedback = feedback if feedback != "" else None
            try:
                with conn.cursor() as cur:
                    cur.execute(
                        "SELECT grade_id FROM grade "
                        "WHERE assignment_id = %s AND submission_no = %s",
                        (assignment_id, submission_no),
                    )
                    existing = cur.fetchone()
                    if existing is None:
                        cur.execute(
                            "INSERT INTO grade (assignment_id, submission_no, teacher_id, score, feedback) "
                            "VALUES (%s, %s, %s, %s, %s)",
                            (assignment_id, submission_no, session["user_id"],
                             parsed_score, stored_feedback),
                        )
                        action_msg = f"Grade saved for submission #{submission_no}."
                    else:
                        cur.execute(
                            "UPDATE grade SET score = %s, feedback = %s, teacher_id = %s "
                            "WHERE grade_id = %s",
                            (parsed_score, stored_feedback, session["user_id"],
                             existing["grade_id"]),
                        )
                        action_msg = f"Grade updated for submission #{submission_no}."
                conn.commit()
                flash(action_msg, "success")
                return redirect(url_for("assignment_grades", assignment_id=assignment_id))
            except pymysql.MySQLError as err:
                conn.rollback()
                error_message = db.db_error_message(err)
                flash(error_message, "error")
                if not assignment["is_teacher"]:
                    return redirect(url_for("courses"))
                error_submission_no = submission_no
                error_score = raw_score
                error_feedback = feedback

    try:
        with conn.cursor() as cur:
            assignment = _assignment_for_grades(cur, assignment_id)
            submissions, audits = _load_assignment_grades(cur, assignment_id)
        conn.commit()
    except pymysql.MySQLError as err:
        conn.rollback()
        flash(db.db_error_message(err), "error")
        return redirect(url_for("courses"))

    return render_template(
        "grades.html",
        assignment=assignment,
        submissions=submissions,
        audits=audits,
        error_submission_no=error_submission_no,
        error_score=error_score,
        error_feedback=error_feedback,
        error_message=error_message,
    )


@app.route("/courses/<int:course_id>/polls", methods=["POST"])
@teacher_required
def create_poll(course_id):
    """Use case 5: create a poll and its options in a single transaction.

    Inserts the poll row and then each option row in one transaction.
    If fewer than 2 non-empty options are provided (BR10), the transaction
    is explicitly rolled back so neither the poll nor any option is saved.
    """
    conn = db.get_db()
    try:
        with conn.cursor() as cur:
            course = _course_for_user(cur, course_id)
            if course is None:
                abort(404)
    except pymysql.MySQLError as err:
        conn.rollback()
        flash(db.db_error_message(err), "error")
        return redirect(url_for("courses"))

    question = request.form.get("question", "").strip()
    raw_closes_at = request.form.get("closes_at", "").strip()
    raw_options = request.form.getlist("options")
    clean_options = [opt.strip() for opt in raw_options if opt.strip()]

    poll_form = {
        "question": question,
        "closes_at": raw_closes_at or _default_poll_closes_at(),
        "options": raw_options if len(raw_options) >= 4 else raw_options + [""] * (4 - len(raw_options)),
    }
    poll_error = None

    if not raw_closes_at:
        conn.rollback()
        poll_error = "Please choose a closing date and time."
        flash(poll_error, "error")
    else:
        closes_at_sql = raw_closes_at.replace("T", " ")
        if len(closes_at_sql) == 16:
            closes_at_sql += ":00"
        try:
            with conn.cursor() as cur:
                cur.execute(
                    "INSERT INTO poll (course_id, created_by, question, closes_at) "
                    "VALUES (%s, %s, %s, %s)",
                    (course_id, session["user_id"], question, closes_at_sql),
                )
                poll_id = cur.lastrowid

                for option_no, option_text in enumerate(clean_options, start=1):
                    cur.execute(
                        "INSERT INTO poll_option (poll_id, option_no, option_text) "
                        "VALUES (%s, %s, %s)",
                        (poll_id, option_no, option_text),
                    )

                if len(clean_options) < 2:
                    conn.rollback()
                    poll_error = (
                        "BR10: a poll must have at least two options. "
                        "Transaction rolled back (neither the poll nor its options were saved)."
                    )
                    flash(poll_error, "error")
                else:
                    conn.commit()
                    flash("Poll created and committed.", "success")
                    return redirect(url_for("course_detail", course_id=course_id) + "#polls")
        except pymysql.MySQLError as err:
            conn.rollback()
            poll_error = db.db_error_message(err)
            flash(poll_error, "error")

    try:
        with conn.cursor() as cur:
            data = _load_course_detail_data(cur, course, is_teacher=True)
        conn.commit()
    except pymysql.MySQLError as err:
        conn.rollback()
        flash(db.db_error_message(err), "error")
        return redirect(url_for("courses"))

    return render_template(
        "course_detail.html",
        course=course,
        is_teacher=True,
        poll_form=poll_form,
        poll_error=poll_error,
        **data,
    )


@app.route("/polls/<int:poll_id>/vote", methods=["POST"])
@student_required
def vote_poll(poll_id):
    """Use case 5: cast a vote in a poll (INSERT into vote).

    trg_vote_before_insert enforces BR9 (enrolled student and open poll),
    and the primary key (student_id, poll_id) prevents voting twice.
    """
    conn = db.get_db()
    try:
        with conn.cursor() as cur:
            cur.execute(
                "SELECT p.poll_id, p.course_id, e.student_id IS NOT NULL AS is_enrolled "
                "FROM poll p "
                "LEFT JOIN enrollment e ON e.course_id = p.course_id AND e.student_id = %s "
                "WHERE p.poll_id = %s",
                (session["user_id"], poll_id),
            )
            poll = cur.fetchone()
        conn.commit()
    except pymysql.MySQLError as err:
        conn.rollback()
        flash(db.db_error_message(err), "error")
        return redirect(url_for("courses"))

    if poll is None:
        abort(404)

    redirect_target = (
        url_for("course_detail", course_id=poll["course_id"])
        if poll["is_enrolled"]
        else url_for("courses")
    )

    raw_option_no = request.form.get("option_no", "").strip()
    try:
        option_no = int(raw_option_no)
    except ValueError:
        flash("Please select an option before voting.", "error")
        return redirect(redirect_target)

    try:
        with conn.cursor() as cur:
            cur.execute(
                "INSERT INTO vote (student_id, poll_id, option_no) VALUES (%s, %s, %s)",
                (session["user_id"], poll_id, option_no),
            )
        conn.commit()
        flash("Your vote has been recorded.", "success")
    except pymysql.MySQLError as err:
        conn.rollback()
        if err.args and err.args[0] == 1062:
            flash("You have already voted in this poll.", "error")
        else:
            flash(db.db_error_message(err), "error")

    return redirect(redirect_target)


@app.route("/courses/<int:course_id>/students/<int:student_id>/remove", methods=["POST"])
@teacher_required
def remove_student(course_id, student_id):
    """Remove an enrolled student from a course (DELETE from enrollment)."""
    conn = db.get_db()
    try:
        with conn.cursor() as cur:
            course = _course_for_user(cur, course_id)
            if course is None:
                abort(404)
            cur.execute(
                "SELECT first_name, last_name FROM v_public_user WHERE user_id = %s",
                (student_id,),
            )
            student = cur.fetchone()
            cur.execute(
                "DELETE FROM enrollment WHERE course_id = %s AND student_id = %s",
                (course_id, student_id),
            )
            deleted = cur.rowcount
        if deleted == 0:
            conn.rollback()
            flash("Student is not enrolled in this course.", "warning")
        else:
            conn.commit()
            if student:
                flash(
                    f"Removed {student['first_name']} {student['last_name']} from {course['course_code']}.",
                    "success",
                )
            else:
                flash(f"Student removed from {course['course_code']}.", "success")
    except pymysql.MySQLError as err:
        conn.rollback()
        flash(db.db_error_message(err), "error")
    return redirect(url_for("course_detail", course_id=course_id))


# ---------------------------------------------------------------------
# Creating courses and assignments, enrolling students (teachers)
# ---------------------------------------------------------------------

# Constraint names from 01_schema.sql and the text shown for each.
CONSTRAINT_MESSAGES = {
    "uq_course_offering": "This course code is already offered in that semester.",
    "ck_course_code": "The course code must look like SE 2230: 2 to 4 capital letters, a space and 3 or 4 digits.",
    "column 'course_code'": "The course code must look like SE 2230: 2 to 4 capital letters, a space and 3 or 4 digits.",
    "ck_course_name": "The course name must not be empty.",
    "column 'course_name'": "The course name can be at most 100 characters.",
    "ck_course_semester": "The semester must look like 2026-2027 Spring.",
    "uq_assignment_title": "This course already has an assignment with that title.",
    "ck_assignment_title": "The title must not be empty.",
    "column 'title'": "The title can be at most 150 characters.",
    "ck_assignment_points": "Max points must be greater than 0.",
    "column 'max_points'": "Max points must be a number below 10000 with at most two decimals.",
    "ck_assignment_due": "The due date must be after the publish time (now).",
    "fk_assignment_teaches": "You can only publish assignments in courses you teach.",
    "enrollment.PRIMARY": "This student is already enrolled in the course.",
    "fk_enrollment_student": "Choose a student from the list.",
}


def _friendly_db_error(err):
    """The text for a constraint the user can fix, else the database message."""
    message = db.db_error_message(err)
    for name, text in CONSTRAINT_MESSAGES.items():
        if name in message:
            return text
    return message


def _semester_choices():
    """The current academic year's three terms and the next Fall."""
    today = datetime.now()
    year = today.year if today.month >= 9 else today.year - 1
    return [f"{year}-{year + 1} Fall", f"{year}-{year + 1} Spring",
            f"{year}-{year + 1} Summer", f"{year + 1}-{year + 2} Fall"]


@app.route("/courses/new", methods=["GET", "POST"])
@teacher_required
def create_course():
    """A teacher creates a course offering and becomes its teacher.

    sp_create_course inserts the course and the teaches row in one
    transaction (BR12); teacher_role cannot insert either table directly.
    """
    semesters = _semester_choices()
    form = {"course_code": "", "course_name": "", "semester": semesters[0]}
    error = None
    if request.method == "POST":
        form = {key: request.form.get(key, "").strip() for key in form}
        conn = db.get_db()
        try:
            with conn.cursor() as cur:
                result = _call_rows(cur, "sp_create_course",
                                    (session["user_id"], form["course_code"],
                                     form["course_name"], form["semester"]))
            conn.commit()
            course_id = result[0][0]["course_id"]
            flash(f"{form['course_code'].upper()} {form['course_name']} created. "
                  "You are its teacher.", "success")
            return redirect(url_for("course_detail", course_id=course_id))
        except pymysql.MySQLError as err:
            conn.rollback()
            error = _friendly_db_error(err)
    return render_template("course_new.html", form=form, semesters=semesters, error=error)


def _default_due_date():
    """Two weeks from today at 23:59, for the datetime-local input."""
    return (datetime.now() + timedelta(days=14)).strftime("%Y-%m-%dT23:59")


@app.route("/courses/<int:course_id>/assignments/new", methods=["GET", "POST"])
@teacher_required
def create_assignment(course_id):
    """A teacher of the course publishes an assignment.

    The INSERT runs as teacher_user with published_by = the signed-in
    teacher; fk_assignment_teaches makes sure they teach the course, and
    the CHECK constraints check the title, max points and due date.
    """
    conn = db.get_db()
    try:
        with conn.cursor() as cur:
            course = _course_for_user(cur, course_id)
        conn.commit()
    except pymysql.MySQLError as err:
        conn.rollback()
        flash(db.db_error_message(err), "error")
        return redirect(url_for("courses"))
    if course is None:
        abort(404)

    form = {"title": "", "description": "", "due_date": _default_due_date(), "max_points": "100"}
    error = None
    if request.method == "POST":
        form = {key: request.form.get(key, "").strip() for key in form}
        due_date = form["due_date"].replace("T", " ")
        if len(due_date) == 16:
            due_date += ":00"
        try:
            max_points = Decimal(form["max_points"])
        except InvalidOperation:
            max_points = None
        if not form["due_date"]:
            error = "Please choose a due date."
        elif max_points is None:
            error = "Max points must be a number, for example 100 or 12.5."
        else:
            try:
                with conn.cursor() as cur:
                    cur.execute(
                        "INSERT INTO assignment "
                        "(course_id, published_by, title, description, due_date, max_points) "
                        "VALUES (%s, %s, %s, %s, %s, %s)",
                        (course_id, session["user_id"], form["title"],
                         form["description"] or None, due_date, max_points),
                    )
                conn.commit()
                flash(f"{form['title']} published. Students of {course['course_code']} "
                      "can submit until the due date.", "success")
                return redirect(url_for("course_detail", course_id=course_id) + "#assignments")
            except pymysql.MySQLError as err:
                conn.rollback()
                error = _friendly_db_error(err)
    return render_template("assignment_new.html", course=course, form=form, error=error)


@app.route("/courses/<int:course_id>/students", methods=["POST"])
@teacher_required
def enroll_student(course_id):
    """A teacher of the course enrolls a student (INSERT INTO enrollment)."""
    student_id = request.form.get("student_id", type=int)
    conn = db.get_db()
    try:
        with conn.cursor() as cur:
            course = _course_for_user(cur, course_id)
            if course is None:
                conn.rollback()
                abort(404)
            student = None
            if student_id is not None:
                cur.execute(
                    "SELECT first_name, last_name, student_no FROM v_public_user "
                    "WHERE user_id = %s AND user_type = 'S'",
                    (student_id,),
                )
                student = cur.fetchone()
            if student is None:
                conn.rollback()
                flash("Choose a student from the list.", "error")
                return redirect(url_for("course_detail", course_id=course_id) + "#students")
            cur.execute(
                "INSERT INTO enrollment (student_id, course_id) VALUES (%s, %s)",
                (student_id, course_id),
            )
        conn.commit()
        flash(f"Enrolled {student['first_name']} {student['last_name']} ({student['student_no']}) "
              f"in {course['course_code']}.", "success")
    except pymysql.MySQLError as err:
        conn.rollback()
        flash(_friendly_db_error(err), "error")
    return redirect(url_for("course_detail", course_id=course_id) + "#students")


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
