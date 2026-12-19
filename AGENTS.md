# Project instructions for coding agents

These instructions apply throughout this repository. Read this file and `README.md` before working. Claude Code and Gemini entry files refer here so the team can maintain one shared guide.

## Project and approved scope

SE 2230 Database Systems, 2026–2027 Fall, Section 1. This is a three-person university project using MySQL 8.0.16 or newer and MySQL Workbench. The instructor has approved the project and its six core use cases, as confirmed by the team on 26 November 2026.

The selected topic is textbook project 9.3, a course-management system covering assignment submission, grading, grade discussions and polls. The six use cases are defined in `README.md`. Keep implementation aligned with them.

The team members and student IDs are listed in `README.md`. Each member commits their own contributions using their own Git identity.

## Current state

Snapshot taken on 19 December 2026. Check the current branch, files and remote history when starting a task because this section will age as work progresses.

- Phase 1 is on `main`: ER and use-case diagrams, `docs/assumptions.md`, `docs/requirements.md` and `docs/proposal.pdf`.
- Phase 2 is split among the members: schema (`sql/01_schema.sql`, `docs/relational_schema.md`) by Yasin, sample data (`sql/02_data.sql`) by Yavuzalp, and the normalization case study (`sql/06_normalization_case_study.sql`, `docs/normalization.md`) by Nisan. All three parts are merged (PRs #8, #9 and #10), and `01` → `02` → `06` runs without errors on a clean MySQL 8.0 server.
- Phase 3 (due 11 December 2026, 23:59, per the team) is complete on `main`: `04_objects.sql` and its tests by Yasin (PR #17), `03_queries.sql` by Yavuzalp (PR #18), `05_roles.sql` and `docs/relational_algebra.md` by Nisan, with the role login test `sql/tests/05_roles_test.sh` by Yasin. `01` → `06` runs without errors on a clean MySQL 8.0.46 server, `tests/04_objects_test.sql` passed 55/55 and `tests/05_roles_test.sh` passed 32/32 at that point. Result screenshots for the report are in `docs/screenshots/phase3/`. `04_objects.sql` creates `v_public_user`, `v_class_grades`, `v_upcoming_deadlines`, `v_poll_results`, `sp_submit_assignment`, `fn_course_average` and the triggers listed in `docs/relational_schema.md` section 4; `05_roles.sql` grants on these names. The triggers check deadlines and poll periods against `NOW()`, so new test data needs dates that are open at run time.
- The schema creates the database `se2230_course_management`. Table and column names in later scripts must match `docs/relational_schema.md`.
- Phase 4 (due 19 December 2026): the web application is built, and the final report `docs/report.pdf` (12 pages) is on `main`, built from the section files in `docs/report/` with `scripts/build_report.py`; the demo is still to come. The app uses Flask with PyMySQL and raw, parameterized SQL. Yasin's skeleton (PR #21) adds `app/app.py`, `app/db.py` (`get_db()` connects as `student_user` or `teacher_user` by `session['user_type']`, autocommit off), `app/auth.py` (login through the definer procedure `sp_login`, logout, `@login_required`, `@teacher_required`, `@student_required`), `base.html`, `style.css` and a `/style-guide` page. Yavuzalp added the course pages, submission and the optional index `sql/07_index.sql` (PR #28); Nisan added the poll transaction, grade editing, voting and enrollment removal (PR #29). Follow-up work adds the student's own grades page, grade discussions and course/assignment creation with enrollment, through definer procedures because one `student_user` serves every student (`student_role` has no SELECT on `submission`, `grade`, `discussion_thread` or `message`). `01` → `07` runs without errors on a clean MySQL 8.0.46 server, and the current test totals are in `README.md`. Setup steps and test accounts are in `README.md`; page screenshots are in `docs/screenshots/phase4/`.

## Repository map

| Path | Purpose |
|------|---------|
| `README.md` | Team, six use cases, onboarding, setup and Git workflow |
| `docs/er_diagram.drawio` | Editable ER diagram |
| `docs/er_diagram.png` | ER diagram export for submission |
| `docs/assumptions.md` | Business rules for assignments, grading, discussions and polls |
| `docs/requirements.md` | Detailed use cases and requirement statements |
| `docs/proposal.pdf` | Phase 1 project proposal |
| `docs/relational_schema.md` | ER-to-table mapping, CHECK list, rules needing triggers, BCNF assessment |
| `docs/relational_schema.drawio` and `.png` | Relational schema diagram |
| `docs/normalization.md` | Normalization case study: FDs, closures, BCNF decomposition, lossless-join proof |
| `docs/use_case_diagram.drawio` and `.png` | Supporting use-case diagram for implementation |
| `docs/AI_USAGE_LOG.md` | AI assistance and human verification record |
| `sql/01_schema.sql` | Database, tables and constraints |
| `sql/02_data.sql` | Sample data with row-count and business-rule checks at the end |
| `sql/03_queries.sql` | 15 numbered queries with one-line descriptions |
| `sql/04_objects.sql` | `grade_audit` table, views, procedure, function and business-rule/audit triggers |
| `sql/tests/04_objects_test.sql` | Self-cleaning PASS/FAIL tests for `04_objects.sql`; also prints the sample results used in the report |
| `sql/05_roles.sql` | `student_role`, `teacher_role`, test users and least-privilege grants |
| `sql/tests/05_roles_test.sh` | Logs in as each role user and checks allowed and denied statements (self-cleaning) |
| `docs/relational_algebra.md` | Relational algebra for Q1, Q9 and Q12 |
| `docs/screenshots/phase3/` | Phase 3 result screenshots for the report, indexed in its `README.md` |
| `sql/06_normalization_case_study.sql` | Normalization case study in its own database `se2230_normalization` |
| `app/` | Phase 4 Flask application; setup in `README.md`, UI classes on `/style-guide` |
| `sql/07_index.sql` | Optional index bonus with EXPLAIN before and after |
| `docs/screenshots/phase4/` | Phase 4 app pages, SQL injection demo and index EXPLAIN, indexed in its `README.md` |
| `.env.example` | Example database connection settings |
| `docs/report/` | Report sections, one Markdown file each, joined in file-name order |
| `scripts/build_report.py` | Builds `docs/report.pdf` from `docs/report/` with headless Edge or Chrome and checks the 12-page limit |
| `docs/report.pdf` | Final report (12 pages) |

## Course deliverables

The following requirements summarize the team's course announcement. Use the instructor's latest instructions if the assignment changes.

### Phase 1, due 28 November 2026

- A 1–2 page proposal, six core use cases, 8–12 requirement statements in plain English and an assumptions list for rules the diagram cannot express.
- An ER diagram with at least eight entity sets, one weak entity set, two many-to-many relationships, one specialization and one relationship with its own attribute.
- Cardinality and participation constraints on every relationship.
- The existing diagram contains 11 entity sets including the two subtypes, three weak entity sets and three M:N relationships. USER specializes into STUDENT and TEACHER with total, disjoint specialization.
- SUBMISSION is identified within ASSIGNMENT by `submission_no`. MESSAGE is identified within DISCUSSION_THREAD by `message_no`. POLL_OPTION is identified within POLL by `option_no`.
- RECEIVES is 1:1 with optional participation for SUBMISSION and total participation for GRADE. A submission has zero or one grade, and every grade belongs to exactly one submission.
- PUBLISHES is 1:N from TEACHER to ASSIGNMENT. Every assignment has one publisher, and a teacher may publish many assignments. The publisher must teach the course the assignment belongs to.
- VOTES has an explicit constraint note allowing at most one selected option per student per poll. Preserve that rule when mapping the relationship into SQL.
- The use-case diagram is supporting material the team wants to retain for coding. The announcement specifically requires the ER diagram.

### Phase 2, due 5 December 2026

- Map the ER diagram into a relational schema with primary keys, foreign keys, NOT NULL, UNIQUE and CHECK constraints.
- Build a flat table with at least eight attributes and 20 rows for the normalization case study. Show functional dependencies, candidate keys using attribute closure, BCNF violations, decomposition and a lossless-join proof.
- Populate decomposed tables with `INSERT ... SELECT DISTINCT` and join them back to compare with the flat table.
- Assess BCNF for every final table and explain any exception in writing.
- Supply at least 20 rows in each main table and at least 200 rows in one table.
- Schema decisions: `app_user` holds the `user_type` discriminator, and the subtype tables reference (user_id, user_type), so a user cannot be both a student and a teacher. `vote` has the primary key (student_id, poll_id) and the foreign key (poll_id, option_no) → poll_option, which enforce the ER voting note. Assignments and polls reference `teaches`, so only a teacher of the course can publish or create them. `docs/relational_schema.md` lists the business rules (BR1–BR14) that need Phase 3 triggers, privileges or application logic.

### Phase 3, due 12 December 2026

- Provide 15 numbered queries with one-line descriptions. Cover three multi-table joins, two outer joins, two GROUP BY queries with HAVING, two nested or correlated subqueries, one NOT EXISTS query, one set operation and one CTE query.
- Provide relational algebra for three queries.
- Create three views, including one that hides sensitive columns, one parameterized stored procedure and one function.
- Create two triggers, one for audit logging and one for a business rule beyond ordinary constraints.
- Create two roles using least-privilege GRANT statements and verify permissions by logging in with users assigned to each role.

### Phase 4, due 19 December 2026 in the phase schedule

- Build an HTML5 web application using an allowed backend such as Flask, Java servlets/JDBC, Node.js or PHP. The announcement also accepts mobile applications. A CLI menu requires instructor approval.
- Connect through a limited database user and obtain credentials from environment variables or configuration.
- Parameterize SQL containing user input and demonstrate that the injection string `' OR '1'='1` fails to bypass the application.
- Implement at least two reads, one insert, one update and one delete.
- Implement a multi-step transaction and demonstrate both COMMIT and ROLLBACK outcomes.
- Submit a report of at most 12 pages covering requirements, ER and assumptions, relational schema, normalization, SQL objects with result screenshots, application and transaction design, individual contributions and problems encountered.
- Provide reproducible setup from a clean MySQL 8 server by running scripts in numeric order.
- An index with before/after EXPLAIN comparison on the 200-row table is an optional bonus.

The announcement also lists an overall deadline of 20 December and gives two different demo durations, 10+5 and 5+2 minutes. Record the instructor's clarification when the team receives it.

## Team workflow and boundaries

- Respect the scope of the current request. A review-only request authorizes inspection and reporting.
- The team writes the proposal, requirement statements and assumptions. Draft or edit those materials when explicitly asked.
- Follow the existing feature-branch → PR → merge-commit workflow in `README.md`. Use the user's explicit instructions when they authorize a different workflow for a specific task.
- Before editing, inspect `git status` and the active branch. Preserve existing local work and review the diff before committing.
- Keep contributions attributed to the actual team member using the tool. Preserve the history used for the individual contribution assessment.
- Record AI-assisted changes in `docs/AI_USAGE_LOG.md`. Leave `Verified By` empty until a team member actually reviews the output. The field holds that person's name.
- Use English for repository documentation and diagram labels. Match the user's language in conversation.
- Keep project paths portable and repository-relative. Clone users need setup instructions that work on their own machines.
- Keep credentials in the ignored `.env` file. `.env.example` contains placeholders. The application uses a limited database account.

## Working with diagrams and implementation

- Read the current editable ER diagram before defining tables or changing relationships. Keep the `.drawio` source and its PNG export synchronized and visually inspect exports.
- Capture rules that need additional enforcement, including one vote per poll, in the assumptions and eventual database/application logic. The diagram's note is a specification for that enforcement.
- Keep deadlines and the submission editing rule from the approved use cases when implementing. Clarify unresolved business rules with the team when a task depends on them.
- Choose constraints, triggers and transaction boundaries according to the approved rules and course requirements.
- Run relevant checks for the requested change and report the actual results. Check SQL changes by running the scripts `01` → `07` in order on a clean MySQL 8.0.16+ server, then `sql/tests/04_objects_test.sql` and `sql/tests/05_roles_test.sh`, which must pass all of their checks and leave the row counts unchanged. Check app changes by signing in with the sample accounts in `README.md`.
- When SQL is implemented, verify ordered execution on a clean MySQL 8 instance, sample-data counts, role privileges and application transaction outcomes. When application code is implemented, document its actual dependencies and start command in `README.md`.

## Handoff

At the end of a task, report the files changed, checks performed, remaining deliverables and the commit/branch/PR state. Distinguish a local change, a pushed branch and a merge into `main` using the actual Git state.
