# AI Usage Log

Record every use of an AI tool during the project. Each entry must be checked by a group member before it is used in the final report.

| Phase | Tool Used | Purpose | Verified By |
|-------|-----------|---------|-------------|
| Setup | Claude Code | Generated the repository skeleton and starter documentation | yasinkaratoprak |
| Phase 1 | Claude Code + draw.io | Drew the ER diagram and the use-case diagram | yasinkaratoprak |
| Phase 1 | Codex + draw.io | Added the one-vote-per-student-per-poll constraint and clarified existing grade participation in the ER diagram | yasinkaratoprak |
| Phase 1 | Codex + draw.io | Added the assignment publisher to the ER diagram and documented submission, grading, discussion and voting rules | yasinkaratoprak |
| Phase 1 | Claude Code | Drafted the detailed use cases, requirement statements and complementary assumptions in `docs/requirements.md`, and ran the Git branch operations | yavuzalpyavan |
| Phase 1 | Antigravity | Compiled the 2-page Phase 1 project proposal in `docs/proposal.pdf` from repository diagrams, assumptions, and requirements | nisancoskunn |
| Phase 2 | Claude Code + draw.io | Mapped the ER diagram to `sql/01_schema.sql`, wrote `docs/relational_schema.md` (mapping decisions, rules needing triggers, BCNF assessment), generated the relational schema diagram, tested the constraints on a clean MySQL 8.0 server, updated README and AGENTS, and resolved the AI log merge conflict in PR #6 | yasinkaratoprak |
| Phase 2 | Antigravity | Built the Phase 2 normalization case study in `sql/06_normalization_case_study.sql` (24-row flat table, BCNF decomposition, `INSERT ... SELECT DISTINCT`, `NOT EXISTS` join-back verification) and `docs/normalization.md` (FDs, closure, BCNF violations, decomposition, lossless-join proof) | nisancoskunn |
| Phase 2 | Claude Code | Reviewed the normalization case study, shared the assignment title `Term Project` between two course offerings so that title alone visibly does not determine the assignment, and corrected "minimal cover" to "canonical cover" in `docs/normalization.md` | yasinkaratoprak |
| Phase 2 | Claude Code | Wrote the sample data in `sql/02_data.sql` (52 users, 288 submissions including 240 from a recursive CTE, row-count and business-rule checks), ran `01` → `02` → `06` on a clean MySQL 8.0.46 server, and aligned the thread value names in `docs/requirements.md` with the schema | yavuzalpyavan |
| Phase 2 | Claude Code | Checked Phase 2 against the announcement on a fresh clone, aligned assumption 12 in `docs/requirements.md` with the schema's delete behaviour (text approved by yasinkaratoprak), added business rules BR12–BR14 to `docs/relational_schema.md`, renamed the rule IDs from R to BR to avoid a clash with the requirement IDs, and added the BR12 check to `sql/02_data.sql` | yasinkaratoprak |
| Phase 3 | Claude Code | Wrote `sql/04_objects.sql` (grade_audit table, four views, `sp_submit_assignment`, `fn_course_average`, nine triggers for BR2–BR9 and BR13 including the grade audit trigger) and `sql/tests/04_objects_test.sql` (55 PASS/FAIL checks), ran `01` → `02` → `04` → tests on a clean MySQL 8.0.46 server, updated the BR enforcement table in `docs/relational_schema.md`, `README.md` and `AGENTS.md`, and rendered the real `mysql` client output of each object as the screenshots in `docs/screenshots/phase3/` | yasinkaratoprak |
| Phase 3 | Claude Code | Wrote the 15 numbered queries in `sql/03_queries.sql` (Q1, Q9 and Q12 first for the relational algebra), ran `01` → `02` → `03` → `04` and the object tests on a clean MySQL 8.0.46 server, and rendered the real `mysql` client output of each query as `docs/screenshots/phase3/q01`–`q15` | yavuzalpyavan |
| Phase 3 | Antigravity | Wrote least-privilege roles, users and grants in `sql/05_roles.sql` (enforcing BR14 on `vote` and protecting `app_user` via `v_public_user`) and relational-algebra translations for Q1, Q9 and Q12 in `docs/relational_algebra.md` | |
