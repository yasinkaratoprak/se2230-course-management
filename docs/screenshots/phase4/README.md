# Phase 4 screenshots

## SQL injection demo (login)

Captured on a clean MySQL 8.0.46 server after `01` → `05`, on 13 December 2026, with the Flask app from `app/` connected as `student_user`.

| Image | What it shows |
|-------|---------------|
| [01_login_injection_rejected.png](01_login_injection_rejected.png) | The login page after `' OR '1'='1` was entered as both the e-mail address and the password: the sign-in fails with "Invalid e-mail address or password." |
| [02_sp_login_injection_mysql.png](02_sp_login_injection_mysql.png) | `sp_login` called as `student_user`: the right password returns the user, a wrong password and the injection string return an empty set, and `app_user` itself is denied. The MySQL general log then shows the statement the app sent for the web attempt above: the input arrived as one escaped string literal, so it was compared as data and never ran as SQL. |

Why it fails: `app/auth.py` runs `cur.execute("CALL sp_login(%s, %s)", (email, hash_password(password)))`. PyMySQL sends each value as a quoted, escaped literal, and the password is hashed before it reaches the database, so neither field can change the statement.

The login page image was taken in a browser at `127.0.0.1:5050/login`: the injection string was typed into both fields of the running app and the form was submitted, and the page came back with the error. A browser empties the password field after a failed sign-in, so the same string was typed into it again before the capture to show what both fields contained; the e-mail field keeps the submitted text.

## Course pages and assignment submission

Captured on 17 December 2026 in headless Microsoft Edge at 1366 px width, with the Flask app from `app/` on a clean MySQL 8.0.46 server after `01` → `07`. The sample data is the version in which assignments 9, 10 and 12 close in January 2027, so every core course has an open assignment. The images were taken in this order, so the submission in 07 is the one counted in 10.

| Image | What it shows |
|-------|---------------|
| [03_courses_student.png](03_courses_student.png) | `/courses` as student Ahmet Yılmaz (`student_user`): the courses from `enrollment`, with the open assignments he has not submitted yet (`v_upcoming_deadlines`) |
| [04_course_detail_student.png](04_course_detail_student.png) | `/courses/1` as the same student: the open assignment of SE 2230 with its deadline and a Submit button; no student list for students |
| [05_submit_form.png](05_submit_form.png) | `/assignments/9/submit`: assignment details and the answer form before sending |
| [06_submit_empty_rejected.png](06_submit_empty_rejected.png) | The form sent with only spaces: `sp_submit_assignment` signals "Submission content must not be empty", the app rolls back and shows the message |
| [07_submit_success.png](07_submit_success.png) | The form sent with an answer: the procedure inserts the submission and commits, and the course page shows the assignment as Submitted |
| [08_submit_closed_br3.png](08_submit_closed_br3.png) | Student Hakan Sarı (no submissions) sends an answer to the closed ER Diagram assignment: the BR3 trigger refuses it and the message is shown on the form |
| [09_courses_teacher.png](09_courses_teacher.png) | `/courses` as teacher Ayşe Demir (`teacher_user`): the courses from `teaches` with the student count and `fn_course_average` |
| [10_course_detail_teacher.png](10_course_detail_teacher.png) | `/courses/1` as the same teacher: every assignment from `v_class_grades` (submitted / enrolled, average, grading status) linked to its grades page, and the student list from `enrollment` and `v_public_user`. The list shows the student number because `v_public_user` hides e-mail addresses. The Polls panel is filled by the poll pages. |

A course the user neither teaches nor takes answers 404, and a teacher who opens a submission URL gets 403 (`@student_required`).

## Index bonus (`sql/07_index.sql`)

Captured in the `mysql` client on the same server, with `ANALYZE TABLE submission` run before each EXPLAIN.

| Image | What it shows |
|-------|---------------|
| [11_index_explain_before.png](11_index_explain_before.png) | No index on `submission.submitted_at`: `WHERE submitted_at >= '2026-11-10'` is a full table scan (`type = ALL`, `key = NULL`, 288 rows examined) |
| [12_index_explain_after.png](12_index_explain_after.png) | After `CREATE INDEX idx_submission_submitted_at ON submission (submitted_at)`: the same query is a range scan on the new index (`type = range`, 2 rows examined), and it returns the same two rows |
