### 5.3 Views, stored routines and triggers

`sql/04_objects.sql` defines four views, one function, eight stored procedures (one from Phase 3 plus seven Phase 4 definer procedures) and nine triggers, all tested by `sql/tests/04_objects_test.sql` (55 checks in Phase 3, **81/81 passing** with Phase 4).

| Object | Type | Purpose and rules enforced |
|---|---|---|
| `v_public_user` | View | Exposes directory columns while hiding `email`, `password_hash` and `created_at` of `app_user`. |
| `v_class_grades` | View | Class-wide submission, grading, waiting counts and average/min/max scores per assignment. |
| `v_upcoming_deadlines` | View | Open published assignments per enrolled student with `hours_left` and submission status. |
| `v_poll_results` | View | Computes derived `vote_count` and window `vote_percent` per poll option (`0` when unvoted). |
| `fn_course_average(p_course_id)` | Function | Returns a course's average grade as a percentage of `max_points` (`NULL` if no grades exist). |
| `sp_submit_assignment` | Procedure | Locks the `assignment` row (`FOR UPDATE`) to assign `submission_no = MAX + 1` (BR11) or updates an existing submission in one transaction. |
| `sp_login`, `sp_student_work`, `sp_open_thread`, `sp_post_message`, `sp_thread_view`, `sp_student_threads`, `sp_create_course` | Procedures (`DEFINER`) | Added in Phase 4 so shared roles never read `app_user`, other students' grades/threads, or insert `course` without `teaches` (BR12). |

Eight triggers signal `SQLSTATE '45000'` prefixed with the business-rule ID (`BR2`–`BR9`, `BR13`) so the application displays the database reason directly: `trg_submission_before_insert/update` (BR2 enrollment, BR3 window, BR4 immutable after grading), `trg_grade_before_insert/update` (business-rule trigger: BR5 `score ≤ max_points`, BR6 grader teaches course), `trg_thread_before_insert/update` and `trg_message_before_insert` (BR7 thread owner, BR8 author, BR13 one open thread / no message after resolution), and `trg_vote_before_insert` (BR9 enrolled student and open poll). On `AFTER UPDATE ON grade`, `trg_grade_audit` records `old_score`, `new_score`, `old_feedback`, `new_feedback`, teacher IDs, `USER()` and timestamp into `grade_audit`.

![Business-rule trigger BR5 and BR6 on grade](../screenshots/phase3/07_trg_grade_business_rule.png){: .small }

![Grade audit log written by trg_grade_audit](../screenshots/phase3/08_trg_grade_audit.png){: .small }

### 5.4 Roles and least-privilege access control

`sql/05_roles.sql` creates two least-privilege roles—`student_role` (`student_user`) and `teacher_role` (`teacher_user`)—so the web application never connects as `root`:

- **Hidden sensitive data:** Neither role has any privilege on `app_user`. Both read public user fields via `v_public_user` and authenticate through `sp_login`.
- **`student_role`:** Reads courses, assignments, `v_upcoming_deadlines` and `v_poll_results`; submits only via `sp_submit_assignment`; reads own grades/threads only via `sp_student_work`, `sp_student_threads`, `sp_thread_view` and writes via `sp_open_thread` / `sp_post_message` (no direct privilege on `submission`, `grade`, `discussion_thread`, `message` or `grade_audit`). Holds `SELECT, INSERT` on `vote` with **no `UPDATE` or `DELETE`**, enforcing BR14 at privilege level.
- **`teacher_role`:** Reads `v_class_grades`, `v_poll_results`, `grade_audit` and executes `fn_course_average`; inserts/updates `grade` (no `DELETE` on `grade` or `grade_audit`); manages `enrollment` (`SELECT, INSERT, DELETE`), `assignment` (`SELECT, INSERT, UPDATE`), `poll` (`SELECT, INSERT, UPDATE`) and `poll_option` (`SELECT, INSERT`); creates courses only via `sp_create_course` (BR12) and posts messages via `sp_post_message`; has no write access on `vote` (BR14).

`sql/tests/05_roles_test.sh` logs in as both `student_user` and `teacher_user` and verifies allowed and denied (`ERROR 1142` / `ERROR 1370`) operations (**61/61 passing**, up from 32 in Phase 3).

![Role privilege verification summary](../screenshots/phase3/15_roles_test_summary.png){: .small }
