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

`06`, `08`, `28` and `30` were recaptured on 19 December 2026 after forms stopped repeating their error as a flash message: a form that is shown again with an error now shows it once, under the field it is about.

A course the user neither teaches nor takes answers 404, and a teacher who opens a submission URL gets 403 (`@student_required`).

## Index bonus (`sql/07_index.sql`)

Captured in the `mysql` client on the same server, with `ANALYZE TABLE submission` run before each EXPLAIN.

| Image | What it shows |
|-------|---------------|
| [11_index_explain_before.png](11_index_explain_before.png) | No index on `submission.submitted_at`: `WHERE submitted_at >= '2026-11-10'` is a full table scan (`type = ALL`, `key = NULL`, 288 rows examined) |
| [12_index_explain_after.png](12_index_explain_after.png) | After `CREATE INDEX idx_submission_submitted_at ON submission (submitted_at)`: the same query is a range scan on the new index (`type = range`, 2 rows examined), and it returns the same two rows |

## Grading, poll transaction, voting and enrollment removal

Captured on 17 December 2026 in headless Microsoft Edge at 1366 px width, with the Flask app from `app/` on a clean MySQL server after `01` → `07`.

| Image | What it shows |
|-------|---------------|
| [13_grades_list.png](13_grades_list.png) | `/assignments/2/grades` as teacher Ayşe Demir (`teacher_user`): graded (1–15) and waiting (16–30) submissions with summary counts from `v_class_grades` |
| [14_grade_br5_rejected.png](14_grade_br5_rejected.png) | Submitting score `120` (> `max_points = 100`) for submission #16: `trg_grade_before_insert` raises `BR5`, the app rolls back and displays the error on the form |
| [15_grade_saved_and_updated_audit.png](15_grade_saved_and_updated_audit.png) | Inserting a new grade for submission #16 (`88`) and updating submission #1 (`72.00` → `95.00`): `trg_grade_audit` automatically logs the change in `grade_audit`, shown in the Grade audit log table |
| [16_poll_rollback_br10.png](16_poll_rollback_br10.png) | Creating a poll on `/courses/1` with only 1 option: the `INSERT INTO poll` and `INSERT INTO poll_option` run inside one transaction, then `ROLLBACK` runs because fewer than 2 options were provided (BR10) |
| [17_poll_created_commit.png](17_poll_created_commit.png) | Creating a poll with 3 options commits the transaction and displays the new `Open` poll from `v_poll_results` |
| [18_student_poll_vote_form.png](18_student_poll_vote_form.png) | `/courses/1` as student Ahmet Yılmaz (`student_user`): the new `Open` poll with radio buttons and a Vote button, and the closed midterm poll below |
| [19_student_vote_br9_rejected.png](19_student_vote_br9_rejected.png) | Submitting a vote to closed poll #1: `trg_vote_before_insert` raises `BR9`, the app rolls back and flashes the error |
| [20_student_vote_success.png](20_student_vote_success.png) | Casting a vote on the open poll (`INSERT INTO vote`): `v_poll_results` updates to `1` vote (`100.0%`) and marks the choice with `Your vote` |
| [21_teacher_remove_student.png](21_teacher_remove_student.png) | Teacher removes İrem Coşar from SE 2230 (`DELETE FROM enrollment`): the confirmation dialog is accepted, the row is deleted, and the student count drops from 32 to 31 |

## Student grades, grade discussions, course and assignment creation

Rendered from the pages the Flask app in `app/` returns (HTML and `app/static/style.css`, printed with WeasyPrint at 1366 px width instead of a browser), on a clean MySQL 8.0.46 server after `01` → `07`.

| Image | What it shows |
|-------|---------------|
| [22_student_my_grades.png](22_student_my_grades.png) | `/my-grades` as student Ahmet Yılmaz (`student_user`): every published assignment of his six course offerings with his own status, score, percentage and feedback, from `sp_student_work` (`student_role` has no SELECT on `submission` or `grade`); each graded row links to “Ask about this grade” |
| [23_student_ask_about_grade.png](23_student_ask_about_grade.png) | `/grades/1/discussion` as Ahmet Yılmaz: his ER Diagram score (61 / 100) and feedback, and the form for a question or regrade request |
| [24_student_thread_opened.png](24_student_thread_opened.png) | After sending a regrade request: `sp_open_thread` stored the thread and message 1 in one transaction; the thread is `Open` and the student can reply |
| [25_teacher_discussions.png](25_teacher_discussions.png) | `/discussions` as teacher Ayşe Demir (`teacher_user`): threads of the courses she teaches, open first; the new request shows `Needs reply` because the student wrote last |
| [26_teacher_thread_reply.png](26_teacher_thread_reply.png) | The teacher answers: `sp_post_message` gives the reply `message_no` 2 (BR11); the page offers “Mark as resolved” and a link to the assignment's grades |
| [27_student_resolved_br13.png](27_student_resolved_br13.png) | After the teacher resolved the thread, the student tries to write again: `trg_message_before_insert` raises `BR13`, the app rolls back and shows the error; the reply form is gone |
| [28_teacher_new_course.png](28_teacher_new_course.png) | `/courses/new` as teacher Ayşe Demir: she tries to open SE 2230 again in 2026-2027 Fall; `sp_create_course` hits `uq_course_offering`, rolls back and the app shows the error next to the field |
| [29_teacher_course_created.png](29_teacher_course_created.png) | After creating SE 4410 Advanced Database Topics for 2026-2027 Spring: `sp_create_course` inserted the course and her `teaches` row in one transaction (BR12), so she lands on its course page as its teacher |
| [30_teacher_assignment_due_rejected.png](30_teacher_assignment_due_rejected.png) | `/courses/<id>/assignments/new` with a due date in the past: the `ck_assignment_due` CHECK constraint rejects it and the form keeps what she typed |
| [31_teacher_assignment_published.png](31_teacher_assignment_published.png) | The same assignment with a due date of 20 Jan 2027: it is published with `published_by` from the session and appears as `Open` on the course page |
| [32_teacher_student_enrolled.png](32_teacher_student_enrolled.png) | The teacher enrolls Ahmet Yılmaz from the “Enroll a student” list, which shows only students who are not in the course yet; the student list and the submitted count update |
