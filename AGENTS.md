# Project instructions for coding agents

These instructions apply throughout this repository. Read this file and `README.md` before working. Claude Code and Gemini entry files refer here so the team can maintain one shared guide.

## Project and approved scope

SE 2230 Database Systems, 2026–2027 Fall, Section 1. This is a three-person university project using MySQL 8.0.16 or newer and MySQL Workbench. The instructor has approved the project and its six core use cases, as confirmed by the team on 26 November 2026.

The selected topic is textbook project 9.3, a course-management system covering assignment submission, grading, grade discussions and polls. The six use cases are defined in `README.md`. Keep implementation aligned with them.

The team members and student IDs are listed in `README.md`. Each member commits their own contributions using their own Git identity.

## Current state

Snapshot taken on 26 November 2026. Check the current branch, files and remote history when starting a task because this section will age as work progresses.

- `main` contains the project skeleton, onboarding documentation, and editable ER and use-case diagrams with their PNG exports in `docs/`.
- Phase 1 documentation includes the ER assumptions in `docs/assumptions.md`. The proposal and 8–12 English requirement statements remain pending.
- `sql/` and `app/` currently contain only `.gitkeep`. The SQL scripts, application and final report are pending.
- The backend language and framework have yet to be selected by the team. Update setup instructions when that choice is implemented.

## Repository map

| Path | Purpose |
|------|---------|
| `README.md` | Team, six use cases, onboarding, setup and Git workflow |
| `docs/er_diagram.drawio` | Editable ER diagram |
| `docs/er_diagram.png` | ER diagram export for submission |
| `docs/assumptions.md` | Business rules for assignments, grading, discussions and polls |
| `docs/use_case_diagram.drawio` and `.png` | Supporting use-case diagram for implementation |
| `docs/AI_USAGE_LOG.md` | AI assistance and human verification record |
| `sql/01_schema.sql` | Planned schema and constraints |
| `sql/02_data.sql` | Planned sample data |
| `sql/03_queries.sql` | Planned numbered queries |
| `sql/04_objects.sql` | Planned views, procedure, function and triggers |
| `sql/05_roles.sql` | Planned users, roles and grants |
| `app/` | Planned application source |
| `.env.example` | Example database connection settings |
| `docs/report.pdf` | Planned final report |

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
- Run relevant checks for the requested change and report the actual results. With the current skeleton, there is no application build or SQL execution suite to run.
- When SQL is implemented, verify ordered execution on a clean MySQL 8 instance, sample-data counts, role privileges and application transaction outcomes. When application code is implemented, document its actual dependencies and start command in `README.md`.

## Handoff

At the end of a task, report the files changed, checks performed, remaining deliverables and the commit/branch/PR state. Distinguish a local change, a pushed branch and a merge into `main` using the actual Git state.
