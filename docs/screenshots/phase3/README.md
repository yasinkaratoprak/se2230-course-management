# Phase 3 result screenshots

Captured on a clean MySQL 8.0.46 server after `01` → `02` → `04`, on 10 December 2026. Each image shows the statements as typed in the `mysql` client and their real output. Writes made for a screenshot were undone afterwards, so the sample data is unchanged.

| Image | Object | What it shows |
|-------|--------|---------------|
| [01_v_public_user.png](01_v_public_user.png) | `v_public_user` | Users without email and password_hash; selecting those columns fails |
| [02_v_class_grades.png](02_v_class_grades.png) | `v_class_grades` | Submission status and average per assignment (courses 1 and 2) |
| [03_v_upcoming_deadlines.png](03_v_upcoming_deadlines.png) | `v_upcoming_deadlines` | Open assignments of student 51 with hours left |
| [04_v_poll_results.png](04_v_poll_results.png) | `v_poll_results` | Vote count and percentage per option |
| [05_fn_course_average.png](05_fn_course_average.png) | `fn_course_average` | Course averages; NULL for a course without grades |
| [06_sp_submit_assignment.png](06_sp_submit_assignment.png) | `sp_submit_assignment` | Create, then update a submission; BR3 and BR2 errors roll back |
| [07_trg_grade_business_rule.png](07_trg_grade_business_rule.png) | `trg_grade_before_update`, `trg_grade_before_insert` | Business-rule trigger: BR5 score > max_points rejected on update and insert, BR6, valid insert |
| [08_trg_grade_audit.png](08_trg_grade_audit.png) | `trg_grade_audit` | Two grade changes and the rows written to `grade_audit` |
| [09_other_rule_triggers.png](09_other_rule_triggers.png) | other triggers | BR2, BR4, BR7, BR8, BR13 and BR9 errors |
| [10_objects_overview.png](10_objects_overview.png) | all | Views, routines (with their `SQL SECURITY`) and triggers in the database after `01` → `07`: 4 views, 1 function, 8 procedures, 9 triggers |
| [11_tests_summary.png](11_tests_summary.png) | tests | `sql/tests/04_objects_test.sql`: 81 of 81 checks pass |

`10` and `11` were recaptured on 19 December 2026 on a clean MySQL 8.0.46 server after `01` → `07`, so they include the objects added in Phase 4.

## Roles (`sql/05_roles.sql`)

Captured on a clean MySQL 8.0.46 server after `01` → `05`, on 11 December 2026, by logging in as each test user. The writes use a temporary assignment and poll (id 9101) that were deleted afterwards.

| Image | Object | What it shows |
|-------|--------|---------------|
| [12_roles_grants.png](12_roles_grants.png) | `student_role`, `teacher_role` | `SHOW GRANTS` of both users with their role. `student_role` has no SELECT on `submission`, `grade`, `discussion_thread` or `message`; students reach their own rows through the definer procedures |
| [13_roles_student_login.png](13_roles_student_login.png) | `student_user` | Reads `v_public_user`, submits through the procedure and votes; `app_user`, direct submission writes, vote changes (BR14), grade writes and `v_class_grades` are denied |
| [14_roles_teacher_login.png](14_roles_teacher_login.png) | `teacher_user` | Reads `v_class_grades`, grades and regrades (logged in `grade_audit` as `teacher_user`); `app_user`, grade deletion, voting, the student procedure and DDL are denied |
| [15_roles_test_summary.png](15_roles_test_summary.png) | tests | `sql/tests/05_roles_test.sh`: 61 of 61 checks pass |

`12` and `15` were recaptured on 19 December 2026 after `01` → `07`, after `student_role` lost its SELECT on other students' grades and submissions.

## Queries (`sql/03_queries.sql`)

Captured on a clean MySQL 8.0.46 server after `01` → `02`, on 10 December 2026. Each image shows the query as typed in the `mysql` client and its real output. Queries about deadlines use the reference date `@ref_date = '2026-12-03 12:00:00'` set at the top of the script.

| Image | Query | What it shows |
|-------|-------|---------------|
| [q01_join_course_grades.png](q01_join_course_grades.png) | Q1, multi-table join | Scores on the graded assignments of SE 2230 (45 rows) |
| [q02_join_teachers_courses.png](q02_join_teachers_courses.png) | Q2, multi-table join | Teachers and the courses they teach in 2026-2027 Fall |
| [q03_join_open_threads.png](q03_join_open_threads.png) | Q3, multi-table join | Messages in open grade discussions with author and role |
| [q04_outer_join_homework_status.png](q04_outer_join_homework_status.png) | Q4, outer join | SQL Queries Homework status of every enrolled student, NULL for no submission or no grade |
| [q05_outer_join_polls_per_teacher.png](q05_outer_join_polls_per_teacher.png) | Q5, outer join | Polls created per teacher, 0 for teachers with none |
| [q06_upcoming_deadlines.png](q06_upcoming_deadlines.png) | Q6, free choice | Upcoming unsubmitted assignments of student 20230001 (re-rendered on 17 December 2026 after assignments 9, 10 and 12 moved to January 2027) |
| [q07_window_rank.png](q07_window_rank.png) | Q7, free choice | Top ten students of SE 2230 ranked with `RANK() OVER` |
| [q08_having_low_averages.png](q08_having_low_averages.png) | Q8, GROUP BY with HAVING | Assignments with 3+ grades and an average below 77 % |
| [q09_having_enrollment.png](q09_having_enrollment.png) | Q9, GROUP BY with HAVING | Course offerings with at least 10 students |
| [q10_correlated_above_average.png](q10_correlated_above_average.png) | Q10, correlated subquery | Students above the average of the same assignment |
| [q11_nested_regrade_requests.png](q11_nested_regrade_requests.png) | Q11, nested subquery | Students who opened a regrade request |
| [q12_not_exists_no_submission.png](q12_not_exists_no_submission.png) | Q12, NOT EXISTS | SE 2230 students without any submission |
| [q13_union_discussion_users.png](q13_union_discussion_users.png) | Q13, UNION | Students and teachers who took part in grade discussions |
| [q14_cte_above_class_average.png](q14_cte_above_class_average.png) | Q14, WITH (CTE) | SE 2230 students above the class average percentage |
| [q15_ungraded_per_teacher.png](q15_ungraded_per_teacher.png) | Q15, free choice | Submissions still waiting for a grade per teacher |
