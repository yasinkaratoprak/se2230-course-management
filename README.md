# Course Management System (Subset)

**SE 2230 Database Systems** · 2026-2027 Fall · Section 1

Project topic **9.3**: a subset of a course-management system covering assignment submission, grading, discussion on a grade, and polls.

The instructor has approved the project and the six core use cases below.

## Getting Started After Cloning

```bash
git clone https://github.com/yasinkaratoprak/se2230-course-management.git
cd se2230-course-management
git status
git branch -a
```

The repository is public, so it can be cloned without an account. To contribute, accept your GitHub collaborator invitation, authenticate with your own account and configure Git with your own name and email.

Open the [ER diagram](docs/er_diagram.png) and the [use-case diagram](docs/use_case_diagram.png) directly from your clone. Both editable draw.io files are in the same directory.

The [ER assumptions](docs/assumptions.md) document the rules that supplement the diagram, and the [Phase 1 proposal](docs/proposal.pdf) is in `docs/`. The Phase 2 [relational schema](docs/relational_schema.md) explains how the ER diagram maps to `sql/01_schema.sql`, with a [schema diagram](docs/relational_schema.png). The remaining SQL scripts, application and final report will be added in later phases. Check the current files and branch history as development progresses.

## Working With AI Coding Agents

Open the cloned repository folder in your tool and start by reading [AGENTS.md](AGENTS.md). It contains the shared project context, phase requirements, diagram decisions, verification guidance and team rules.

| Tool | Project instruction entry point |
|------|---------------------------------|
| Codex | `AGENTS.md` |
| Claude Code | `CLAUDE.md`, which imports `AGENTS.md` |
| Antigravity | Repository-root `AGENTS.md` and `GEMINI.md` |
| Other coding agents | Ask the agent to read `AGENTS.md` and `README.md` |

You can start a session with this prompt, replacing the final sentence with your task.

> Read AGENTS.md and README.md. Check the active branch and current files, then summarize the project state. My task is to [describe the requested work].

The project context travels with the repository. Agent-specific global plugins and local conversations belong to each member's own setup. Tool behavior is described in the [Claude Code instructions documentation](https://code.claude.com/docs/en/memory) and [Antigravity rules documentation](https://antigravity.google/docs/rules/).

## Group Members

| Name | Student ID |
|------|------------|
| Üzeyir Yasin Karatoprak | 23070001083 |
| Yavuzalp Yavan | 24070001009 |
| Nisan Coşkun | 23070001045 |

## Core Use Cases

1. **Course & Assignment Management:** Teachers create courses, enroll students, and publish assignments with specific deadlines and maximum points.
2. **Assignment Submission:** Students submit their work for active assignments before the deadline and can update their submission until it is graded.
3. **Grading & Feedback:** Teachers evaluate student submissions, assign grades with feedback, and update grades when necessary.
4. **Grade Discussion (Regrade Requests):** Students open a discussion thread on a graded submission to ask questions or request a regrade, and teachers respond to resolve it.
5. **Course Polls:** Teachers create multiple-choice polls for a course, students cast one vote per poll, and users view aggregated poll results.
6. **Progress & Reporting:** Students view their own grades and upcoming deadlines, while teachers view class-wide submission statuses and grade averages.

## Project Progress

| Phase | Due | Status |
|-------|-----|--------|
| 1. Requirements and ER design | 28 November 2026 | Done |
| 2. Relational schema and normalization | 5 December 2026 | Done |
| 3. SQL layer | 12 December 2026 | Done |
| 4. Application, report and demo | 19 December 2026 | Planned |

### Phase 1: Requirements and ER design

| Deliverable | File | Main contributor |
|-------------|------|------------------|
| Project proposal (2 pages) | [docs/proposal.pdf](docs/proposal.pdf) | Nisan Coşkun |
| Detailed use cases, 12 requirement statements and 12 assumptions | [docs/requirements.md](docs/requirements.md) | Yavuzalp Yavan |
| ER diagram in Chen notation | [docs/er_diagram.png](docs/er_diagram.png) | Üzeyir Yasin Karatoprak |
| ER assumptions (business rules the diagram cannot show) | [docs/assumptions.md](docs/assumptions.md) | Üzeyir Yasin Karatoprak |
| Use-case diagram | [docs/use_case_diagram.png](docs/use_case_diagram.png) | Üzeyir Yasin Karatoprak |

The ER diagram has 11 entity sets including the two subtypes, three weak entity sets (SUBMISSION, MESSAGE, POLL_OPTION), three many-to-many relationships (ENROLLS, TEACHES, VOTES), a disjoint and total specialization of USER into STUDENT and TEACHER, relationship attributes (`enrolled_at`, `voted_at`), and cardinality and participation constraints on every relationship.

