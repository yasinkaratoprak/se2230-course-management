## 4. Normalization case study

To verify normalization formally without leaving an unnormalized table in the project schema, `sql/06_normalization_case_study.sql` (documented in `docs/normalization.md`) builds a deliberately unnormalized 24-row flat grade report (`grade_report_flat`) in a separate database `se2230_normalization` with 10 attributes:

`R = {student_no, first_name, last_name, enrollment_year, course_code, semester, course_name, title, max_points, score}`

Every cell is atomic and `(student_no, course_code, semester, title)` forms a primary key (1NF), yet student, course and assignment facts repeat across graded rows, causing insertion, update and deletion anomalies.

### 4.1 Functional dependencies and candidate key

From the domain rules in `docs/relational_schema.md`, a canonical cover `F` of the non-trivial functional dependencies on `R` is:

| ID | Dependency | Why it holds |
|---|---|---|
| FD1 | `student_no → first_name, last_name, enrollment_year` | `student_no` is unique per student (`uq_student_no`). |
| FD2 | `(course_code, semester) → course_name` | One offering per term (`uq_course_offering`); `SE 4401` changes name across terms, so `course_code → course_name` does not hold. |
| FD3 | `(course_code, semester, title) → max_points` | `title` is unique per offering (`uq_assignment_title`); `Term Project` appears in both `SE 2224` (150) and `SE 4401` (100), so `title` alone is not a determinant. |
| FD4 | `(student_no, course_code, semester, title) → score` | At most one submission per student per assignment and one grade per submission. |

The four attributes that never appear on any right-hand side form `L = {student_no, course_code, semester, title}`, so every candidate key must contain `L`. Computing the closure `L⁺` under `F`:

1. `X⁽⁰⁾ = {student_no, course_code, semester, title}`
2. Apply FD1 → `X⁽¹⁾ = X⁽⁰⁾ ∪ {first_name, last_name, enrollment_year}`
3. Apply FD2 → `X⁽²⁾ = X⁽¹⁾ ∪ {course_name}`
4. Apply FD3 → `X⁽³⁾ = X⁽²⁾ ∪ {max_points}`
5. Apply FD4 → `X⁽⁴⁾ = X⁽³⁾ ∪ {score} = R`

Because `L⁺ = R` and no proper subset of `L` recovers `L`, `K = {student_no, course_code, semester, title}` is the **unique candidate key** of `R`.

### 4.2 BCNF decomposition, lossless-join proof and SQL verification

FD1, FD2 and FD3 all violate BCNF because their left-hand sides are proper subsets of `K`. Decomposing step by step along each violation yields four BCNF tables:

| Step | Violating FD | Resulting table (PK in **bold**) | Candidate key | BCNF? |
|---|---|---|---|---|
| 1 | FD1 | `norm_student` (**student_no**, first_name, last_name, enrollment_year) | `{student_no}` | Yes |
| 2 | FD2 | `norm_course` (**course_code**, **semester**, course_name) | `{course_code, semester}` | Yes |
| 3 | FD3 | `norm_assignment` (**course_code**, **semester**, **title**, max_points) | `{course_code, semester, title}` | Yes |
| — | FD4 (remaining) | `norm_grade` (**student_no**, **course_code**, **semester**, **title**, score) | `{student_no, course_code, semester, title}` | Yes |

Every FD of `F` is preserved inside one table (`F₁ ∪ F₂ ∪ F₃ ∪ F₄ = F`), and each binary split `(S₁, S₂)` satisfies `(S₁ ∩ S₂) → S₁` (via FD1 on `{student_no}`, FD2 on `{course_code, semester}` and FD3 on `{course_code, semester, title}`), proving the decomposition is **lossless**: `R = norm_student ⋈ norm_course ⋈ norm_assignment ⋈ norm_grade` (also confirmed by the Chase tableau in `docs/normalization.md`).

In `sql/06_normalization_case_study.sql`, the four decomposed tables are populated with `INSERT ... SELECT DISTINCT` from `grade_report_flat` and joined back with `INNER JOIN` (returning 24 rows). Bidirectional `NOT EXISTS` checks confirm `missing_from_join_count = 0` and `extra_in_join_count = 0`. In the main schema (`sql/01_schema.sql`), all tables are in BCNF except three justified cases (`student` and `teacher` carry a fixed `user_type` for the disjointness foreign key, and `discussion_thread.resolved_at → status` is constrained by `ck_thread_resolution`).
