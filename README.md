# Course Management System (Subset)

**SE 2230 Database Systems** · 2026-2027 Fall · Section 1

Project topic **9.3**: a subset of a course-management system covering assignment submission, grading, discussion on a grade, and polls.

The instructor has approved the project and the six core use cases below.

## Live Demo

The web application runs at **https://se2230.yasinkaratoprak.com**. Sign in with any of the [demo accounts](#demo-accounts). The live database is reset to the sample data every day at 10:00 (Turkey time, UTC+3), so anything added since the previous reset is removed.

## Getting Started After Cloning

```bash
git clone https://github.com/yasinkaratoprak/se2230-course-management.git
cd se2230-course-management
git status
git branch -a
```

The repository is public, so it can be cloned without an account. To contribute, accept your GitHub collaborator invitation, authenticate with your own account and configure Git with your own name and email.

Open the [ER diagram](docs/er_diagram.png) and the [use-case diagram](docs/use_case_diagram.png) directly from your clone. Both editable draw.io files are in the same directory.

The [ER assumptions](docs/assumptions.md) document the rules that supplement the diagram, and the [Phase 1 proposal](docs/proposal.pdf) is in `docs/`. The Phase 2 [relational schema](docs/relational_schema.md) explains how the ER diagram maps to `sql/01_schema.sql`, with a [schema diagram](docs/relational_schema.png). The Phase 4 web application is in `app/` (see Setup & How to Run), with page screenshots in [docs/screenshots/phase4/](docs/screenshots/phase4/README.md). The final report is [docs/report.pdf](docs/report.pdf) (12 pages), built from the section files in `docs/report/` with `scripts/build_report.py`.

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
| 4. Application, report and demo | 19 December 2026 | Application done and [live](#live-demo), [report](docs/report.pdf) done; demo to come |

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
| Tests for the SQL objects: sample results for the report and PASS/FAIL checks with valid and invalid writes, self-cleaning (55 in Phase 3, 81 with the Phase 4 procedures) | [sql/tests/04_objects_test.sql](sql/tests/04_objects_test.sql) | Üzeyir Yasin Karatoprak |
| Two least-privilege roles with GRANT statements: `student_role` (reads through views, submits only through `sp_submit_assignment`, votes without UPDATE/DELETE on `vote` for BR14) and `teacher_role` (grades, polls, `grade_audit` read-only, no DELETE on grades); test users `student_user` and `teacher_user` | [sql/05_roles.sql](sql/05_roles.sql) | Nisan Coşkun |
| Relational algebra for Q1 (multi-table join), Q9 (grouping with HAVING) and Q12 (NOT EXISTS as set difference) | [docs/relational_algebra.md](docs/relational_algebra.md) | Nisan Coşkun |
| Role test: logs in as `student_user` and `teacher_user` and checks allowed and denied statements, self-cleaning (32 checks in Phase 3, 61 with Phase 4); login screenshots `12`–`15` | [sql/tests/05_roles_test.sh](sql/tests/05_roles_test.sh), [docs/screenshots/phase3/](docs/screenshots/phase3/README.md) | Üzeyir Yasin Karatoprak |

On a clean MySQL 8.0.46 server, `03_queries.sql` runs after `01` → `02` and every query returns a non-empty result. Running `01` → `02` → `04` → `tests/04_objects_test.sql` passed all 55 checks at the end of Phase 3 and leaves the row counts unchanged. `04_objects.sql` can be run again on the same database. After `05_roles.sql`, `tests/05_roles_test.sh` passed all 32 checks, and `06_normalization_case_study.sql` still runs without errors. The current totals, with the Phase 4 procedures, are in the Phase 4 section below.

### Phase 4: Application, report and demo

The web application is a small server-rendered Flask app with raw, parameterized SQL (PyMySQL). It connects as `student_user` or `teacher_user` from `05_roles.sql`, depending on who is signed in, never as root.

| Deliverable | File | Main contributor | Status |
|-------------|------|------------------|--------|
| App skeleton: per-request connection as the signed-in user's role (`get_db()`), login and logout, `@login_required`, `@teacher_required`, `@student_required` | [app/app.py](app/app.py), [app/db.py](app/db.py), [app/auth.py](app/auth.py) | Üzeyir Yasin Karatoprak | Done |
| Login procedure `sp_login` (definer rights, because neither role can read `app_user`), its grants and tests | [sql/04_objects.sql](sql/04_objects.sql), [sql/05_roles.sql](sql/05_roles.sql), [sql/tests/](sql/tests/) | Üzeyir Yasin Karatoprak | Done |
| SQL injection demo: `' OR '1'='1` in the login form fails | [docs/screenshots/phase4/](docs/screenshots/phase4/README.md) | Üzeyir Yasin Karatoprak | Done |
| Shared page layout and stylesheet, style guide page at `/style-guide` | [app/templates/base.html](app/templates/base.html), [app/static/style.css](app/static/style.css), [app/templates/style_guide.html](app/templates/style_guide.html) | Üzeyir Yasin Karatoprak | Done |
| Course list (`/courses`), course page (`/courses/<id>`) with assignments from `v_class_grades` / `v_upcoming_deadlines` and the student list, assignment submission through `sp_submit_assignment` (`/assignments/<id>/submit`) | [app/app.py](app/app.py), [app/templates/](app/templates/), [docs/screenshots/phase4/](docs/screenshots/phase4/README.md) | Yavuzalp Yavan | Done |
| Poll creation transaction (COMMIT/ROLLBACK), grade editing (`/assignments/<id>/grades` with `grade_audit`), student poll voting and deleting an enrollment | [app/app.py](app/app.py), [app/templates/](app/templates/), [docs/screenshots/phase4/](docs/screenshots/phase4/README.md) | Nisan Coşkun | Done |
| Optional index bonus: `idx_submission_submitted_at` with EXPLAIN before (full scan of 288 rows) and after (range scan of 2 rows) | [sql/07_index.sql](sql/07_index.sql) | Yavuzalp Yavan | Done |
| Student privacy: `student_role` has no SELECT on `submission` or `grade`, because one `student_user` serves every student; the signed-in student's own submissions, grades and feedback come from the definer procedure `sp_student_work` | [sql/04_objects.sql](sql/04_objects.sql), [sql/05_roles.sql](sql/05_roles.sql), [sql/tests/](sql/tests/) | Üzeyir Yasin Karatoprak | Done |
| Student grades page (`/my-grades`, use case 6): the student's own submissions, scores and feedback per course through `sp_student_work`, with a link from each course page | [app/app.py](app/app.py), [app/templates/my_grades.html](app/templates/my_grades.html), [docs/screenshots/phase4/](docs/screenshots/phase4/README.md) | Üzeyir Yasin Karatoprak | Done |
| Grade discussions (`/discussions`, use case 4): a student opens a question or regrade request on their own grade from My grades, the course's teachers answer, and a teacher resolves it. Students go only through the definer procedures `sp_open_thread` (thread and first message in one transaction), `sp_post_message` (next `message_no`, BR11), `sp_thread_view` and `sp_student_threads`; teachers lose direct INSERT on `message` | [sql/04_objects.sql](sql/04_objects.sql), [sql/05_roles.sql](sql/05_roles.sql), [app/app.py](app/app.py), [app/templates/](app/templates/), [docs/screenshots/phase4/](docs/screenshots/phase4/README.md) | Üzeyir Yasin Karatoprak | Done |
| Course and assignment creation, enrollment (use case 1): a teacher creates a course through the definer procedure `sp_create_course`, which also adds the teacher's `teaches` row (BR12), publishes an assignment (checked by `ck_assignment_due` and `fk_assignment_teaches`) and enrolls a student; `teacher_role` loses direct INSERT on `course` and `teaches` | [sql/04_objects.sql](sql/04_objects.sql), [sql/05_roles.sql](sql/05_roles.sql), [app/app.py](app/app.py), [app/templates/](app/templates/), [docs/screenshots/phase4/](docs/screenshots/phase4/README.md) | Üzeyir Yasin Karatoprak | Done |
| Hidden admin reset page `/admin/reset` (off by default): rebuilds `sql/01` → `sql/07` with a separate MySQL user, so the app's role users get no new privileges; admin password and reset user from `.env`, constant-time password check, CSRF token, typed confirmation, sign-out afterwards | [app/admin.py](app/admin.py), [scripts/setup_app.py](scripts/setup_app.py) | Üzeyir Yasin Karatoprak | Done |
| Final report (12 of at most 12 pages), one Markdown file per section in `docs/report/`, built with `python scripts/build_report.py` | [docs/report.pdf](docs/report.pdf) | Team | Done |
| Demo | — | Team | Planned |

`sp_login` adds one check to `tests/04_objects_test.sql` and four to `tests/05_roles_test.sh`; `sp_student_work` adds two and four; the discussion procedures add sixteen and thirteen; `sp_create_course` adds seven and eight (81 and 61 in total). On a clean MySQL 8.0.46 server, `01` → `05` run without errors and both test files pass all of their checks.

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
│   ├── screenshots/phase4/    # Phase 4 app pages, SQL injection demo, index EXPLAIN (index in its README.md)
│   ├── report/           # Report sections, one Markdown file each
│   ├── report.pdf        # Final report (12 pages), built by scripts/build_report.py
│   └── AI_USAGE_LOG.md   # Log of AI tool usage
├── sql/                  # Database scripts, run in numeric order
│   ├── 01_schema.sql     # Database, tables and constraints
│   ├── 02_data.sql       # Sample data (20+ rows per table, 288 submissions)
│   ├── 03_queries.sql    # 15 numbered queries with one-line descriptions
│   ├── 04_objects.sql    # Views, procedure, function, triggers, grade_audit table
│   ├── 05_roles.sql      # Roles, test users and least-privilege grants
│   ├── 06_normalization_case_study.sql  # Flat table and BCNF decomposition, separate database
│   ├── 07_index.sql      # Optional bonus: index on submission.submitted_at with before/after EXPLAIN
│   └── tests/
│       ├── 04_objects_test.sql  # PASS/FAIL tests for 04_objects.sql (self-cleaning)
│       └── 05_roles_test.sh     # Logs in as each role user and checks its privileges
├── app/                  # Phase 4 web application (Flask, raw SQL)
│   ├── app.py            # App factory settings, navigation, routes, error pages
│   ├── db.py             # get_db(): connection as student_user or teacher_user
│   ├── auth.py           # Login through sp_login, logout, role decorators
│   ├── admin.py          # Hidden /admin/reset page (off unless set in .env)
│   ├── requirements.txt  # Python dependencies
│   ├── templates/        # Jinja templates; every page extends base.html
│   └── static/style.css  # Shared stylesheet (classes listed on /style-guide)
├── scripts/              # One-step setup (see Setup & How to Run)
│   ├── build_report.py   # Builds docs/report.pdf from docs/report/ (pip install markdown)
│   ├── setup_app.py      # Shared steps: rebuild database, .env, .venv, start app
│   ├── setup_linux.sh    # Ubuntu and Debian
│   ├── setup_macos.sh    # macOS (Homebrew)
│   └── setup_windows.ps1 # Windows (winget)
├── start.sh              # Ubuntu, Debian, macOS: runs the right setup script
├── start.command         # macOS: double-click in Finder
├── start.bat             # Windows: double-click
├── reset.bat             # Windows: rebuild the database only (asks first)
├── .env.example          # Template for database connection settings
├── .gitattributes        # Line endings for the start scripts
├── .gitignore
└── README.md
```

## Setup & How to Run

### Quick start (one step)

Clone the repository and run the start script for your system from the repository folder. It installs Python 3 and MySQL 8 if they are missing, starts MySQL, rebuilds the database from `sql/01` → `sql/07`, creates `.env` from `.env.example` (with a random `FLASK_SECRET_KEY`), creates `.venv` with `app/requirements.txt`, starts the web app and opens it in the browser.

| System | How to run |
|--------|------------|
| Ubuntu, Debian (and Ubuntu-based systems such as Linux Mint) | `./start.sh` in a terminal |
| macOS | Double-click `start.command` in Finder, or `./start.sh` in Terminal |
| Windows 10 and 11 | Double-click `start.bat` |

Other Linux systems (Arch, Fedora and others) are not supported by the scripts; follow the manual steps below there.

- **What it installs:** on Ubuntu, `mysql-server` with `apt-get`; on Debian, MySQL 8.0 from Oracle's MySQL APT repository (Debian itself only ships MariaDB); on macOS, `mysql@8.4` and, if needed, Python 3.12 with Homebrew (Homebrew is installed first if it is missing); on Windows, Python 3.12 and MySQL with `winget`, plus a MySQL data folder in `C:\ProgramData\SE2230-MySQL` and the Windows service `SE2230MySQL` when no MySQL server is set up yet. It asks before installing anything on Linux and macOS, and Windows asks for administrator rights.
- **Root password:** the script first tries to sign in as MySQL `root` without a password (`sudo mysql` on Ubuntu and Debian, an empty password on a new Homebrew or Windows server). Only if that fails does it ask for the root password. The password is not saved anywhere.
- **Clean rebuild:** every run drops and recreates the database, so all data added in the app is lost. To keep the current database and only start the app, run `./start.sh --no-rebuild` or `start.bat -NoRebuild`. To only rebuild the database without starting the app, run `./start.sh --rebuild-only` on Linux or macOS, or `reset.bat` on Windows (it asks for confirmation first).
- **MariaDB:** the project needs MySQL 8. If MariaDB is installed, the scripts stop with a message instead of replacing it.
- **Existing `.env`:** it is kept. If its `STUDENT_DB_PASSWORD` or `TEACHER_DB_PASSWORD` differ from the placeholders, the script sets the same passwords on `student_user` and `teacher_user` after `05_roles.sql`.

The app runs on the first free port from 5000 (5050 on macOS) and stops with Ctrl+C. The script prints the address and the sample accounts. If a step fails, it stops with a message, and the MySQL output is in `setup.log` in the repository folder.

### Manual setup

**Requirements**

- MySQL 8 (8.0.16 or newer, needed for enforced `CHECK` constraints)
- MySQL Workbench
- Python 3.10 or newer for the web application

**Database**

`sql/01_schema.sql` drops and recreates the database `se2230_course_management` (utf8mb4), so it always starts from a clean state. Run the scripts in numeric order with a MySQL account that can create databases.

From a terminal:

```bash
mysql -u root -p < sql/01_schema.sql
mysql -u root -p < sql/02_data.sql
mysql -u root -p < sql/03_queries.sql
mysql -u root -p < sql/04_objects.sql
mysql -u root -p < sql/05_roles.sql
mysql -u root -p < sql/06_normalization_case_study.sql
mysql -u root -p --table < sql/07_index.sql
```

`05_roles.sql` creates `student_user` and `teacher_user` with the placeholder passwords `change_me_student` and `change_me_teacher`, the same ones as in `.env.example`. They are enough for a local test server. To use your own, change them after running `05_roles.sql` and put the same values in `.env`:

```sql
ALTER USER 'student_user'@'localhost' IDENTIFIED BY '<student password>';
ALTER USER 'teacher_user'@'localhost' IDENTIFIED BY '<teacher password>';
```

`07_index.sql` is the optional index bonus. It prints the EXPLAIN plan of the same query before and after the index is created, and it can be run again.

Optional check of the views, procedure, function and triggers. It prints the sample results and a PASS/FAIL line per test, and removes all test data at the end:

```bash
mysql -u root -p --table < sql/tests/04_objects_test.sql
```

Optional check of the roles. It logs in as `student_user` and `teacher_user`, runs allowed and denied statements, and removes its test data at the end. Run it on the database host, because the users are defined for `localhost`:

```bash
MYSQL_ROOT_PASSWORD='<root password>' bash sql/tests/05_roles_test.sh
```

If you changed the two passwords with `ALTER USER`, pass them as well: `STUDENT_DB_PASSWORD='...' TEACHER_DB_PASSWORD='...' MYSQL_ROOT_PASSWORD='...' bash sql/tests/05_roles_test.sh`.

In MySQL Workbench, the same check can be done by opening a connection with each user and running the statements shown in `docs/screenshots/phase3/13_roles_student_login.png` and `14_roles_teacher_login.png`.

In MySQL Workbench, open each file with *File → Open SQL Script* and run it with the lightning-bolt button, in the same order.

`06_normalization_case_study.sql` creates its own database for the normalization case study, so its deliberately unnormalized table is not part of the project schema.

**Application**

Run `01` → `02` → `04` → `05` first, because the app signs in through `sp_login` and connects as the users created by `05_roles.sql`. Then, from the repository root:

```bash
python3 -m venv .venv
source .venv/bin/activate          # Windows: .venv\Scripts\activate
pip install -r app/requirements.txt
cp .env.example .env               # Windows: copy .env.example .env
```

Open `.env`, keep the two database passwords (or replace them with your own if you changed them with `ALTER USER`) and set a random `FLASK_SECRET_KEY` (`python -c "import secrets; print(secrets.token_hex(32))"`). The app reads `.env` from the repository root. Then start it:

```bash
cd app
flask run
```

Open http://127.0.0.1:5000 and sign in with one of the [demo accounts](#demo-accounts). On macOS, port 5000 is often taken by the AirPlay Receiver (System Settings → General → AirDrop & Handoff); in that case run `flask run --port 5050` and open http://127.0.0.1:5050 instead.

A teacher's pages use `teacher_user` and a student's pages use `student_user`, so the database grants from `05_roles.sql` apply to everything the app does.

**Writing pages (for the team)**

- Extend `base.html` and fill the `breadcrumb` and `content` blocks. Add a sidebar link by adding an entry to `NAV_ITEMS` in `app.py`.
- Get a connection with `get_db()` from `db.py` and always pass values as parameters: `cur.execute("... WHERE id = %s", (value,))`. Never build SQL with f-strings or `+`.
- The connection does not commit by itself: call `db.commit()` after a write, `db.rollback()` on an error.
- Protect routes with `@login_required`, `@teacher_required` or `@student_required` from `auth.py`. `session['user_id']` and `session['user_type']` (`'S'` or `'T'`) hold the signed-in user.
- Use the classes from `style.css` instead of new CSS. Sign in and open `/style-guide` to see every component (tables, badges, buttons, forms, flash messages, empty state) next to the HTML that produces it.

`.env` is listed in `.gitignore`, so never commit real credentials.

### Admin reset page (optional)

The app has a hidden page, `/admin/reset`, that rebuilds the database from `sql/01` → `sql/07` in the browser. It runs the same rebuild as `./start.sh --rebuild-only` and is meant for a shared server before a demo. It is off by default: while any of its three settings in `.env` is empty, the address answers 404 like any unknown page, and it is not in the menu.

The page never uses `student_user` or `teacher_user`, so their least-privilege grants from `05_roles.sql` stay as they are. It signs in with a separate MySQL user that only this page reads. To turn it on:

1. As root, create the reset user, and let accounts without SUPER create stored functions while binary logging is on (MySQL 8 has it on by default and otherwise refuses `fn_course_average`):

   ```sql
   CREATE USER 'se2230_reset'@'localhost' IDENTIFIED BY '<reset user password>';
   GRANT ALL PRIVILEGES ON se2230_course_management.* TO 'se2230_reset'@'localhost' WITH GRANT OPTION;
   GRANT ALL PRIVILEGES ON se2230_normalization.* TO 'se2230_reset'@'localhost';
   GRANT CREATE USER, ROLE_ADMIN ON *.* TO 'se2230_reset'@'localhost';
   SET PERSIST log_bin_trust_function_creators = ON;
   ```

   `CREATE USER` and `ROLE_ADMIN` are needed because `05_roles.sql` drops and recreates the two roles and users. The reset user gets no SELECT on `mysql.user`, so the page leaves out the two `SHOW GRANTS` lines at the end of `05_roles.sql`, which only print the grants.

2. Add the three settings to `.env` and restart the app:

   ```
   ADMIN_RESET_PASSWORD=<at least 12 characters>
   RESET_DB_USER=se2230_reset
   RESET_DB_PASSWORD=<reset user password>
   ```

   A good admin password comes from `python3 -c "import secrets; print(secrets.token_urlsafe(24))"`. A shorter one keeps the page off. The page calls the `mysql` client, so it has to be installed on the server; set `RESET_MYSQL_BIN` in `.env` if it is not on the `PATH`.

3. Open `/admin/reset`, enter the admin password and type `RESET`. After the rebuild, `student_user` and `teacher_user` get the passwords from `.env` again, and the browser that ran the reset is signed out. The MySQL output is in `setup.log` in the repository folder.

The procedures, function, views and triggers that the page creates have `se2230_reset` as their definer, so do not drop that user while the database it built is in use; rebuild with the start script first.

## Demo Accounts

Every account in `sql/02_data.sql` can sign in, both on the [live demo](#live-demo) and on a local database built from `sql/01` → `sql/07`. The passwords are sample data only; the database stores their SHA-256 hashes.

For a quick demo, sign in as **Ayşe Demir** (teacher of SE 2230) and **Ahmet Yılmaz** (student in SE 2230). On a clean database, Ahmet can submit and vote in SE 2230: the assignment Normalization Report (due 11 January 2027) is open and not submitted, and the poll “Which topic should the final review session cover?” (closes 15 January 2027) is open with no votes yet.

**Teachers (20)**

| # | Name | E-mail address | Password |
|---|------|----------------|----------|
| 1 | Ayşe Demir | `ayse.demir@uni.example.edu` | `sample-user-01` |
| 2 | Mehmet Kaya | `mehmet.kaya@uni.example.edu` | `sample-user-02` |
| 3 | Elif Şahin | `elif.sahin@uni.example.edu` | `sample-user-03` |
| 4 | Burak Yıldız | `burak.yildiz@uni.example.edu` | `sample-user-04` |
| 5 | Zeynep Arslan | `zeynep.arslan@uni.example.edu` | `sample-user-05` |
| 6 | Can Öztürk | `can.ozturk@uni.example.edu` | `sample-user-06` |
| 7 | Selin Aydın | `selin.aydin@uni.example.edu` | `sample-user-07` |
| 8 | Emre Çelik | `emre.celik@uni.example.edu` | `sample-user-08` |
| 9 | Deniz Koç | `deniz.koc@uni.example.edu` | `sample-user-09` |
| 10 | Gizem Polat | `gizem.polat@uni.example.edu` | `sample-user-10` |
| 11 | Serkan Güler | `serkan.guler@uni.example.edu` | `sample-user-11` |
| 12 | Esra Özkan | `esra.ozkan@uni.example.edu` | `sample-user-12` |
| 13 | Murat Acar | `murat.acar@uni.example.edu` | `sample-user-13` |
| 14 | Nihan Eren | `nihan.eren@uni.example.edu` | `sample-user-14` |
| 15 | Tarık Ateş | `tarik.ates@uni.example.edu` | `sample-user-15` |
| 16 | Seda Karakaya | `seda.karakaya@uni.example.edu` | `sample-user-16` |
| 17 | Barış Önal | `baris.onal@uni.example.edu` | `sample-user-17` |
| 18 | Kerem Erdoğan | `kerem.erdogan@uni.example.edu` | `sample-user-18` |
| 19 | Ece Kurt | `ece.kurt@uni.example.edu` | `sample-user-19` |
| 20 | Onur Aksoy | `onur.aksoy@uni.example.edu` | `sample-user-20` |

**Students (32)**

| # | Name | E-mail address | Password |
|---|------|----------------|----------|
| 21 | Ahmet Yılmaz | `ahmet.yilmaz@stu.example.edu` | `sample-user-21` |
| 22 | Büşra Doğan | `busra.dogan@stu.example.edu` | `sample-user-22` |
| 23 | Cem Kılıç | `cem.kilic@stu.example.edu` | `sample-user-23` |
| 24 | Derya Aslan | `derya.aslan@stu.example.edu` | `sample-user-24` |
| 25 | Efe Çetin | `efe.cetin@stu.example.edu` | `sample-user-25` |
| 26 | Fulya Kara | `fulya.kara@stu.example.edu` | `sample-user-26` |
| 27 | Gökhan Koçak | `gokhan.kocak@stu.example.edu` | `sample-user-27` |
| 28 | Hande Kurtuluş | `hande.kurtulus@stu.example.edu` | `sample-user-28` |
| 29 | İlker Özdemir | `ilker.ozdemir@stu.example.edu` | `sample-user-29` |
| 30 | Melis Şimşek | `melis.simsek@stu.example.edu` | `sample-user-30` |
| 31 | Kaan Avcı | `kaan.avci@stu.example.edu` | `sample-user-31` |
| 32 | Leyla Tekin | `leyla.tekin@stu.example.edu` | `sample-user-32` |
| 33 | Mert Ünal | `mert.unal@stu.example.edu` | `sample-user-33` |
| 34 | Nazlı Güneş | `nazli.gunes@stu.example.edu` | `sample-user-34` |
| 35 | Ozan Bulut | `ozan.bulut@stu.example.edu` | `sample-user-35` |
| 36 | Pelin Korkmaz | `pelin.korkmaz@stu.example.edu` | `sample-user-36` |
| 37 | Rıza Taş | `riza.tas@stu.example.edu` | `sample-user-37` |
| 38 | Sena Yazıcı | `sena.yazici@stu.example.edu` | `sample-user-38` |
| 39 | Tolga Uçar | `tolga.ucar@stu.example.edu` | `sample-user-39` |
| 40 | Umut Karaca | `umut.karaca@stu.example.edu` | `sample-user-40` |
| 41 | Volkan Yalçın | `volkan.yalcin@stu.example.edu` | `sample-user-41` |
| 42 | Yağmur Erdem | `yagmur.erdem@stu.example.edu` | `sample-user-42` |
| 43 | Zehra Bozkurt | `zehra.bozkurt@stu.example.edu` | `sample-user-43` |
| 44 | Arda Tunç | `arda.tunc@stu.example.edu` | `sample-user-44` |
| 45 | Berk Sezer | `berk.sezer@stu.example.edu` | `sample-user-45` |
| 46 | Ceren Akın | `ceren.akin@stu.example.edu` | `sample-user-46` |
| 47 | Doruk Işık | `doruk.isik@stu.example.edu` | `sample-user-47` |
| 48 | Ebru Altun | `ebru.altun@stu.example.edu` | `sample-user-48` |
| 49 | Furkan Keskin | `furkan.keskin@stu.example.edu` | `sample-user-49` |
| 50 | Gül Duman | `gul.duman@stu.example.edu` | `sample-user-50` |
| 51 | Hakan Sarı | `hakan.sari@stu.example.edu` | `sample-user-51` |
| 52 | İrem Coşar | `irem.cosar@stu.example.edu` | `sample-user-52` |

## Git Workflow

1. Update your local `main`: `git checkout main && git pull`
2. Create a feature branch: `git checkout -b feature/<short-description>`
3. Commit your work with clear messages and push the branch: `git push -u origin feature/<short-description>`
4. Open a Pull Request to `main` and ask a teammate to review it.
5. Merge with a **merge commit** (not squash or rebase), then delete the branch.

Log any AI tool usage in [`docs/AI_USAGE_LOG.md`](docs/AI_USAGE_LOG.md).