### Phase 2: Relational schema and normalization

| Deliverable | File | Main contributor |
|-------------|------|------------------|
| Relational schema: 14 tables with primary keys, foreign keys, NOT NULL, UNIQUE and CHECK constraints | [sql/01_schema.sql](sql/01_schema.sql) | Üzeyir Yasin Karatoprak |
| ER-to-table mapping, business rules BR1–BR14 for Phase 3, BCNF assessment of every table | [docs/relational_schema.md](docs/relational_schema.md) | Üzeyir Yasin Karatoprak |
| Relational schema diagram | [docs/relational_schema.png](docs/relational_schema.png) | Üzeyir Yasin Karatoprak |
| Sample data: 20+ rows in every table, 288 submissions (240 from a recursive CTE), row-count and business-rule checks | [sql/02_data.sql](sql/02_data.sql) | Yavuzalp Yavan |
| Normalization case study: 24-row flat table, functional dependencies, candidate key by attribute closure, BCNF decomposition, lossless-join proof, `INSERT ... SELECT DISTINCT` and join-back check | [sql/06_normalization_case_study.sql](sql/06_normalization_case_study.sql), [docs/normalization.md](docs/normalization.md) | Nisan Coşkun |

Running `01_schema.sql` → `02_data.sql` → `06_normalization_case_study.sql` on a clean MySQL 8.0.46 server completes without errors, every business-rule check returns 0 violations, and the normalization join-back returns the same 24 rows as the flat table.

### Phase 3: SQL layer

| Deliverable | File | Main contributor |
|-------------|------|------------------|
| 15 numbered queries, each with a one-line description: 3 multi-table joins, 2 outer joins, 2 GROUP BY with HAVING, 2 nested or correlated subqueries, NOT EXISTS, UNION, a CTE and 3 free-choice queries (window ranking, upcoming deadlines, ungraded work) | [sql/03_queries.sql](sql/03_queries.sql), screenshots `q01`–`q15` in [docs/screenshots/phase3/](docs/screenshots/phase3/README.md) | Yavuzalp Yavan |
| Views, stored procedure, function and triggers: 4 views (`v_public_user` hides email and password_hash), `sp_submit_assignment`, `fn_course_average`, 9 triggers enforcing BR2–BR9 and BR13 (business-rule trigger: BR5 score ≤ max_points), `trg_grade_audit` writing `grade_audit` | [sql/04_objects.sql](sql/04_objects.sql) | Üzeyir Yasin Karatoprak |
| Result screenshots of every view, the procedure, the function and the triggers, for the report | [docs/screenshots/phase3/](docs/screenshots/phase3/README.md) | Üzeyir Yasin Karatoprak |
| Tests for the SQL objects: sample results for the report and 55 PASS/FAIL checks with valid and invalid writes, self-cleaning | [sql/tests/04_objects_test.sql](sql/tests/04_objects_test.sql) | Üzeyir Yasin Karatoprak |
| Two least-privilege roles with GRANT statements: `student_role` (reads through views, submits only through `sp_submit_assignment`, votes without UPDATE/DELETE on `vote` for BR14) and `teacher_role` (grades, polls, `grade_audit` read-only, no DELETE on grades); test users `student_user` and `teacher_user` | [sql/05_roles.sql](sql/05_roles.sql) | Nisan Coşkun |
| Relational algebra for Q1 (multi-table join), Q9 (grouping with HAVING) and Q12 (NOT EXISTS as set difference) | [docs/relational_algebra.md](docs/relational_algebra.md) | Nisan Coşkun |
| Role test: logs in as `student_user` and `teacher_user` and checks 31 allowed and denied statements, self-cleaning; login screenshots `12`–`15` | [sql/tests/05_roles_test.sh](sql/tests/05_roles_test.sh), [docs/screenshots/phase3/](docs/screenshots/phase3/README.md) | Üzeyir Yasin Karatoprak |

On a clean MySQL 8.0.46 server, `03_queries.sql` runs after `01` → `02` and every query returns a non-empty result. Running `01` → `02` → `04` → `tests/04_objects_test.sql` passes all 55 checks and leaves the row counts unchanged. `04_objects.sql` can be run again on the same database. After `05_roles.sql`, `tests/05_roles_test.sh` passes all 32 checks, and `06_normalization_case_study.sql` still runs without errors.

AI assistance in every phase is recorded with its reviewer in [docs/AI_USAGE_LOG.md](docs/AI_USAGE_LOG.md).

