# Phase 3 Relational Algebra

This document gives the relational-algebra translations of **Q1**, **Q9** and **Q12** from [`sql/03_queries.sql`](../sql/03_queries.sql).

## Notation

- $\sigma_{P}(R)$ : selection of tuples in $R$ satisfying predicate $P$
- $\pi_{A_1, \dots, A_k}(R)$ : projection onto attributes $A_1, \dots, A_k$ (with $B \leftarrow A$ denoting attribute renaming)
- $\rho_{x}(R)$ : relation renaming so attributes can be qualified as $x.A$
- $R \bowtie_{\theta} S$ : theta-join / equi-join on condition $\theta$
- $R - S$ : set difference (requires union-compatible schemas)
- ${}_{G}\gamma_{F}(R)$ : extended relational-algebra grouping on attributes $G$ with aggregate list $F$
- $\tau_{L}(R)$ : extended relational-algebra sorting (SQL `ORDER BY`; basic relational algebra operates on unordered sets, so sorting is shown only as the final presentation step)

---

## Q1 — Multi-table join (`SE 2230` graded assignments)

**SQL question ([`sql/03_queries.sql`](../sql/03_queries.sql), lines 27–44):**  
*Which score did each student get on each graded assignment of `SE 2230` in `2026-2027 Fall`?*

```sql
SELECT u.first_name, u.last_name, a.title AS assignment, g.score, a.max_points
FROM course c
JOIN assignment a ON a.course_id = c.course_id
JOIN submission s ON s.assignment_id = a.assignment_id
JOIN grade g      ON g.assignment_id = s.assignment_id
                 AND g.submission_no = s.submission_no
JOIN app_user u   ON u.user_id = s.student_id
WHERE c.course_code = 'SE 2230'
  AND c.semester = '2026-2027 Fall'
ORDER BY a.title, u.last_name, u.first_name;
```

### Step-by-step expression

1. **Select the target course offering:**
   $$C_{2230} \leftarrow \sigma_{\text{course\_code} = \text{'SE 2230'} \;\land\; \text{semester} = \text{'2026-2027 Fall'}}\!\big(\rho_c(\text{course})\big)$$

2. **Join assignments, submissions, grades and users using explicit equi-joins:**
   *(Explicit join conditions are used instead of bare natural joins because both `submission` and `grade` carry an `updated_at` column, and `submission.student_id` matches `app_user.user_id`.)*
   $$J_1 \leftarrow \Big(\big((C_{2230} \bowtie_{c.\text{course\_id} = a.\text{course\_id}} \rho_a(\text{assignment})) \bowtie_{a.\text{assignment\_id} = s.\text{assignment\_id}} \rho_s(\text{submission})\big) \bowtie_{g.\text{assignment\_id} = s.\text{assignment\_id} \;\land\; g.\text{submission\_no} = s.\text{submission\_no}} \rho_g(\text{grade})\Big) \bowtie_{s.\text{student\_id} = u.\text{user\_id}} \rho_u(\text{app\_user})$$

3. **Project and rename `a.title` to `assignment`:**
   $$Q_1 \leftarrow \pi_{u.\text{first\_name},\; u.\text{last\_name},\; \text{assignment} \leftarrow a.\text{title},\; g.\text{score},\; a.\text{max\_points}}(J_1)$$

**Single combined expression (with presentation ordering $\tau$):**
$$\tau_{a.\text{title},\; u.\text{last\_name},\; u.\text{first\_name}}\!\left(\pi_{u.\text{first\_name},\; u.\text{last\_name},\; \text{assignment} \leftarrow a.\text{title},\; g.\text{score},\; a.\text{max\_points}}\!\left(\Big(\big((\sigma_{\text{course\_code} = \text{'SE 2230'} \;\land\; \text{semester} = \text{'2026-2027 Fall'}}(\rho_c(\text{course})) \bowtie_{c.\text{course\_id} = a.\text{course\_id}} \rho_a(\text{assignment})) \bowtie_{a.\text{assignment\_id} = s.\text{assignment\_id}} \rho_s(\text{submission})\big) \bowtie_{g.\text{assignment\_id} = s.\text{assignment\_id} \;\land\; g.\text{submission\_no} = s.\text{submission\_no}} \rho_g(\text{grade})\Big) \bowtie_{s.\text{student\_id} = u.\text{user\_id}} \rho_u(\text{app\_user})\right)\right)$$

---

## Q9 — `GROUP BY` with `HAVING` (course offerings with 10+ students)

**SQL question ([`sql/03_queries.sql`](../sql/03_queries.sql), lines 182–194):**  
*Which course offerings have at least 10 enrolled students, and how many students does each have?*

```sql
SELECT c.course_code, c.course_name, c.semester, COUNT(*) AS enrolled_students
FROM course c
JOIN enrollment e ON e.course_id = c.course_id
GROUP BY c.course_id, c.course_code, c.course_name, c.semester
HAVING COUNT(*) >= 10
ORDER BY enrolled_students DESC, c.semester DESC, c.course_code;
```

### Step-by-step expression

1. **Join `course` and `enrollment` on `course_id`:**
   $$CE \leftarrow \rho_c(\text{course}) \bowtie_{c.\text{course\_id} = e.\text{course\_id}} \rho_e(\text{enrollment})$$

2. **Group by `(c.course_id, c.course_code, c.course_name, c.semester)` and count enrollments (`COUNT(*)`):**
   $$G \leftarrow {}_{c.\text{course\_id},\; c.\text{course\_code},\; c.\text{course\_name},\; c.\text{semester}}\gamma_{\text{COUNT}(*) \rightarrow \text{enrolled\_students}}(CE)$$

