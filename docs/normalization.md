# Phase 2 Normalization Case Study

This document presents the normalization case study implemented in [`sql/06_normalization_case_study.sql`](../sql/06_normalization_case_study.sql). It starts from a deliberately unnormalized flat grade-report relation (*not karnesi*) in a separate database (`se2230_normalization`), derives functional dependencies and candidate keys via attribute closure, decomposes the relation into Boyce–Codd Normal Form (BCNF), and proves that the decomposition is lossless.

All attribute names, data types and domain assumptions match [`sql/01_schema.sql`](../sql/01_schema.sql) and [`docs/relational_schema.md`](relational_schema.md).

## 1. Flat Relation (`grade_report_flat`)

The flat table stores 10 attributes per graded submission row across 24 sample rows:

$$R = \{\text{student\_no},\ \text{first\_name},\ \text{last\_name},\ \text{enrollment\_year},\ \text{course\_code},\ \text{semester},\ \text{course\_name},\ \text{title},\ \text{max\_points},\ \text{score}\}$$

| Attribute | Source table in `01_schema.sql` | Role in flat table |
|---|---|---|
| `student_no` | `student` | Unique numeric student identifier |
| `first_name` | `app_user` | Student's first name |
| `last_name` | `app_user` | Student's last name |
| `enrollment_year` | `student` | Year the student enrolled |
| `course_code` | `course` | Course code (e.g., `SE 2230`) |
| `semester` | `course` | Term offering (e.g., `2026-2027 Fall`) |
| `course_name` | `course` | Course title in that semester |
| `title` | `assignment` | Assignment title (unique within a course offering) |
| `max_points` | `assignment` | Maximum possible score for the assignment |
| `score` | `grade` | Score earned by the student on that assignment |

Because the table is already atomic in every cell and has primary key `(student_no, course_code, semester, title)`, it satisfies 1NF, but it repeats student, course and assignment facts on every graded row, leading to insertion, update and deletion anomalies.

## 2. Functional Dependencies

From the approved business rules and [`docs/relational_schema.md`](relational_schema.md), a canonical cover $F$ of the non-trivial functional dependencies on $R$ (no extraneous attributes, no redundant dependencies, each left side appears once) is:

- **FD1:** $\text{student\_no} \rightarrow \text{first\_name},\ \text{last\_name},\ \text{enrollment\_year}$  
  `student_no` is unique (`uq_student_no`), so it determines the student's name and enrollment year.
- **FD2:** $(\text{course\_code},\ \text{semester}) \rightarrow \text{course\_name}$  
  Per [`docs/relational_schema.md`](relational_schema.md) Section 5.2, a course row represents one semester offering (`uq_course_offering`) and a course's name may change across semesters (demonstrated in `06_normalization_case_study.sql` by `SE 4401`, which has different titles in `2025-2026 Spring` and `2026-2027 Fall`). Therefore, `course_code -> course_name` does **not** hold; `(course_code, semester)` is the determinant.
- **FD3:** $(\text{course\_code},\ \text{semester},\ \text{title}) \rightarrow \text{max\_points}$  
  Within a course offering, `title` is unique (`uq_assignment_title`), so `(course_code, semester, title)` identifies the assignment and determines `max_points`. `title` alone is not enough: the sample data uses `Term Project` in both `SE 2224` (150 points) and `SE 4401` (100 points) in `2026-2027 Fall`, so `title -> max_points` and `title -> course_code` do **not** hold.
- **FD4:** $(\text{student\_no},\ \text{course\_code},\ \text{semester},\ \text{title}) \rightarrow \text{score}$  
  Each student has at most one submission per assignment (`uq_submission_student`) and at most one current grade per submission (`uq_grade_submission`), so the student and assignment together determine `score`.

## 3. Candidate Keys Using Attribute Closure

Let $A_{RHS} = \{\text{first\_name},\ \text{last\_name},\ \text{enrollment\_year},\ \text{course\_name},\ \text{max\_points},\ \text{score}\}$ be the set of attributes that appear on the right-hand side of at least one FD in $F$.

The remaining attributes $L = R - A_{RHS} = \{\text{student\_no},\ \text{course\_code},\ \text{semester},\ \text{title}\}$ never appear on any right-hand side. Therefore, **every** candidate key of $R$ must contain $L$.

Computing the closure $L^+$ under $F$:

1. Start: $X^{(0)} = \{\text{student\_no},\ \text{course\_code},\ \text{semester},\ \text{title}\}$
2. Apply **FD1** ($\text{student\_no} \rightarrow \text{first\_name}, \text{last\_name}, \text{enrollment\_year}$):  
   $X^{(1)} = X^{(0)} \cup \{\text{first\_name},\ \text{last\_name},\ \text{enrollment\_year}\}$
3. Apply **FD2** ($(\text{course\_code}, \text{semester}) \rightarrow \text{course\_name}$):  
   $X^{(2)} = X^{(1)} \cup \{\text{course\_name}\}$
4. Apply **FD3** ($(\text{course\_code}, \text{semester}, \text{title}) \rightarrow \text{max\_points}$):  
   $X^{(3)} = X^{(2)} \cup \{\text{max\_points}\}$
