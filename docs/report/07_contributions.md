## 7. Individual contributions

Every member committed their own work from their own Git account through feature branches and reviewed pull requests (merge commits, no squash), so the history on `main` shows who did what.

### Yavuzalp Yavan (24070001009)

- **Phase 1:** the detailed use cases, the 12 requirement statements and the 12 complementary assumptions (`docs/requirements.md`).
- **Phase 2:** the sample data `sql/02_data.sql`: at least 20 rows in every table, 288 submissions (240 of them generated with a recursive CTE), dates that keep the triggers' `NOW()` checks valid, and a row-count and business-rule check (BR1–BR13, zero violations) at the end of the script.
- **Phase 3:** the 15 queries in `sql/03_queries.sql` (Q1, Q9 and Q12 written first for the relational algebra) and their result screenshots `q01`–`q15`.
- **Phase 4:** the course list, course page and assignment submission pages (`/courses`, `/courses/<id>`, `/assignments/<id>/submit` through `sp_submit_assignment`), the index bonus `sql/07_index.sql`, the date update that keeps an open assignment for the demo, single error messages under the field on every form, the recapture of the Phase 3 object and role screenshots, testing of `start.bat` and `reset.bat` on Windows, and report sections 1, 2, 3 and 5.1–5.2.

### Üzeyir Yasin Karatoprak (23070001083)

- **Phase 1:** the repository setup (README, `AGENTS.md`, AI usage log), the ER diagram in Chen notation, the use-case diagram and the ER assumptions (`docs/assumptions.md`).
- **Phase 2:** the relational schema `sql/01_schema.sql` (14 tables with all key, NOT NULL, UNIQUE and CHECK constraints), its diagram, and `docs/relational_schema.md`: ER-to-table mapping, business rules BR1–BR14 and the BCNF assessment of every table.
- **Phase 3:** the four views, `sp_submit_assignment`, `fn_course_average` and the nine triggers in `sql/04_objects.sql`, the self-cleaning tests `sql/tests/04_objects_test.sql` and `sql/tests/05_roles_test.sh`, and the first object and role screenshots.
- **Phase 4:** the Flask skeleton (role-based `get_db()`, login through `sp_login`, access decorators), the shared layout and stylesheet, the SQL injection demo, grade privacy through `sp_student_work`, the My grades page, grade discussions, course and assignment creation with enrollment (`sp_create_course`), the open demo poll, the setup scripts, `reset.bat` and the live demo.

### Nisan Coşkun (23070001045)

- **Phase 1:** the two-page project proposal (`docs/proposal.pdf`).
- **Phase 2:** the normalization case study (`sql/06_normalization_case_study.sql`, `docs/normalization.md`): 24-row flat table in `se2230_normalization`, canonical cover of functional dependencies, candidate key by attribute closure, BCNF decomposition, lossless-join proof (binary decomposition and Chase tableau), `INSERT ... SELECT DISTINCT` population and `NOT EXISTS` join-back verification.
- **Phase 3:** the least-privilege roles and grants (`sql/05_roles.sql`: `student_role` and `teacher_role` protecting `app_user` and enforcing BR14) and the relational-algebra translations for Q1, Q9 and Q12 (`docs/relational_algebra.md`).
- **Phase 4:** teacher grading (`/assignments/<id>/grades` `INSERT`/`UPDATE`, BR5/BR6 rollback, `grade_audit` table), the multi-step poll creation transaction (`COMMIT`/`ROLLBACK` for BR10) with `v_poll_results`, student voting (`vote` `INSERT`, BR9 handling), course unenrollment (`DELETE FROM enrollment`), screenshots `13`–`21`, `BR1`/`BR7` documentation fixes, and report sections 4, 5.3–5.4, 6 and her entries in 7–8.