3. **Apply the `HAVING` predicate as a selection $\sigma$ and project the output columns:**
   $$Q_9 \leftarrow \pi_{c.\text{course\_code},\; c.\text{course\_name},\; c.\text{semester},\; \text{enrolled\_students}}\!\left(\sigma_{\text{enrolled\_students} \ge 10}(G)\right)$$

**Single combined expression (with presentation ordering $\tau$):**
$$\tau_{\text{enrolled\_students DESC},\; c.\text{semester DESC},\; c.\text{course\_code}}\!\left(\pi_{c.\text{course\_code},\; c.\text{course\_name},\; c.\text{semester},\; \text{enrolled\_students}}\!\left(\sigma_{\text{enrolled\_students} \ge 10}\!\left({}_{c.\text{course\_id},\; c.\text{course\_code},\; c.\text{course\_name},\; c.\text{semester}}\gamma_{\text{COUNT}(*) \rightarrow \text{enrolled\_students}}\!\big(\rho_c(\text{course}) \bowtie_{c.\text{course\_id} = e.\text{course\_id}} \rho_e(\text{enrollment})\big)\right)\right)\right)$$

---

## Q12 — `NOT EXISTS` (enrolled students with zero submissions)

**SQL question ([`sql/03_queries.sql`](../sql/03_queries.sql), lines 233–251):**  
*Which students enrolled in `SE 2230` in `2026-2027 Fall` have not submitted any assignment of that course?*

```sql
SELECT st.student_no, u.first_name, u.last_name
FROM course c
JOIN enrollment e ON e.course_id = c.course_id
JOIN student st   ON st.user_id = e.student_id
JOIN app_user u   ON u.user_id = e.student_id
WHERE c.course_code = 'SE 2230'
  AND c.semester = '2026-2027 Fall'
  AND NOT EXISTS (SELECT 1
                  FROM submission s
                  JOIN assignment a ON a.assignment_id = s.assignment_id
                  WHERE a.course_id = c.course_id
                    AND s.student_id = e.student_id)
ORDER BY st.student_no;
```

### Step-by-step expression (Set Difference)

Because `NOT EXISTS` checks that no matching `(course_id, student_id)` pair appears in `submission ⋈ assignment`, it translates directly into **set difference ($-$)** on union-compatible `(course_id, student_id)` projections (equivalently, an antijoin $\triangleright$):

1. **Select the target offering (`SE 2230`, `2026-2027 Fall`):**
   $$C_{2230} \leftarrow \sigma_{\text{course\_code} = \text{'SE 2230'} \;\land\; \text{semester} = \text{'2026-2027 Fall'}}\!\big(\rho_c(\text{course})\big)$$

2. **Project all `(course_id, student_id)` pairs enrolled in that offering:**
   $$E_{2230} \leftarrow \pi_{\text{course\_id} \leftarrow c.\text{course\_id},\; \text{student\_id} \leftarrow e.\text{student\_id}}\!\left(C_{2230} \bowtie_{c.\text{course\_id} = e.\text{course\_id}} \rho_e(\text{enrollment})\right)$$

3. **Project all `(course_id, student_id)` pairs that have at least one submission:**
   $$S_{\text{sub}} \leftarrow \pi_{\text{course\_id} \leftarrow a.\text{course\_id},\; \text{student\_id} \leftarrow s.\text{student\_id}}\!\left(\rho_s(\text{submission}) \bowtie_{s.\text{assignment\_id} = a.\text{assignment\_id}} \rho_a(\text{assignment})\right)$$

4. **Subtract submitters from enrolled students (set difference $-$):**
   $$N \leftarrow E_{2230} - S_{\text{sub}}$$

5. **Join back to `student` and `app_user` to retrieve student number and name:**
   $$Q_{12} \leftarrow \pi_{st.\text{student\_no},\; u.\text{first\_name},\; u.\text{last\_name}}\!\left(\big(N \bowtie_{N.\text{student\_id} = st.\text{user\_id}} \rho_{st}(\text{student})\big) \bowtie_{st.\text{user\_id} = u.\text{user\_id}} \rho_u(\text{app\_user})\right)$$

**Single combined expression (with presentation ordering $\tau$):**
$$\tau_{st.\text{student\_no}}\!\left(\pi_{st.\text{student\_no},\; u.\text{first\_name},\; u.\text{last\_name}}\!\left(\left(\Big(\pi_{\text{course\_id} \leftarrow c.\text{course\_id},\; \text{student\_id} \leftarrow e.\text{student\_id}}\!\big(\sigma_{\text{course\_code} = \text{'SE 2230'} \;\land\; \text{semester} = \text{'2026-2027 Fall'}}(\rho_c(\text{course})) \bowtie_{c.\text{course\_id} = e.\text{course\_id}} \rho_e(\text{enrollment})\big) - \pi_{\text{course\_id} \leftarrow a.\text{course\_id},\; \text{student\_id} \leftarrow s.\text{student\_id}}\!\big(\rho_s(\text{submission}) \bowtie_{s.\text{assignment\_id} = a.\text{assignment\_id}} \rho_a(\text{assignment})\big)\Big) \bowtie_{\text{student\_id} = st.\text{user\_id}} \rho_{st}(\text{student})\right) \bowtie_{st.\text{user\_id} = u.\text{user\_id}} \rho_u(\text{app\_user})\right)\right)$$
