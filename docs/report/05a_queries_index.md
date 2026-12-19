## 5. SQL queries and objects

### 5.1 Queries

`sql/03_queries.sql` holds 15 numbered queries, each with a one-line question. Queries about deadlines use the reference date `@ref_date = '2026-12-03 12:00:00'`, so their output does not change with the day they are run. Every result was captured from a clean server after `01` → `02` (`docs/screenshots/phase3/q01`–`q15`). Relational algebra for Q1, Q9 and Q12 is in `docs/relational_algebra.md`.

| # | Type | Question |
|---|---|---|
| Q1 | Multi-table join | Which score did each student get on each graded assignment of SE 2230 (2026-2027 Fall)? |
| Q2 | Multi-table join | Which teachers teach which courses in 2026-2027 Fall? |
| Q3 | Multi-table join | What has been written in the grade discussions that are still open, and by whom? |
| Q4 | Outer join | For every student of SE 2230, when did they submit "SQL Queries Homework" and what was their score, including students who did not submit? |
| Q5 | Outer join | How many polls has each teacher created, including teachers with none? |
| Q6 | Free (UC6) | Which upcoming assignments has student 20230001 not submitted yet, and how many days are left? |
| Q7 | Free (window function) | Who are the ten students with the highest total score in SE 2230, and what is their rank? |
| Q8 | GROUP BY + HAVING | Which assignments with at least 3 grades average below 77 % of their maximum points? |
| Q9 | GROUP BY + HAVING | Which course offerings have at least 10 enrolled students? |
| Q10 | Correlated subquery | Which students scored above the average of the same assignment in SE 2230? |
| Q11 | Nested subquery | Which students have opened at least one regrade request? |
| Q12 | NOT EXISTS | Which students enrolled in SE 2230 have not submitted any of its assignments? |
| Q13 | Set operation (UNION) | Which users took part in grade discussions, as the thread's student or as a replying teacher? |
| Q14 | CTE | Which students in SE 2230 are above the class average, measured as the percentage of points earned? |
| Q15 | Free (UC3) | How many submissions are still waiting for a grade, per publishing teacher? |

![Q14: students above the class average (CTE)](../screenshots/phase3/q14_cte_above_class_average.png)

### 5.2 Index bonus

`submission` is the table with more than 200 rows (288). The query "which submissions came in after a given moment" filters on `submitted_at`, but both keys of the table start with `assignment_id`, so neither helps. `sql/07_index.sql` prints the plan before and after `CREATE INDEX idx_submission_submitted_at ON submission (submitted_at)`:

| | type | key | rows examined |
|---|---|---|---|
| Before | ALL (full scan) | NULL | 288 |
| After | range | idx_submission_submitted_at | 2 |

Both runs return the same two rows. The script drops the index first if it exists, so it can be run again.

![EXPLAIN before the index](../screenshots/phase4/11_index_explain_before.png)

![EXPLAIN after the index](../screenshots/phase4/12_index_explain_after.png)
