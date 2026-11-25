# Course Management System (Subset)

**SE 2230 Database Systems** · 2026-2027 Fall · Section 1

Project topic **9.3**: a subset of a course-management system covering assignment submission, grading, discussion on a grade, and polls.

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

## Repository Structure

```
.
├── docs/                 # Project documents
│   ├── proposal.pdf      # (planned) Project proposal
│   ├── er_diagram.png    # ER diagram (Chen notation); source: er_diagram.drawio
│   ├── use_case_diagram.png  # UML use-case diagram; source: use_case_diagram.drawio
│   ├── phase1_er_notes.md    # Requirements, relationships and ER assumptions
│   ├── report.pdf        # (planned) Final report
│   └── AI_USAGE_LOG.md   # Log of AI tool usage
├── sql/                  # Database scripts, run in numeric order
│   ├── 01_schema.sql     # (planned) Tables and constraints
│   ├── 02_data.sql       # (planned) Sample data
│   ├── 03_queries.sql    # (planned) Use-case queries
│   ├── 04_objects.sql    # (planned) Views, procedures, triggers
│   └── 05_roles.sql      # (planned) Users, roles, privileges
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

**Steps (planned)**

1. Clone the repository.
2. Run the scripts in `sql/` in numeric order (`01_` → `05_`) in MySQL Workbench.
3. Copy `.env.example` to `.env` and fill in the credentials of the limited database user created by `05_roles.sql`.
4. Start the web application in `app/` (instructions to be added).

`.env` is listed in `.gitignore`, so never commit real credentials.

## Git Workflow

1. Update your local `main`: `git checkout main && git pull`
2. Create a feature branch: `git checkout -b feature/<short-description>`
3. Commit your work with clear messages and push the branch: `git push -u origin feature/<short-description>`
4. Open a Pull Request to `main` and ask a teammate to review it.
5. Merge with a **merge commit** (not squash or rebase), then delete the branch.

Log any AI tool usage in [`docs/AI_USAGE_LOG.md`](docs/AI_USAGE_LOG.md).