## Repository Structure

```
.
├── AGENTS.md             # Shared project context and coding-agent instructions
├── CLAUDE.md             # Claude Code entry point
├── GEMINI.md             # Gemini / Antigravity entry point
├── docs/                 # Project documents
│   ├── proposal.pdf      # Phase 1 project proposal
│   ├── er_diagram.png    # ER diagram (Chen notation); source: er_diagram.drawio
│   ├── use_case_diagram.png  # UML use-case diagram; source: use_case_diagram.drawio
│   ├── assumptions.md    # Phase 1 ER assumptions and business rules
│   ├── requirements.md   # Phase 1 detailed use cases and requirement statements
│   ├── relational_schema.md   # Phase 2 ER-to-table mapping, unenforced rules, BCNF assessment
│   ├── relational_schema.png  # Relational schema diagram; source: relational_schema.drawio
│   ├── normalization.md  # Phase 2 normalization case study
│   ├── relational_algebra.md  # Phase 3 relational algebra for Q1, Q9 and Q12
│   ├── screenshots/phase3/    # Phase 3 result screenshots (index in its README.md)
│   ├── report.pdf        # (planned) Final report
│   └── AI_USAGE_LOG.md   # Log of AI tool usage
├── sql/                  # Database scripts, run in numeric order
│   ├── 01_schema.sql     # Database, tables and constraints
│   ├── 02_data.sql       # Sample data (20+ rows per table, 288 submissions)
│   ├── 03_queries.sql    # 15 numbered queries with one-line descriptions
│   ├── 04_objects.sql    # Views, procedure, function, triggers, grade_audit table
│   ├── 05_roles.sql      # Roles, test users and least-privilege grants
│   ├── 06_normalization_case_study.sql  # Flat table and BCNF decomposition, separate database
│   └── tests/
│       ├── 04_objects_test.sql  # PASS/FAIL tests for 04_objects.sql (self-cleaning)
│       └── 05_roles_test.sh     # Logs in as each role user and checks its privileges
├── app/                  # (planned) Web application source code
├── .env.example          # Template for database connection settings
├── .gitignore
└── README.md
```

## Setup & How to Run

> This section will be completed as the project develops.

**Requirements**

- MySQL 8 (8.0.16 or newer, needed for enforced `CHECK` constraints)
- MySQL Workbench

The backend framework and application dependencies will be documented when implementation begins. Scripts marked as planned in the repository structure are added in later phases.

**Database**

`sql/01_schema.sql` drops and recreates the database `se2230_course_management` (utf8mb4), so it always starts from a clean state. Run the scripts in numeric order with a MySQL account that can create databases.

From a terminal:

```bash
mysql -u root -p < sql/01_schema.sql
mysql -u root -p < sql/02_data.sql
mysql -u root -p < sql/03_queries.sql
mysql -u root -p < sql/04_objects.sql
mysql -u root -p < sql/05_roles.sql
```

Optional check of the views, procedure, function and triggers. It prints the sample results and a PASS/FAIL line per test, and removes all test data at the end:

```bash
mysql -u root -p --table < sql/tests/04_objects_test.sql
```

Optional check of the roles. It logs in as `student_user` and `teacher_user` (passwords in `05_roles.sql`), runs allowed and denied statements, and removes its test data at the end. Run it on the database host, because the users are defined for `localhost`:

```bash
MYSQL_ROOT_PASSWORD='<root password>' bash sql/tests/05_roles_test.sh
```

In MySQL Workbench, the same check can be done by opening a connection with each user and running the statements shown in `docs/screenshots/phase3/13_roles_student_login.png` and `14_roles_teacher_login.png`.

In MySQL Workbench, open each file with *File → Open SQL Script* and run it with the lightning-bolt button, in the same order.

`06_normalization_case_study.sql` creates its own database for the normalization case study, so its deliberately unnormalized table is not part of the project schema.

**Application (planned)**

1. Copy `.env.example` to `.env` and fill in the credentials of the limited database user created by `05_roles.sql`.
2. Start the web application in `app/` (instructions to be added).

`.env` is listed in `.gitignore`, so never commit real credentials.

## Git Workflow

1. Update your local `main`: `git checkout main && git pull`
2. Create a feature branch: `git checkout -b feature/<short-description>`
3. Commit your work with clear messages and push the branch: `git push -u origin feature/<short-description>`
4. Open a Pull Request to `main` and ask a teammate to review it.
5. Merge with a **merge commit** (not squash or rebase), then delete the branch.

Log any AI tool usage in [`docs/AI_USAGE_LOG.md`](docs/AI_USAGE_LOG.md).
