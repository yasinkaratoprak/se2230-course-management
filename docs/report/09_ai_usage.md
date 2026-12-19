## 9. Use of AI tools

The course allows AI assistance only when it is reported. Every use is recorded in `docs/AI_USAGE_LOG.md` (one row per task, with the tool, the purpose and the member who reviewed the result); this section summarizes it.

**Tools.** Claude Code (most entries), Codex, Antigravity and draw.io.

**Where AI was used.**

| Phase | Use |
|---|---|
| Setup | Repository skeleton and starter documentation. |
| Phase 1 | ER and use-case diagrams in draw.io, the voting and publisher constraints in the ER diagram, the detailed use cases, requirements and assumptions, and the compilation of the proposal PDF. |
| Phase 2 | Schema and schema diagram, sample data, normalization case study and its review. |
| Phase 3 | Queries and their screenshots, views, routines, triggers and tests, roles and the role test, relational algebra. |
| Phase 4 | Flask skeleton, pages, definer procedures for the shared database users, poll transaction, setup scripts, screenshots, and drafts of this report. |

**How the output was checked.** A member reviewed every AI-produced change before it was merged, and their name is in the log's *Verified By* column; a row stays empty until someone has reviewed it. SQL changes were accepted only after `01` → `07` ran without errors on a clean MySQL 8.0.46 server and both test suites passed (81/81 object checks, 61/61 role checks). Application changes were checked by signing in with the sample accounts and by Flask test-client checks, and screenshots were taken from the real `mysql` client and the running application. The AI did not push to `main` or merge pull requests: every change went through a pull request reviewed and merged by a team member.

<!-- Each member: check that your phases above match your rows in docs/AI_USAGE_LOG.md. -->