5. Apply **FD4** ($(\text{student\_no}, \text{course\_code}, \text{semester}, \text{title}) \rightarrow \text{score}$):  
   $X^{(4)} = X^{(3)} \cup \{\text{score}\} = R$

Since $L^+ = R$ and every attribute in $L$ is strictly required (removing any attribute from $L$ prevents recovering that attribute itself), $K = \{\text{student\_no},\ \text{course\_code},\ \text{semester},\ \text{title}\}$ is the **unique candidate key** of $R$.

Closures of the other FD left-hand sides confirm they are not superkeys:
- $\{\text{student\_no}\}^+ = \{\text{student\_no},\ \text{first\_name},\ \text{last\_name},\ \text{enrollment\_year}\} \neq R$
- $\{\text{course\_code},\ \text{semester}\}^+ = \{\text{course\_code},\ \text{semester},\ \text{course\_name}\} \neq R$
- $\{\text{title}\}^+ = \{\text{title}\} \neq R$ (no FD has `title` alone on its left side)
- $\{\text{course\_code},\ \text{semester},\ \text{title}\}^+ = \{\text{course\_code},\ \text{semester},\ \text{course\_name},\ \text{title},\ \text{max\_points}\} \neq R$

## 4. BCNF Violations

A relation schema $R$ is in BCNF if for every non-trivial FD $X \rightarrow Y$ that holds on $R$, $X$ is a superkey of $R$. Because $K$ is the only minimal superkey of $R$:

| FD | Determinant $X$ | Superkey of $R$? | Status & Anomaly |
|---|---|---|---|
| **FD1** | $\{\text{student\_no}\}$ | No (proper subset of $K$) | **Violates BCNF** (partial dependency; student info repeats across rows) |
| **FD2** | $\{\text{course\_code}, \text{semester}\}$ | No (proper subset of $K$) | **Violates BCNF** (partial dependency; cannot record a new course without a graded student) |
| **FD3** | $\{\text{course\_code}, \text{semester}, \text{title}\}$ | No (proper subset of $K$) | **Violates BCNF** (partial dependency; updating `max_points` requires updating multiple rows) |
| **FD4** | $K$ | Yes ($K^+ = R$) | Satisfies BCNF |

## 5. Step-by-Step BCNF Decomposition

### Step 1 — Split on FD1 ($\text{student\_no} \rightarrow \text{first\_name}, \text{last\_name}, \text{enrollment\_year}$)
- $R_1$ (`norm_student`) $= \{\text{student\_no}\}^+ = \{\text{student\_no},\ \text{first\_name},\ \text{last\_name},\ \text{enrollment\_year}\}$
  - Candidate key: $\{\text{student\_no}\}$. Only FD1 holds; its LHS is a superkey $\Rightarrow$ **$R_1$ is in BCNF.**
- $R_{\text{rem1}} = (R - \{\text{student\_no}\}^+) \cup \{\text{student\_no}\} = \{\text{student\_no},\ \text{course\_code},\ \text{semester},\ \text{course\_name},\ \text{title},\ \text{max\_points},\ \text{score}\}$
  - Candidate key: $K$. FD2 and FD3 still violate BCNF.

### Step 2 — Split $R_{\text{rem1}}$ on FD2 ($(\text{course\_code}, \text{semester}) \rightarrow \text{course\_name}$)
- $R_2$ (`norm_course`) $= \{\text{course\_code},\ \text{semester}\}^+ = \{\text{course\_code},\ \text{semester},\ \text{course\_name}\}$
  - Candidate key: $\{\text{course\_code},\ \text{semester}\}$. Only FD2 holds; its LHS is a superkey $\Rightarrow$ **$R_2$ is in BCNF.**
- $R_{\text{rem2}} = \{\text{student\_no},\ \text{course\_code},\ \text{semester},\ \text{title},\ \text{max\_points},\ \text{score}\}$
  - Candidate key: $K$. FD3 still violates BCNF.

### Step 3 — Split $R_{\text{rem2}}$ on FD3 ($(\text{course\_code}, \text{semester}, \text{title}) \rightarrow \text{max\_points}$)
- $R_3$ (`norm_assignment`) $= \{\text{course\_code},\ \text{semester},\ \text{title},\ \text{max\_points}\}$
  - Candidate key: $\{\text{course\_code},\ \text{semester},\ \text{title}\}$. Only FD3 holds; its LHS is a superkey $\Rightarrow$ **$R_3$ is in BCNF.**
- $R_4$ (`norm_grade`) $= \{\text{student\_no},\ \text{course\_code},\ \text{semester},\ \text{title},\ \text{score}\}$
  - Candidate key: $\{\text{student\_no},\ \text{course\_code},\ \text{semester},\ \text{title}\}$. Only FD4 holds; its LHS is a superkey $\Rightarrow$ **$R_4$ is in BCNF.**

### Final BCNF & Dependency-Preservation Summary

