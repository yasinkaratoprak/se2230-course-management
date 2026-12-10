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
| [10_objects_overview.png](10_objects_overview.png) | all | Views, routines and triggers in the database |
| [11_tests_summary.png](11_tests_summary.png) | tests | `sql/tests/04_objects_test.sql`: 55 of 55 checks pass |
