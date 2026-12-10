-- =====================================================================
-- SE 2230 Database Systems · Project 9.3 · Course-Management System
-- 03_queries.sql : 15 numbered queries
--
-- Run after 01_schema.sql and 02_data.sql. Every query only reads data.
-- Each query has a one-line description of the question it answers and
-- returns a non-empty result on the sample data.
--
-- Required coverage:
--   multi-table join ........ Q1-Q3      outer join ............ Q4-Q5
--   GROUP BY with HAVING .... Q8-Q9      nested / correlated ... Q10-Q11
--   NOT EXISTS .............. Q12        set operation (UNION) . Q13
--   WITH (CTE) .............. Q14        free choice ........... Q6, Q7, Q15
-- Relational-algebra translations of Q1, Q9 and Q12 are in
-- docs/relational_algebra.md.
--
-- Status: Q1, Q9 and Q12 are written; the remaining queries follow.
-- =====================================================================

USE se2230_course_management;

-- ---------------------------------------------------------------------
-- Q1 (multi-table join)
-- Which score did each student get on each graded assignment of
-- SE 2230 in 2026-2027 Fall?
-- ---------------------------------------------------------------------
SELECT u.first_name,
       u.last_name,
       a.title      AS assignment,
       g.score,
       a.max_points
FROM course c
JOIN assignment a ON a.course_id = c.course_id
JOIN submission s ON s.assignment_id = a.assignment_id
JOIN grade g      ON g.assignment_id = s.assignment_id
                 AND g.submission_no = s.submission_no
JOIN app_user u   ON u.user_id = s.student_id
WHERE c.course_code = 'SE 2230'
  AND c.semester = '2026-2027 Fall'
ORDER BY a.title, u.last_name, u.first_name;

-- ---------------------------------------------------------------------
-- Q9 (GROUP BY with HAVING)
-- Which course offerings have at least 10 enrolled students, and how
-- many students does each have?
-- ---------------------------------------------------------------------
SELECT c.course_code,
       c.course_name,
       c.semester,
       COUNT(*) AS enrolled_students
FROM course c
JOIN enrollment e ON e.course_id = c.course_id
GROUP BY c.course_id, c.course_code, c.course_name, c.semester
HAVING COUNT(*) >= 10
ORDER BY enrolled_students DESC, c.semester DESC, c.course_code;

-- ---------------------------------------------------------------------
-- Q12 (NOT EXISTS)
-- Which students enrolled in SE 2230 in 2026-2027 Fall have not
-- submitted any assignment of that course?
-- ---------------------------------------------------------------------
SELECT st.student_no,
       u.first_name,
       u.last_name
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
