-- =====================================================================
-- SE 2230 Database Systems · Project 9.3 · Course-Management System
-- 06_normalization_case_study.sql : Phase 2 normalization case study
--
-- Runs in its own database (se2230_normalization) so the deliberately
-- unnormalized flat table does not pollute se2230_course_management.
-- Requires MySQL 8.0.16 or newer.
--
-- Full FD analysis, attribute-closure candidate-key proofs, BCNF
-- violations, decomposition steps and lossless-join proofs are in
-- docs/normalization.md.
-- =====================================================================

DROP DATABASE IF EXISTS se2230_normalization;
CREATE DATABASE se2230_normalization
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_0900_ai_ci;
USE se2230_normalization;

-- ---------------------------------------------------------------------
-- 1. Unnormalized / 1NF flat table ("not karnesi" / grade report)
-- ---------------------------------------------------------------------
-- Ten columns using the exact attribute names and formats of
-- sql/01_schema.sql. Contains deliberate partial dependencies and
-- redundant student, course and assignment facts across rows.

CREATE TABLE grade_report_flat (
    student_no       VARCHAR(20)   NOT NULL,
    first_name       VARCHAR(50)   NOT NULL,
    last_name        VARCHAR(50)   NOT NULL,
    enrollment_year  SMALLINT      NOT NULL,
    course_code      VARCHAR(10)   NOT NULL,
    semester         VARCHAR(20)   NOT NULL,
    course_name      VARCHAR(100)  NOT NULL,
    title            VARCHAR(150)  NOT NULL,
    max_points       DECIMAL(6,2)  NOT NULL,
    score            DECIMAL(6,2)  NOT NULL,
    CONSTRAINT pk_grade_report_flat PRIMARY KEY (student_no, course_code, semester, title),
    CONSTRAINT ck_flat_student_no   CHECK (student_no REGEXP '^[0-9]{6,20}$'),
    CONSTRAINT ck_flat_first_name   CHECK (CHAR_LENGTH(TRIM(first_name)) > 0),
    CONSTRAINT ck_flat_last_name    CHECK (CHAR_LENGTH(TRIM(last_name)) > 0),
    CONSTRAINT ck_flat_year         CHECK (enrollment_year BETWEEN 2000 AND 2100),
    CONSTRAINT ck_flat_course_code  CHECK (course_code REGEXP '^[A-Z]{2,4} [0-9]{3,4}$'),
    CONSTRAINT ck_flat_semester     CHECK (semester REGEXP '^[0-9]{4}-[0-9]{4} (Fall|Spring|Summer)$'),
    CONSTRAINT ck_flat_course_name  CHECK (CHAR_LENGTH(TRIM(course_name)) > 0),
    CONSTRAINT ck_flat_title        CHECK (CHAR_LENGTH(TRIM(title)) > 0),
    CONSTRAINT ck_flat_max_points   CHECK (max_points > 0),
    CONSTRAINT ck_flat_score        CHECK (score >= 0 AND score <= max_points)
);

-- ---------------------------------------------------------------------
-- 2. Populate flat table with 24 rows
-- ---------------------------------------------------------------------
-- Notice SE 4401 appears in two semesters with different course_name
-- values, demonstrating why course_code -> course_name does NOT hold
-- and why (course_code, semester) -> course_name is used instead.
-- Likewise, 'Term Project' is an assignment of both SE 2224 (150 points)
-- and SE 4401 (100 points) in 2026-2027 Fall, so title alone does not
-- identify an assignment; (course_code, semester, title) does.

