## 3. Relational schema

![Relational schema diagram](../relational_schema.png)

`sql/01_schema.sql` creates 14 tables in the database `se2230_course_management`; `sql/04_objects.sql` adds `grade_audit`. Primary keys are **bold**, foreign keys *italic*, `UQ` is an alternate key and `NULL` an optional attribute.

| Relation | Attributes and keys |
|---|---|
| app_user | (**user_id**, user_type, email, password_hash, first_name, last_name, created_at) · UQ(email) · UQ(user_id, user_type) |
| student / teacher | (***user_id***, *user_type*, student_no, enrollment_year) / (***user_id***, *user_type*, title, department) · (user_id, user_type) → app_user |
| course | (**course_id**, course_code, course_name, semester) · UQ(course_code, semester) |
| teaches / enrollment | (***teacher_id***, ***course_id***) / (***student_id***, ***course_id***, enrolled_at) |
| assignment | (**assignment_id**, *course_id*, *published_by*, title, description NULL, due_date, max_points, published_at) · UQ(course_id, title) · (published_by, course_id) → teaches |
| submission | (***assignment_id***, **submission_no**, *student_id*, content NULL, file_url NULL, submitted_at, updated_at NULL) · UQ(assignment_id, student_id) |
| grade | (**grade_id**, *assignment_id*, *submission_no*, *teacher_id*, score, feedback NULL, graded_at, updated_at NULL) · UQ(assignment_id, submission_no) |
| discussion_thread | (**thread_id**, *grade_id*, *student_id*, subject, thread_type, status, opened_at, resolved_at NULL) |
| message | (***thread_id***, **message_no**, *author_id*, body, sent_at) · author_id → app_user |
| poll / poll_option | (**poll_id**, *course_id*, *created_by*, question, created_at, closes_at) · (created_by, course_id) → teaches / (***poll_id***, **option_no**, option_text) · UQ(poll_id, option_text) |
| vote | (***student_id***, ***poll_id***, *option_no*, voted_at) · (poll_id, option_no) → poll_option |

**Mapping decisions.** USER becomes `app_user` (USER is a MySQL keyword) and its composite `full_name` is split. The specialization maps to one table per subtype: the discriminator `user_type` ('S'/'T') lives in `app_user`, each subtype fixes its value with a CHECK and references (user_id, user_type), so no user can be both. Weak entities take the owner key plus their partial key and cascade on the owner's deletion. RECEIVES becomes the NOT NULL, UNIQUE foreign key (assignment_id, submission_no) in `grade`, which makes the link 1:1. Assignments and polls reference `teaches` through (teacher, course), so only a teacher of the course can publish or create them. VOTES becomes `vote` with primary key (student_id, poll_id), which allows one vote per poll, and the foreign key (poll_id, option_no) guarantees that the option belongs to that poll. Other foreign keys keep the default RESTRICT.

**CHECK constraints.** `user_type` ∈ {S, T}; email shape; non-blank names, titles, bodies and options; student number digits and enrollment year 2000–2100; course code (`SE 2230`) and semester (`2026-2027 Fall`) formats; `max_points > 0` and `due_date > published_at`; a submission has content or a file URL (http/https); `score ≥ 0`; `status = 'open'` exactly when `resolved_at` is NULL; `closes_at > created_at`; every `*_no ≥ 1`.

**Business rules beyond constraints.** A CHECK can only read its own row, and MySQL has no assertions, so 14 rules are enforced elsewhere:

| # | Rule | Enforced by |
|---|---|---|
| BR1 | Every user is a student or a teacher | Sample data and its check query; the application has no sign-up |
| BR2–BR3 | Only enrolled students submit, only between publishing and the due date | `trg_submission_before_insert/update` |
| BR4 | A graded submission cannot be edited | `trg_submission_before_update` |
| BR5–BR6 | Score ≤ max points; the grader teaches the course | `trg_grade_before_insert/update` |
| BR7, BR13 | Only the submission owner opens a thread; one open thread per grade; no message in a resolved thread | `trg_thread_before_insert/update`, `trg_message_before_insert` |
| BR8 | A message author is the thread's student or a course teacher | `trg_message_before_insert` |
| BR9 | Only enrolled students vote, while the poll is open | `trg_vote_before_insert` |
| BR10 | A poll has at least two options | The poll-creation transaction in the application |
| BR11 | `submission_no` / `message_no` are the next number | `sp_submit_assignment`, `sp_post_message` (row locks) |
| BR12 | Every course has a teacher | `sp_create_course` inserts the course and `teaches` together |
| BR14 | A vote cannot be changed or withdrawn | No UPDATE/DELETE privilege on `vote` |

`sql/02_data.sql` loads 52 users (32 students, 20 teachers), 20 courses, 192 enrollments, 28 assignments, **288 submissions**, 183 grades, 24 threads with 60 messages and 21 polls with 63 options and 144 votes, and ends with a query per business rule that reports zero violations.
