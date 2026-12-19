## 6. Application design and transactions

### 6.1 Architecture, least-privilege connections and SQL injection defense

The Phase 4 web application (`app/`) is a server-rendered Flask application using raw, parameterized SQL through PyMySQL (`autocommit=False`). Database credentials (`STUDENT_DB_USER`, `TEACHER_DB_USER`, their passwords, and `FLASK_SECRET_KEY`) are read from `.env` via `python-dotenv` and are never stored in code or Git.

Per-request database access is managed by `get_db()` in `app/db.py`: requests from a signed-in teacher (`session['user_type'] == 'T'`) connect as `teacher_user` (`teacher_role`), while student requests and pre-login requests connect as `student_user` (`student_role`), never as `root`. On request teardown, `close_db()` rolls back any uncommitted transaction and closes the connection. Routes are guarded by `@login_required`, `@teacher_required` and `@student_required` (returning HTTP 403 on role mismatch), and `_course_for_user()` returns HTTP 404 when a user requests a course they neither teach nor take.

Every query passes user input as `%s` parameters rather than string concatenation. During login (`app/auth.py`), the password is SHA-256 hashed in Python and passed to `CALL sp_login(%s, %s)`. Entering `' OR '1'='1` into both fields fails with *"Invalid e-mail address or password."* because PyMySQL binds both arguments as string literals (`docs/screenshots/phase4/01`–`02`).

![SQL injection attempt rejected on the login page](../screenshots/phase4/01_login_injection_rejected.png){: .small }

### 6.2 Implemented CRUD workflows across all six use cases

All templates extend `app/templates/base.html` and share `app/static/style.css`:

| Operation | Routes and database mechanism | Business rules / audit |
|---|---|---|
| **Read** | `/courses` (`teaches`/`enrollment`, `fn_course_average`), `/courses/<id>` (`v_class_grades`, `v_upcoming_deadlines`, `v_public_user`, `v_poll_results`), `/my-grades` (`sp_student_work`), `/discussions` (`sp_student_threads`, `sp_thread_view`) | Role-isolated views & definer procedures hide emails, hashes and other students' work |
| **Insert** | `/courses/new` (`sp_create_course`), `/courses/<id>/assignments/new`, `/courses/<id>/students`, `/grades/<id>/discussion` (`sp_open_thread`), `/polls/<id>/vote` (`INSERT INTO vote`) | BR9 (open poll + enrolled student), BR12 (course + `teaches`), BR13 |
| **Insert / Update** | `/assignments/<id>/submit` (`sp_submit_assignment`), `/assignments/<id>/grades` (`INSERT`/`UPDATE` on `grade` + `grade_audit` view), `/discussions/<id>/messages` (`sp_post_message`), `/discussions/<id>/resolve` | BR2–BR4 (submission window & freeze), BR5–BR6 (`score ≤ max_points`, course teacher), `trg_grade_audit` |
| **Delete** | `/courses/<id>/students/<student_id>/remove` (`DELETE FROM enrollment WHERE course_id = %s AND student_id = %s`) | `@teacher_required`, course ownership check, `teacher_role` `DELETE` on `enrollment` |

On `/assignments/<id>/grades`, any `BR5` or `BR6` trigger error causes `conn.rollback()` and displays the database message via `flash()` and next to the rejected score field, while valid updates automatically populate the **Grade audit log** table via `trg_grade_audit` (`docs/screenshots/phase4/13`–`15`). On `/courses/<id>`, student voting inserts directly into `vote` so `trg_vote_before_insert` rejects closed or unenrolled polls with `BR9` (`docs/screenshots/phase4/18`–`20`).

### 6.3 Multi-step poll creation transaction (`COMMIT` and `ROLLBACK`)

Because `get_db()` opens connections with `autocommit=False`, `POST /courses/<id>/polls` (`create_poll` in `app/app.py`) executes poll creation as an explicit multi-step transaction:

1. Execute `INSERT INTO poll (course_id, created_by, question, closes_at) VALUES (%s, %s, %s, %s)` and retrieve `poll_id = cur.lastrowid`.
2. For each non-empty option entered in the Polls panel, execute `INSERT INTO poll_option (poll_id, option_no, option_text) VALUES (%s, %s, %s)`.
3. Enforce **BR10**: if fewer than two non-empty options were provided (`len(clean_options) < 2`), call `conn.rollback()` so both the `poll` row and any inserted `poll_option` row are discarded, and show the BR10 error on the form (`docs/screenshots/phase4/16_poll_rollback_br10.png`). Any constraint failure (`ck_poll_question`, `ck_poll_closes`, `uq_poll_option_text`) also triggers `conn.rollback()`.
4. Otherwise call `conn.commit()`, persisting the poll and all options atomically and displaying the new `Open` poll from `v_poll_results` (`17_poll_created_commit.png`), after which enrolled students can vote once (`20_student_vote_success.png`).

![Student vote recorded on an open poll via v_poll_results](../screenshots/phase4/20_student_vote_success.png){: .small }