INSERT INTO grade_report_flat (
    student_no, first_name, last_name, enrollment_year,
    course_code, semester, course_name,
    title, max_points, score
) VALUES
    -- SE 2230 · 2026-2027 Fall (2 assignments, 5 students = 10 rows)
    ('23070001045', 'Nisan',   'Coskun',     2023, 'SE 2230', '2026-2027 Fall',   'Database Systems',                     'ER Modeling Lab',             100.00, 94.00),
    ('23070001083', 'Yasin',   'Karatoprak', 2023, 'SE 2230', '2026-2027 Fall',   'Database Systems',                     'ER Modeling Lab',             100.00, 96.00),
    ('24070001009', 'Yavuzalp','Yavan',      2024, 'SE 2230', '2026-2027 Fall',   'Database Systems',                     'ER Modeling Lab',             100.00, 91.50),
    ('23070001102', 'Deniz',   'Aydin',      2023, 'SE 2230', '2026-2027 Fall',   'Database Systems',                     'ER Modeling Lab',             100.00, 82.00),
    ('24070001054', 'Emre',    'Kaya',       2024, 'SE 2230', '2026-2027 Fall',   'Database Systems',                     'ER Modeling Lab',             100.00, 76.50),
    ('23070001045', 'Nisan',   'Coskun',     2023, 'SE 2230', '2026-2027 Fall',   'Database Systems',                     'SQL Normalization Quiz',      50.00,  47.00),
    ('23070001083', 'Yasin',   'Karatoprak', 2023, 'SE 2230', '2026-2027 Fall',   'Database Systems',                     'SQL Normalization Quiz',      50.00,  49.00),
    ('24070001009', 'Yavuzalp','Yavan',      2024, 'SE 2230', '2026-2027 Fall',   'Database Systems',                     'SQL Normalization Quiz',      50.00,  45.50),
    ('23070001102', 'Deniz',   'Aydin',      2023, 'SE 2230', '2026-2027 Fall',   'Database Systems',                     'SQL Normalization Quiz',      50.00,  40.00),
    ('24070001054', 'Emre',    'Kaya',       2024, 'SE 2230', '2026-2027 Fall',   'Database Systems',                     'SQL Normalization Quiz',      50.00,  38.00),

    -- SE 2224 · 2026-2027 Fall (2 assignments, 3 students = 6 rows)
    ('23070001045', 'Nisan',   'Coskun',     2023, 'SE 2224', '2026-2027 Fall',   'Software Design and Architecture',     'UML Sequence Homework',       100.00, 89.00),
    ('23070001083', 'Yasin',   'Karatoprak', 2023, 'SE 2224', '2026-2027 Fall',   'Software Design and Architecture',     'UML Sequence Homework',       100.00, 92.00),
    ('25070001018', 'Selin',   'Demir',      2025, 'SE 2224', '2026-2027 Fall',   'Software Design and Architecture',     'UML Sequence Homework',       100.00, 85.00),
    ('23070001045', 'Nisan',   'Coskun',     2023, 'SE 2224', '2026-2027 Fall',   'Software Design and Architecture',     'Term Project',                150.00, 141.00),
    ('23070001083', 'Yasin',   'Karatoprak', 2023, 'SE 2224', '2026-2027 Fall',   'Software Design and Architecture',     'Term Project',                150.00, 144.00),
    ('25070001018', 'Selin',   'Demir',      2025, 'SE 2224', '2026-2027 Fall',   'Software Design and Architecture',     'Term Project',                150.00, 128.50),

    -- SE 4401 · 2025-2026 Spring (same code, Cloud Systems topic = 4 rows)
    ('23070001045', 'Nisan',   'Coskun',     2023, 'SE 4401', '2025-2026 Spring', 'Special Topics: Cloud Systems',        'Container Orchestration Lab', 100.00, 93.00),
    ('23070001083', 'Yasin',   'Karatoprak', 2023, 'SE 4401', '2025-2026 Spring', 'Special Topics: Cloud Systems',        'Container Orchestration Lab', 100.00, 95.00),
    ('23070001102', 'Deniz',   'Aydin',      2023, 'SE 4401', '2025-2026 Spring', 'Special Topics: Cloud Systems',        'Container Orchestration Lab', 100.00, 88.00),
    ('24070001009', 'Yavuzalp','Yavan',      2024, 'SE 4401', '2025-2026 Spring', 'Special Topics: Cloud Systems',        'Container Orchestration Lab', 100.00, 90.00),

    -- SE 4401 · 2026-2027 Fall (same code, Data Engineering topic = 4 rows)
    ('23070001045', 'Nisan',   'Coskun',     2023, 'SE 4401', '2026-2027 Fall',   'Special Topics: Data Engineering',     'Term Project',                100.00, 97.00),
    ('23070001083', 'Yasin',   'Karatoprak', 2023, 'SE 4401', '2026-2027 Fall',   'Special Topics: Data Engineering',     'Term Project',                100.00, 94.50),
    ('24070001009', 'Yavuzalp','Yavan',      2024, 'SE 4401', '2026-2027 Fall',   'Special Topics: Data Engineering',     'Term Project',                100.00, 92.00),
    ('25070001018', 'Selin',   'Demir',      2025, 'SE 4401', '2026-2027 Fall',   'Special Topics: Data Engineering',     'Term Project',                100.00, 87.50);