| Table | Attributes (PK in **bold**) | Candidate key | Other non-trivial FDs | BCNF? |
|---|---|---|---|---|
| `norm_student` | (**student_no**, first_name, last_name, enrollment_year) | `{student_no}` | None | Yes |
| `norm_course` | (**course_code**, **semester**, course_name) | `{course_code, semester}` | None | Yes |
| `norm_assignment` | (**course_code**, **semester**, **title**, max_points) | `{course_code, semester, title}` | None | Yes |
| `norm_grade` | (**student_no**, **course_code**, **semester**, **title**, score) | `{student_no, course_code, semester, title}` | None | Yes |

Every FD in $F = \{\text{FD1}, \text{FD2}, \text{FD3}, \text{FD4}\}$ is completely contained within one of the four resulting relations ($F_1 \cup F_2 \cup F_3 \cup F_4 = F$), so the decomposition is both **BCNF** and **dependency-preserving**.

## 6. Lossless-Join Proof

### 6.1 Binary Decomposition Proof

A binary decomposition of relation $S$ into $(S_1, S_2)$ is lossless if and only if $(S_1 \cap S_2) \rightarrow S_1$ or $(S_1 \cap S_2) \rightarrow S_2$ holds in $F^+$:

1. **Step 1 ($R \to R_1, R_{\text{rem1}}$):**  
   $R_1 \cap R_{\text{rem1}} = \{\text{student\_no}\}$. By **FD1**, $\text{student\_no} \rightarrow R_1$. Lossless.
2. **Step 2 ($R_{\text{rem1}} \to R_2, R_{\text{rem2}}$):**  
   $R_2 \cap R_{\text{rem2}} = \{\text{course\_code},\ \text{semester}\}$. By **FD2**, $(\text{course\_code},\ \text{semester}) \rightarrow R_2$. Lossless.
3. **Step 3 ($R_{\text{rem2}} \to R_3, R_4$):**  
   $R_3 \cap R_4 = \{\text{course\_code},\ \text{semester},\ \text{title}\}$. By **FD3**, $(\text{course\_code},\ \text{semester},\ \text{title}) \rightarrow R_3$. Lossless.

Because each step is lossless, by transitivity of natural joins:
$$R = R_1 \bowtie R_2 \bowtie R_3 \bowtie R_4$$

### 6.2 Chase (Tableau) Verification

Denote the 10 attributes in order $(A_1 \dots A_{10})$ = (`student_no`, `first_name`, `last_name`, `enrollment_year`, `course_code`, `semester`, `course_name`, `title`, `max_points`, `score`), with distinguished symbols $a_1 \dots a_{10}$:

Initial tableau:
- $R_1$: $(a_1, a_2, a_3, a_4, b_{15}, b_{16}, b_{17}, b_{18}, b_{19}, b_{1,10})$
- $R_2$: $(b_{21}, b_{22}, b_{23}, b_{24}, a_5, a_6, a_7, b_{28}, b_{29}, b_{2,10})$
- $R_3$: $(b_{31}, b_{32}, b_{33}, b_{34}, a_5, a_6, b_{37}, a_8, a_9, b_{3,10})$
- $R_4$: $(a_1, b_{42}, b_{43}, b_{44}, a_5, a_6, b_{47}, a_8, b_{49}, a_{10})$

Applying the FDs to row $R_4$:
1. Match $R_4$ and $R_1$ on $A_1 = a_1$ (`student_no`), apply **FD1**: $b_{42} \leftarrow a_2$, $b_{43} \leftarrow a_3$, $b_{44} \leftarrow a_4$.
2. Match $R_4$ and $R_2$ on $(A_5, A_6) = (a_5, a_6)$ (`course_code`, `semester`), apply **FD2**: $b_{47} \leftarrow a_7$.
3. Match $R_4$ and $R_3$ on $(A_5, A_6, A_8) = (a_5, a_6, a_8)$ (`course_code`, `semester`, `title`), apply **FD3**: $b_{49} \leftarrow a_9$.

Row $R_4$ becomes $(a_1, a_2, a_3, a_4, a_5, a_6, a_7, a_8, a_9, a_{10})$, consisting solely of distinguished symbols $a_1 \dots a_{10}$. Hence the decomposition $(R_1, R_2, R_3, R_4)$ is mathematically guaranteed to be lossless.

## 7. SQL Verification (`06_normalization_case_study.sql`)

Running [`sql/06_normalization_case_study.sql`](../sql/06_normalization_case_study.sql) in MySQL 8:
1. Builds `grade_report_flat` with 24 rows in `se2230_normalization`.
2. Populates `norm_student`, `norm_course`, `norm_assignment` and `norm_grade` exclusively via `INSERT INTO ... SELECT DISTINCT ... FROM grade_report_flat`.
3. Joins the four tables back together via `INNER JOIN` and verifies equality against `grade_report_flat` using:
   - Row-count comparisons (`COUNT(*)` across flat, decomposed, and reconstructed join results).
   - Bidirectional `NOT EXISTS` checks (`missing_from_join_count = 0` and `extra_in_join_count = 0`), avoiding `EXCEPT` so the script runs cleanly on any MySQL 8.0.16+ server.
