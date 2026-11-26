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

This is a private repository. Accept your GitHub collaborator invitation and authenticate with your own account before cloning. Configure Git with your own name and email before making contributions.

Open the [ER diagram](docs/er_diagram.png) and the [use-case diagram](docs/use_case_diagram.png) directly from your clone. Both editable draw.io files are in the same directory.

The [ER assumptions](docs/assumptions.md) document the rules that supplement the diagram. The proposal and requirements list are pending. The SQL scripts, application and final report will be added in later phases. Check the current files and branch history as development progresses.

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

## Repository Structure

```
.
├── AGENTS.md             # Shared project context and coding-agent instructions
├── CLAUDE.md             # Claude Code entry point
├── GEMINI.md             # Gemini / Antigravity entry point
├── docs/                 # Project documents
│   ├── proposal.pdf      # (planned) Project proposal
│   ├── er_diagram.png    # ER diagram (Chen notation); source: er_diagram.drawio
│   ├── use_case_diagram.png  # UML use-case diagram; source: use_case_diagram.drawio
│   ├── assumptions.md    # Phase 1 ER assumptions and business rules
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

The backend framework and application dependencies will be documented when implementation begins. The commands below describe the planned setup sequence.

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