-- ---------------------------------------------------------------------
-- 3. BCNF decomposed tables
-- ---------------------------------------------------------------------
-- Decomposition:
--   norm_student    (student_no, first_name, last_name, enrollment_year)
--   norm_course     (course_code, semester, course_name)
--   norm_assignment (course_code, semester, title, max_points)
--   norm_grade      (student_no, course_code, semester, title, score)

CREATE TABLE norm_student (
    student_no       VARCHAR(20)  NOT NULL,
    first_name       VARCHAR(50)  NOT NULL,
    last_name        VARCHAR(50)  NOT NULL,
    enrollment_year  SMALLINT     NOT NULL,
    CONSTRAINT pk_norm_student       PRIMARY KEY (student_no),
    CONSTRAINT ck_norm_student_no    CHECK (student_no REGEXP '^[0-9]{6,20}$'),
    CONSTRAINT ck_norm_first_name    CHECK (CHAR_LENGTH(TRIM(first_name)) > 0),
    CONSTRAINT ck_norm_last_name     CHECK (CHAR_LENGTH(TRIM(last_name)) > 0),
    CONSTRAINT ck_norm_year          CHECK (enrollment_year BETWEEN 2000 AND 2100)
);

CREATE TABLE norm_course (
    course_code  VARCHAR(10)   NOT NULL,
    semester     VARCHAR(20)   NOT NULL,
    course_name  VARCHAR(100)  NOT NULL,
    CONSTRAINT pk_norm_course       PRIMARY KEY (course_code, semester),
    CONSTRAINT ck_norm_course_code  CHECK (course_code REGEXP '^[A-Z]{2,4} [0-9]{3,4}$'),
    CONSTRAINT ck_norm_semester     CHECK (semester REGEXP '^[0-9]{4}-[0-9]{4} (Fall|Spring|Summer)$'),
    CONSTRAINT ck_norm_course_name  CHECK (CHAR_LENGTH(TRIM(course_name)) > 0)
);

CREATE TABLE norm_assignment (
    course_code  VARCHAR(10)   NOT NULL,
    semester     VARCHAR(20)   NOT NULL,
    title        VARCHAR(150)  NOT NULL,
    max_points   DECIMAL(6,2)  NOT NULL,
    CONSTRAINT pk_norm_assignment         PRIMARY KEY (course_code, semester, title),
    CONSTRAINT fk_norm_assignment_course  FOREIGN KEY (course_code, semester)
                                          REFERENCES norm_course (course_code, semester),
    CONSTRAINT ck_norm_title              CHECK (CHAR_LENGTH(TRIM(title)) > 0),
    CONSTRAINT ck_norm_max_points         CHECK (max_points > 0)
);

CREATE TABLE norm_grade (
    student_no   VARCHAR(20)   NOT NULL,
    course_code  VARCHAR(10)   NOT NULL,
    semester     VARCHAR(20)   NOT NULL,
    title        VARCHAR(150)  NOT NULL,
    score        DECIMAL(6,2)  NOT NULL,
    CONSTRAINT pk_norm_grade             PRIMARY KEY (student_no, course_code, semester, title),
    CONSTRAINT fk_norm_grade_student     FOREIGN KEY (student_no)
                                         REFERENCES norm_student (student_no),
    CONSTRAINT fk_norm_grade_assignment  FOREIGN KEY (course_code, semester, title)
                                         REFERENCES norm_assignment (course_code, semester, title),
    CONSTRAINT ck_norm_score             CHECK (score >= 0)
);

-- ---------------------------------------------------------------------
-- 4. Populate decomposed tables with INSERT ... SELECT DISTINCT
-- ---------------------------------------------------------------------

INSERT INTO norm_student (student_no, first_name, last_name, enrollment_year)
SELECT DISTINCT student_no, first_name, last_name, enrollment_year
FROM grade_report_flat;

INSERT INTO norm_course (course_code, semester, course_name)
SELECT DISTINCT course_code, semester, course_name
FROM grade_report_flat;

INSERT INTO norm_assignment (course_code, semester, title, max_points)
SELECT DISTINCT course_code, semester, title, max_points
FROM grade_report_flat;

INSERT INTO norm_grade (student_no, course_code, semester, title, score)
SELECT DISTINCT student_no, course_code, semester, title, score
FROM grade_report_flat;

-- ---------------------------------------------------------------------
-- 5. Lossless-join verification (without EXCEPT)
-- ---------------------------------------------------------------------

-- 5a. Row-count summary across the flat, decomposed and joined relations
SELECT 'grade_report_flat' AS relation_name, COUNT(*) AS row_count FROM grade_report_flat
UNION ALL
SELECT 'norm_student',                       COUNT(*)              FROM norm_student
UNION ALL
SELECT 'norm_course',                        COUNT(*)              FROM norm_course
UNION ALL
SELECT 'norm_assignment',                    COUNT(*)              FROM norm_assignment
UNION ALL
SELECT 'norm_grade',                         COUNT(*)              FROM norm_grade
UNION ALL
SELECT 'reconstructed_join',                 COUNT(*)
FROM norm_grade g
INNER JOIN norm_student s
    ON g.student_no = s.student_no
INNER JOIN norm_assignment a
    ON g.course_code = a.course_code
   AND g.semester    = a.semester
   AND g.title       = a.title
INNER JOIN norm_course c
    ON a.course_code = c.course_code
   AND a.semester    = c.semester;

-- 5b. Flat rows missing from the joined result (expected: 0)
SELECT COUNT(*) AS missing_from_join_count
FROM grade_report_flat f
WHERE NOT EXISTS (
    SELECT 1
    FROM norm_grade g
    INNER JOIN norm_student s
        ON g.student_no = s.student_no
    INNER JOIN norm_assignment a
        ON g.course_code = a.course_code
       AND g.semester    = a.semester
       AND g.title       = a.title
    INNER JOIN norm_course c
        ON a.course_code = c.course_code
       AND a.semester    = c.semester
    WHERE s.student_no      = f.student_no
      AND s.first_name      = f.first_name
      AND s.last_name       = f.last_name
      AND s.enrollment_year = f.enrollment_year
      AND c.course_code     = f.course_code
      AND c.semester        = f.semester
      AND c.course_name     = f.course_name
      AND a.title           = f.title
      AND a.max_points      = f.max_points
      AND g.score           = f.score
);

-- 5c. Joined rows not present in the flat table (expected: 0)
SELECT COUNT(*) AS extra_in_join_count
FROM norm_grade g
INNER JOIN norm_student s
    ON g.student_no = s.student_no
INNER JOIN norm_assignment a
    ON g.course_code = a.course_code
   AND g.semester    = a.semester
   AND g.title       = a.title
INNER JOIN norm_course c
    ON a.course_code = c.course_code
   AND a.semester    = c.semester
WHERE NOT EXISTS (
    SELECT 1
    FROM grade_report_flat f
    WHERE f.student_no      = s.student_no
      AND f.first_name      = s.first_name
      AND f.last_name       = s.last_name
      AND f.enrollment_year = s.enrollment_year
      AND f.course_code     = c.course_code
      AND f.semester        = c.semester
      AND f.course_name     = c.course_name
      AND f.title           = a.title
      AND f.max_points      = a.max_points
      AND f.score           = g.score
);
