-- =====================================================================
-- SE 2230 Database Systems · Project 9.3 · Course-Management System
-- 02_data.sql : sample data
--
-- Run after 01_schema.sql on the freshly created database.
-- All people, e-mail addresses and files are fictional. password_hash
-- holds SHA-256 values of placeholder strings, not real passwords.
--
-- The data follows the rules in docs/relational_schema.md section 4
-- (BR2-BR13) so that it stays valid when the Phase 3 triggers are added:
--   * students submit and vote only in courses they are enrolled in
--   * submissions fall between published_at and due_date
--   * scores stay within max_points and are given by a teacher of the course
--   * one vote per student per poll, cast while the poll is open
--   * threads are opened by the owner of the graded submission
-- The checks at the end of this file report row counts and rule
-- violations (every violation count must be 0).
--
-- "Today" in the data is early December 2026 (2026-2027 Fall semester):
-- some assignments and polls are already closed, others are still open.
-- =====================================================================

USE se2230_course_management;
SET NAMES utf8mb4;

-- ---------------------------------------------------------------------
-- 1. Users: 20 teachers (user_id 1-20) and 32 students (user_id 21-52)
-- ---------------------------------------------------------------------

INSERT INTO app_user (user_id, user_type, email, password_hash, first_name, last_name, created_at) VALUES
( 1, 'T', 'ayse.demir@uni.example.edu',      SHA2('sample-user-01', 256), 'Ayşe',   'Demir',     '2020-09-01 09:00:00'),
( 2, 'T', 'mehmet.kaya@uni.example.edu',     SHA2('sample-user-02', 256), 'Mehmet', 'Kaya',      '2020-09-01 09:05:00'),
( 3, 'T', 'elif.sahin@uni.example.edu',      SHA2('sample-user-03', 256), 'Elif',   'Şahin',     '2020-09-01 09:10:00'),
( 4, 'T', 'burak.yildiz@uni.example.edu',    SHA2('sample-user-04', 256), 'Burak',  'Yıldız',    '2021-02-01 09:00:00'),
( 5, 'T', 'zeynep.arslan@uni.example.edu',   SHA2('sample-user-05', 256), 'Zeynep', 'Arslan',    '2019-09-02 09:00:00'),
( 6, 'T', 'can.ozturk@uni.example.edu',      SHA2('sample-user-06', 256), 'Can',    'Öztürk',    '2021-09-01 09:00:00'),
( 7, 'T', 'selin.aydin@uni.example.edu',     SHA2('sample-user-07', 256), 'Selin',  'Aydın',     '2022-02-01 09:00:00'),
( 8, 'T', 'emre.celik@uni.example.edu',      SHA2('sample-user-08', 256), 'Emre',   'Çelik',     '2019-09-02 09:30:00'),
( 9, 'T', 'deniz.koc@uni.example.edu',       SHA2('sample-user-09', 256), 'Deniz',  'Koç',       '2022-09-01 09:00:00'),
(10, 'T', 'gizem.polat@uni.example.edu',     SHA2('sample-user-10', 256), 'Gizem',  'Polat',     '2023-02-01 09:00:00'),
(11, 'T', 'serkan.guler@uni.example.edu',    SHA2('sample-user-11', 256), 'Serkan', 'Güler',     '2021-09-01 10:00:00'),
(12, 'T', 'esra.ozkan@uni.example.edu',      SHA2('sample-user-12', 256), 'Esra',   'Özkan',     '2020-02-03 09:00:00'),
(13, 'T', 'murat.acar@uni.example.edu',      SHA2('sample-user-13', 256), 'Murat',  'Acar',      '2023-09-01 09:00:00'),
(14, 'T', 'nihan.eren@uni.example.edu',      SHA2('sample-user-14', 256), 'Nihan',  'Eren',      '2018-09-03 09:00:00'),
(15, 'T', 'tarik.ates@uni.example.edu',      SHA2('sample-user-15', 256), 'Tarık',  'Ateş',      '2019-02-04 09:00:00'),
(16, 'T', 'seda.karakaya@uni.example.edu',   SHA2('sample-user-16', 256), 'Seda',   'Karakaya',  '2022-09-01 10:00:00'),
(17, 'T', 'baris.onal@uni.example.edu',      SHA2('sample-user-17', 256), 'Barış',  'Önal',      '2021-02-01 10:00:00'),
(18, 'T', 'kerem.erdogan@uni.example.edu',   SHA2('sample-user-18', 256), 'Kerem',  'Erdoğan',   '2024-09-02 09:00:00'),
(19, 'T', 'ece.kurt@uni.example.edu',        SHA2('sample-user-19', 256), 'Ece',    'Kurt',      '2024-09-02 09:10:00'),
(20, 'T', 'onur.aksoy@uni.example.edu',      SHA2('sample-user-20', 256), 'Onur',   'Aksoy',     '2025-02-03 09:00:00'),
(21, 'S', 'ahmet.yilmaz@stu.example.edu',    SHA2('sample-user-21', 256), 'Ahmet',  'Yılmaz',    '2023-09-01 12:00:00'),
(22, 'S', 'busra.dogan@stu.example.edu',     SHA2('sample-user-22', 256), 'Büşra',  'Doğan',     '2023-09-01 12:05:00'),
(23, 'S', 'cem.kilic@stu.example.edu',       SHA2('sample-user-23', 256), 'Cem',    'Kılıç',     '2023-09-01 12:10:00'),
(24, 'S', 'derya.aslan@stu.example.edu',     SHA2('sample-user-24', 256), 'Derya',  'Aslan',     '2023-09-01 12:15:00'),
(25, 'S', 'efe.cetin@stu.example.edu',       SHA2('sample-user-25', 256), 'Efe',    'Çetin',     '2023-09-01 12:20:00'),
(26, 'S', 'fulya.kara@stu.example.edu',      SHA2('sample-user-26', 256), 'Fulya',  'Kara',      '2023-09-01 12:25:00'),
(27, 'S', 'gokhan.kocak@stu.example.edu',    SHA2('sample-user-27', 256), 'Gökhan', 'Koçak',     '2023-09-01 12:30:00'),
(28, 'S', 'hande.kurtulus@stu.example.edu',  SHA2('sample-user-28', 256), 'Hande',  'Kurtuluş',  '2023-09-01 12:35:00'),
(29, 'S', 'ilker.ozdemir@stu.example.edu',   SHA2('sample-user-29', 256), 'İlker',  'Özdemir',   '2023-09-01 12:40:00'),
(30, 'S', 'melis.simsek@stu.example.edu',    SHA2('sample-user-30', 256), 'Melis',  'Şimşek',    '2023-09-01 12:45:00'),
(31, 'S', 'kaan.avci@stu.example.edu',       SHA2('sample-user-31', 256), 'Kaan',   'Avcı',      '2024-09-02 12:00:00'),
(32, 'S', 'leyla.tekin@stu.example.edu',     SHA2('sample-user-32', 256), 'Leyla',  'Tekin',     '2024-09-02 12:05:00'),
(33, 'S', 'mert.unal@stu.example.edu',       SHA2('sample-user-33', 256), 'Mert',   'Ünal',      '2024-09-02 12:10:00'),
(34, 'S', 'nazli.gunes@stu.example.edu',     SHA2('sample-user-34', 256), 'Nazlı',  'Güneş',     '2024-09-02 12:15:00'),
(35, 'S', 'ozan.bulut@stu.example.edu',      SHA2('sample-user-35', 256), 'Ozan',   'Bulut',     '2024-09-02 12:20:00'),
(36, 'S', 'pelin.korkmaz@stu.example.edu',   SHA2('sample-user-36', 256), 'Pelin',  'Korkmaz',   '2024-09-02 12:25:00'),
(37, 'S', 'riza.tas@stu.example.edu',        SHA2('sample-user-37', 256), 'Rıza',   'Taş',       '2024-09-02 12:30:00'),
(38, 'S', 'sena.yazici@stu.example.edu',     SHA2('sample-user-38', 256), 'Sena',   'Yazıcı',    '2024-09-02 12:35:00'),
(39, 'S', 'tolga.ucar@stu.example.edu',      SHA2('sample-user-39', 256), 'Tolga',  'Uçar',      '2024-09-02 12:40:00'),
(40, 'S', 'umut.karaca@stu.example.edu',     SHA2('sample-user-40', 256), 'Umut',   'Karaca',    '2024-09-02 12:45:00'),
(41, 'S', 'volkan.yalcin@stu.example.edu',   SHA2('sample-user-41', 256), 'Volkan', 'Yalçın',    '2025-09-01 12:00:00'),
(42, 'S', 'yagmur.erdem@stu.example.edu',    SHA2('sample-user-42', 256), 'Yağmur', 'Erdem',     '2025-09-01 12:05:00'),
(43, 'S', 'zehra.bozkurt@stu.example.edu',   SHA2('sample-user-43', 256), 'Zehra',  'Bozkurt',   '2025-09-01 12:10:00'),
(44, 'S', 'arda.tunc@stu.example.edu',       SHA2('sample-user-44', 256), 'Arda',   'Tunç',      '2025-09-01 12:15:00'),
(45, 'S', 'berk.sezer@stu.example.edu',      SHA2('sample-user-45', 256), 'Berk',   'Sezer',     '2025-09-01 12:20:00'),
(46, 'S', 'ceren.akin@stu.example.edu',      SHA2('sample-user-46', 256), 'Ceren',  'Akın',      '2025-09-01 12:25:00'),
(47, 'S', 'doruk.isik@stu.example.edu',      SHA2('sample-user-47', 256), 'Doruk',  'Işık',      '2025-09-01 12:30:00'),
(48, 'S', 'ebru.altun@stu.example.edu',      SHA2('sample-user-48', 256), 'Ebru',   'Altun',     '2025-09-01 12:35:00'),
(49, 'S', 'furkan.keskin@stu.example.edu',   SHA2('sample-user-49', 256), 'Furkan', 'Keskin',    '2025-09-01 12:40:00'),
(50, 'S', 'gul.duman@stu.example.edu',       SHA2('sample-user-50', 256), 'Gül',    'Duman',     '2025-09-01 12:45:00'),
(51, 'S', 'hakan.sari@stu.example.edu',      SHA2('sample-user-51', 256), 'Hakan',  'Sarı',      '2025-09-01 12:50:00'),
(52, 'S', 'irem.cosar@stu.example.edu',      SHA2('sample-user-52', 256), 'İrem',   'Coşar',     '2025-09-01 12:55:00');

INSERT INTO teacher (user_id, title, department) VALUES
( 1, 'Prof. Dr.',          'Software Engineering'),
( 2, 'Assoc. Prof. Dr.',   'Software Engineering'),
( 3, 'Asst. Prof. Dr.',    'Computer Engineering'),
( 4, 'Dr.',                'Mathematics'),
( 5, 'Prof. Dr.',          'Software Engineering'),
( 6, 'Asst. Prof. Dr.',    'Software Engineering'),
( 7, 'Lecturer',           'Software Engineering'),
( 8, 'Assoc. Prof. Dr.',   'Computer Engineering'),
( 9, 'Dr.',                'Computer Engineering'),
(10, 'Lecturer',           'Software Engineering'),
(11, 'Asst. Prof. Dr.',    'Software Engineering'),
(12, 'Assoc. Prof. Dr.',   'Mathematics'),
(13, 'Lecturer',           'Mathematics'),
(14, 'Prof. Dr.',          'Industrial Engineering'),
(15, 'Assoc. Prof. Dr.',   'Electrical and Electronics Engineering'),
(16, 'Dr.',                'Software Engineering'),
(17, 'Asst. Prof. Dr.',    'Electrical and Electronics Engineering'),
(18, 'Research Assistant', 'Software Engineering'),
(19, 'Research Assistant', 'Software Engineering'),
(20, 'Research Assistant', 'Computer Engineering');

INSERT INTO student (user_id, student_no, enrollment_year) VALUES
(21, '20230001', 2023), (22, '20230002', 2023), (23, '20230003', 2023), (24, '20230004', 2023),
(25, '20230005', 2023), (26, '20230006', 2023), (27, '20230007', 2023), (28, '20230008', 2023),
(29, '20230009', 2023), (30, '20230010', 2023), (31, '20240001', 2024), (32, '20240002', 2024),
(33, '20240003', 2024), (34, '20240004', 2024), (35, '20240005', 2024), (36, '20240006', 2024),
(37, '20240007', 2024), (38, '20240008', 2024), (39, '20240009', 2024), (40, '20240010', 2024),
(41, '20250001', 2025), (42, '20250002', 2025), (43, '20250003', 2025), (44, '20250004', 2025),
(45, '20250005', 2025), (46, '20250006', 2025), (47, '20250007', 2025), (48, '20250008', 2025),
(49, '20250009', 2025), (50, '20250010', 2025), (51, '20250011', 2025), (52, '20250012', 2025);

-- ---------------------------------------------------------------------
-- 2. Courses: 16 offerings in 2026-2027 Fall and 4 earlier offerings.
--    Courses 1-4 are the core courses that every student takes.
-- ---------------------------------------------------------------------

INSERT INTO course (course_id, course_code, course_name, semester) VALUES
( 1, 'SE 2230',   'Database Systems',                         '2026-2027 Fall'),
( 2, 'SE 2224',   'Software System Analysis',                 '2026-2027 Fall'),
( 3, 'CE 2206',   'Data Structures',                          '2026-2027 Fall'),
( 4, 'MATH 2050', 'Probability and Statistics',               '2026-2027 Fall'),
( 5, 'SE 3310',   'Software Architecture',                    '2026-2027 Fall'),
( 6, 'SE 3326',   'Software Testing',                         '2026-2027 Fall'),
( 7, 'SE 3002',   'Human-Computer Interaction',               '2026-2027 Fall'),
( 8, 'CE 3101',   'Operating Systems',                        '2026-2027 Fall'),
( 9, 'CE 3204',   'Computer Networks',                        '2026-2027 Fall'),
(10, 'SE 1101',   'Introduction to Programming',              '2026-2027 Fall'),
(11, 'SE 4458',   'Cloud Computing',                          '2026-2027 Fall'),
(12, 'MATH 2240', 'Linear Algebra',                           '2026-2027 Fall'),
(13, 'MATH 1131', 'Calculus I',                               '2026-2027 Fall'),
(14, 'IE 2210',   'Operations Research',                      '2026-2027 Fall'),
(15, 'EEE 2101',  'Digital Logic Design',                     '2026-2027 Fall'),
(16, 'SE 4410',   'Machine Learning Applications',            '2026-2027 Fall'),
(17, 'SE 2230',   'Database Systems',                         '2025-2026 Fall'),
(18, 'SE 2224',   'Software System Analysis',                 '2025-2026 Fall'),
(19, 'CE 2206',   'Data Structures',                          '2025-2026 Spring'),
(20, 'SE 3310',   'Software Architecture',                    '2025-2026 Spring');

-- Every course has a main teacher. Research assistants 18-20 and
-- teacher 17 co-teach a second course.
INSERT INTO teaches (teacher_id, course_id) VALUES
( 1,  1), ( 2,  2), ( 3,  3), ( 4,  4), ( 5,  5), ( 6,  6), ( 7,  7), ( 8,  8),
( 9,  9), (10, 10), (11, 11), (12, 12), (13, 13), (14, 14), (15, 15), (16, 16),
( 1, 17), ( 2, 18), ( 3, 19), ( 5, 20),
(18,  1), (19,  2), (20,  3), (17, 15);

-- ---------------------------------------------------------------------
-- 3. Enrollments
-- ---------------------------------------------------------------------

-- Every student takes the four core courses of 2026-2027 Fall.
INSERT INTO enrollment (student_id, course_id, enrolled_at)
SELECT s.user_id, c.course_id,
       TIMESTAMP('2026-09-14 09:00:00') + INTERVAL (s.user_id * 3 + c.course_id) MINUTE
FROM student s
JOIN course c ON c.course_id BETWEEN 1 AND 4;

-- One elective per student among courses 5-16.
INSERT INTO enrollment (student_id, course_id, enrolled_at)
SELECT s.user_id, 5 + s.user_id MOD 12,
       TIMESTAMP('2026-09-15 10:00:00') + INTERVAL s.user_id MINUTE
FROM student s;

-- Earlier semesters: students 21-40 took a 2025-2026 Fall course,
-- students 41-52 a 2025-2026 Spring course.
INSERT INTO enrollment (student_id, course_id, enrolled_at)
SELECT s.user_id,
       CASE WHEN s.user_id <= 30 THEN 17
            WHEN s.user_id <= 40 THEN 18
            WHEN s.user_id <= 46 THEN 19
            ELSE 20 END,
       CASE WHEN s.user_id <= 40 THEN TIMESTAMP('2025-09-15 09:00:00')
            ELSE TIMESTAMP('2026-02-16 09:00:00') END + INTERVAL s.user_id MINUTE
FROM student s;

-- ---------------------------------------------------------------------
-- 4. Assignments. Each publisher teaches the course (fk_assignment_teaches).
--    Every submission window is at least 14 days long.
-- ---------------------------------------------------------------------

INSERT INTO assignment (assignment_id, course_id, published_by, title, description, due_date, max_points, published_at) VALUES
-- core courses, deadlines passed
( 1,  1,  1, 'ER Diagram',                     'Draw the ER diagram of the term project in Chen notation.',            '2026-10-19 23:59:00', 100.00, '2026-10-05 09:00:00'),
( 2,  1, 18, 'SQL Queries Homework',           'Write the ten queries listed in the handout.',                        '2026-11-09 23:59:00', 100.00, '2026-10-26 09:00:00'),
( 3,  2,  2, 'Requirements Specification',     'Write the requirements specification of the case study.',             '2026-10-20 23:59:00',  50.00, '2026-10-06 09:00:00'),
( 4,  2, 19, 'Use Case Model',                 'Prepare the use case diagram and two detailed use cases.',            '2026-11-10 23:59:00',  50.00, '2026-10-27 09:00:00'),
( 5,  3,  3, 'Linked List Implementation',     'Implement a doubly linked list with iterator support.',               '2026-10-21 23:59:00',  20.00, '2026-10-07 09:00:00'),
( 6,  3,  3, 'Binary Search Tree',             'Implement insertion, deletion and in-order traversal.',               '2026-11-11 23:59:00',  20.00, '2026-10-28 09:00:00'),
( 7,  4,  4, 'Problem Set 1',                  'Counting, conditional probability and Bayes rule.',                   '2026-10-22 23:59:00',  10.00, '2026-10-08 09:00:00'),
( 8,  4,  4, 'Problem Set 2',                  'Discrete and continuous random variables.',                           '2026-11-12 23:59:00',  10.00, '2026-10-29 09:00:00'),
-- core courses, deadlines still ahead (9, 10 and 12 close in January 2027
-- so that every core course has an open assignment on the demo day)
( 9,  1,  1, 'Normalization Report',           'Decompose the given table into BCNF and prove losslessness.',         '2027-01-11 23:59:00', 100.00, '2026-11-23 09:00:00'),
(10,  2,  2, 'Design Document',                'Describe the system design with class and sequence diagrams.',        '2027-01-12 23:59:00', 100.00, '2026-11-24 09:00:00'),
(11,  3, 20, 'Graph Algorithms',               'Implement BFS, DFS and Dijkstra on the given graphs.',                '2026-12-21 23:59:00',  20.00, '2026-11-25 09:00:00'),
(12,  4,  4, 'Problem Set 3',                  'Sampling distributions and confidence intervals.',                    '2027-01-13 23:59:00',  10.00, '2026-11-26 09:00:00'),
-- electives (odd ids closed, even ids open)
(13,  5,  5, 'Architecture Style Comparison',  'Compare two architecture styles for the given system.',                '2026-11-02 23:59:00', 100.00, '2026-10-12 09:00:00'),
(14,  6,  6, 'Unit Test Suite',                'Write unit tests that reach 80% branch coverage.',                    '2026-12-15 23:59:00', 100.00, '2026-11-16 09:00:00'),
(15,  7,  7, 'Usability Evaluation',           'Run a heuristic evaluation of a public web site.',                    '2026-11-04 23:59:00', 100.00, '2026-10-14 09:00:00'),
(16,  8,  8, 'Process Scheduling Simulator',   'Simulate FCFS, SJF and round-robin scheduling.',                      '2026-12-20 23:59:00', 100.00, '2026-11-18 09:00:00'),
(17,  9,  9, 'Socket Programming Lab',         'Build a simple TCP chat client and server.',                          '2026-11-06 23:59:00',  50.00, '2026-10-16 09:00:00'),
(18, 10, 10, 'Loops and Functions Lab',        'Solve the five exercises using loops and functions.',                 '2026-12-11 23:59:00',  20.00, '2026-11-20 09:00:00'),
(19, 11, 11, 'Cloud Deployment Report',        'Deploy a small web service and report the costs.',                    '2026-11-09 23:59:00', 100.00, '2026-10-19 09:00:00'),
(20, 12, 12, 'Matrix Operations Homework',     'Determinants, inverses and rank.',                                    '2026-12-17 23:59:00',  30.00, '2026-11-23 09:00:00'),
(21, 13, 13, 'Limits and Derivatives',         'Evaluate the limits and derivatives in the worksheet.',               '2026-11-04 23:59:00',  30.00, '2026-10-21 09:00:00'),
(22, 14, 14, 'Linear Programming Model',       'Model and solve the production planning problem.',                    '2026-12-22 23:59:00',  50.00, '2026-11-24 09:00:00'),
(23, 15, 17, 'Combinational Circuit Design',   'Design and simulate a 4-bit adder.',                                  '2026-11-13 23:59:00',  50.00, '2026-10-23 09:00:00'),
(24, 16, 16, 'Model Training Report',          'Train and evaluate a model on the chosen dataset.',                   '2027-01-08 23:59:00', 100.00, '2026-11-25 09:00:00'),
-- earlier semesters
(25, 17,  1, 'Final Project',                  'Design and implement a small database application.',                  '2025-12-15 23:59:00', 100.00, '2025-11-03 09:00:00'),
(26, 18,  2, 'Analysis Report',                'Analyse the given business process and model it.',                    '2025-12-16 23:59:00', 100.00, '2025-11-04 09:00:00'),
(27, 19,  3, 'Hash Table Lab',                 'Implement a hash table with open addressing.',                        '2026-03-23 23:59:00',  20.00, '2026-03-09 09:00:00'),
(28, 20,  5, 'Architecture Case Study',        'Evaluate the architecture of the given system.',                      '2026-04-27 23:59:00', 100.00, '2026-04-06 09:00:00');

-- ---------------------------------------------------------------------
-- 5. Submissions
--    Submission time = published_at + 1..12 days + 0..9 hours, so it is
--    always before the due date. Students whose id is a multiple of 5
--    update their submission one day later (still before the deadline).
--    Content type varies: file only, text only, or both.
-- ---------------------------------------------------------------------

-- 5a. 240 rows from a recursive CTE: students 21-50 (n = 1..30) submit
--     every closed assignment of the core courses (assignments 1-8).
--     Students 51 and 52 submit nothing, so reports show missing work.
INSERT INTO submission (assignment_id, submission_no, student_id, content, file_url, submitted_at, updated_at)
WITH RECURSIVE seq (n) AS (
    SELECT 1
    UNION ALL
    SELECT n + 1 FROM seq WHERE n < 30
)
SELECT a.assignment_id,
       seq.n                                   AS submission_no,
       20 + seq.n                              AS student_id,
       CASE WHEN (20 + seq.n) MOD 3 = 0 THEN NULL
            ELSE CONCAT('Solution notes for "', a.title, '".') END,
       CASE WHEN (20 + seq.n) MOD 3 = 1 THEN NULL
            ELSE CONCAT('https://files.example.edu/submissions/', a.assignment_id, '/', 20 + seq.n, '.pdf') END,
       a.published_at
         + INTERVAL (1 + ((20 + seq.n) * 7 + a.assignment_id * 3) MOD 12) DAY
         + INTERVAL (((20 + seq.n) * 13) MOD 600) MINUTE,
       CASE WHEN (20 + seq.n) MOD 5 = 0 THEN
            a.published_at
              + INTERVAL (2 + ((20 + seq.n) * 7 + a.assignment_id * 3) MOD 12) DAY
              + INTERVAL (((20 + seq.n) * 13) MOD 600) MINUTE
       END
FROM seq
JOIN assignment a ON a.assignment_id BETWEEN 1 AND 8
ORDER BY a.assignment_id, seq.n;

-- 5b. Closed elective assignments and earlier semesters: every enrolled
--     student submits. submission_no is numbered per assignment.
INSERT INTO submission (assignment_id, submission_no, student_id, content, file_url, submitted_at, updated_at)
SELECT x.assignment_id,
       ROW_NUMBER() OVER (PARTITION BY x.assignment_id ORDER BY x.student_id),
       x.student_id,
       CASE WHEN x.student_id MOD 3 = 0 THEN NULL
            ELSE CONCAT('Solution notes for "', x.title, '".') END,
       CASE WHEN x.student_id MOD 3 = 1 THEN NULL
            ELSE CONCAT('https://files.example.edu/submissions/', x.assignment_id, '/', x.student_id, '.pdf') END,
       x.published_at
         + INTERVAL (1 + (x.student_id * 7 + x.assignment_id * 3) MOD 12) DAY
         + INTERVAL ((x.student_id * 13) MOD 600) MINUTE,
       CASE WHEN x.student_id MOD 5 = 0 THEN
            x.published_at
              + INTERVAL (2 + (x.student_id * 7 + x.assignment_id * 3) MOD 12) DAY
              + INTERVAL ((x.student_id * 13) MOD 600) MINUTE
       END
FROM (
    SELECT a.assignment_id, a.title, a.published_at, e.student_id
    FROM assignment a
    JOIN enrollment e ON e.course_id = a.course_id
    WHERE a.assignment_id IN (13, 15, 17, 19, 21, 23, 25, 26, 27, 28)
) AS x
ORDER BY x.assignment_id, x.student_id;

-- ---------------------------------------------------------------------
-- 6. Grades, given by the teacher who published the assignment.
--    Score = 55-100 % of max_points. Assignments 4, 6, 8 and half of
--    assignment 2 are not graded yet.
-- ---------------------------------------------------------------------

INSERT INTO grade (assignment_id, submission_no, teacher_id, score, feedback, graded_at)
SELECT x.assignment_id,
       x.submission_no,
       x.published_by,
       ROUND(x.max_points * x.pct / 100, 1),
       CASE WHEN x.pct >= 85 THEN 'Excellent work.'
            WHEN x.pct >= 70 THEN 'Good work with a few minor issues.'
            ELSE 'Several parts are incomplete; see the comments in your file.' END,
       x.due_date + INTERVAL (1 + x.student_id MOD 5) DAY + INTERVAL (x.submission_no * 7) MINUTE
FROM (
    SELECT s.assignment_id, s.submission_no, s.student_id,
           a.published_by, a.max_points, a.due_date,
           55 + (s.student_id * 37 + s.assignment_id * 11) MOD 46 AS pct
    FROM submission s
    JOIN assignment a ON a.assignment_id = s.assignment_id
    WHERE s.assignment_id IN (1, 3, 5, 7, 13, 15, 17, 19, 21, 23, 25, 26, 27, 28)
       OR (s.assignment_id = 2 AND s.submission_no <= 15)
) AS x
ORDER BY x.assignment_id, x.submission_no;

-- ---------------------------------------------------------------------
-- 7. Grade discussions: the owners of the first eight graded submissions
--    of assignments 1, 3 and 5 open one thread each (24 threads).
--    Threads with submission_no <= 4 are resolved, the others are open.
-- ---------------------------------------------------------------------

INSERT INTO discussion_thread (grade_id, student_id, subject, thread_type, status, opened_at, resolved_at)
SELECT g.grade_id,
       s.student_id,
       CONCAT(IF(g.submission_no MOD 2 = 0, 'Regrade request: ', 'Question about '), a.title),
       IF(g.submission_no MOD 2 = 0, 'regrade_request', 'question'),
       IF(g.submission_no <= 4, 'resolved', 'open'),
       g.graded_at + INTERVAL 1 DAY,
       IF(g.submission_no <= 4, g.graded_at + INTERVAL 3 DAY, NULL)
FROM grade g
JOIN submission s ON s.assignment_id = g.assignment_id AND s.submission_no = g.submission_no
JOIN assignment a ON a.assignment_id = g.assignment_id
WHERE g.assignment_id IN (1, 3, 5) AND g.submission_no <= 8
ORDER BY g.assignment_id, g.submission_no;

-- Message 1: the student explains the question.
INSERT INTO message (thread_id, message_no, author_id, body, sent_at)
SELECT t.thread_id, 1, t.student_id,
       IF(t.thread_type = 'regrade_request',
          'I think some points were deducted by mistake. Could you check my submission again?',
          'Could you explain which parts of my submission lost points?'),
       t.opened_at
FROM discussion_thread t
ORDER BY t.thread_id;

-- Message 2: the grading teacher answers one day later.
INSERT INTO message (thread_id, message_no, author_id, body, sent_at)
SELECT t.thread_id, 2, g.teacher_id,
       IF(t.thread_type = 'regrade_request',
          'I reviewed your submission again. The deduction is explained in the feedback; the grade stays the same.',
          'The missing points are explained in the feedback. Let me know if anything is still unclear.'),
       t.opened_at + INTERVAL 1 DAY
FROM discussion_thread t
JOIN grade g ON g.grade_id = t.grade_id
ORDER BY t.thread_id;

-- Message 3: in resolved threads the student replies before the thread closes.
INSERT INTO message (thread_id, message_no, author_id, body, sent_at)
SELECT t.thread_id, 3, t.student_id,
       'Thank you, that answers my question.',
       t.opened_at + INTERVAL 46 HOUR
FROM discussion_thread t
WHERE t.status = 'resolved'
ORDER BY t.thread_id;

-- ---------------------------------------------------------------------
-- 8. Polls: one per course, created by a teacher of the course, and a
--    second poll in SE 2230 (poll 21) that stays open until 15 Jan 2027,
--    so a student can vote in the demo. Poll 21 has no votes yet.
--    Polls closing after 2026-12-03 are still open.
-- ---------------------------------------------------------------------

INSERT INTO poll (poll_id, course_id, created_by, question, created_at, closes_at) VALUES
( 1,  1,  1, 'Which topic should we review before the midterm?',      '2026-10-20 10:00:00', '2026-10-27 23:59:00'),
( 2,  2,  2, 'Which format do you prefer for project presentations?', '2026-11-02 10:00:00', '2026-11-09 23:59:00'),
( 3,  3,  3, 'Which time suits you best for an extra lab session?',   '2026-11-25 10:00:00', '2026-12-08 23:59:00'),
( 4,  4,  4, 'Should the final exam allow a formula sheet?',          '2026-11-27 10:00:00', '2026-12-11 23:59:00'),
( 5,  5,  5, 'Which architecture style should the next case study cover?', '2026-10-15 10:00:00', '2026-10-22 23:59:00'),
( 6,  6,  6, 'Which testing tool should we use in the lab?',          '2026-10-16 10:00:00', '2026-10-23 23:59:00'),
( 7,  7,  7, 'How useful was the usability workshop?',                '2026-11-05 10:00:00', '2026-11-12 23:59:00'),
( 8,  8,  8, 'Which date do you prefer for the make-up quiz?',        '2026-11-26 10:00:00', '2026-12-09 23:59:00'),
( 9,  9,  9, 'Which protocol should the next lab focus on?',          '2026-10-19 10:00:00', '2026-10-26 23:59:00'),
(10, 10, 10, 'Which language do you want for the optional exercises?', '2026-10-20 10:00:00', '2026-10-30 23:59:00'),
(11, 11, 11, 'Which cloud provider should the demo use?',             '2026-11-03 10:00:00', '2026-11-10 23:59:00'),
(12, 12, 12, 'How difficult was the eigenvalues homework?',           '2026-11-24 10:00:00', '2026-12-06 23:59:00'),
(13, 13, 13, 'Would you attend a weekend problem session?',           '2026-10-22 10:00:00', '2026-10-29 23:59:00'),
(14, 14, 14, 'Which solver should we use in the lab?',                '2026-10-23 10:00:00', '2026-10-30 23:59:00'),
(15, 15, 17, 'Which simulation tool do you prefer?',                  '2026-10-26 10:00:00', '2026-11-02 23:59:00'),
(16, 16, 16, 'Which dataset should the term project use?',            '2026-11-27 10:00:00', '2026-12-12 23:59:00'),
(17, 17,  1, 'Which DBMS should the course use next year?',           '2025-12-01 10:00:00', '2025-12-08 23:59:00'),
(18, 18,  2, 'Which modeling tool do you prefer?',                    '2025-10-20 10:00:00', '2025-10-27 23:59:00'),
(19, 19,  3, 'Which topic was the hardest this semester?',            '2026-04-20 10:00:00', '2026-04-27 23:59:00'),
(20, 20,  5, 'Should the case study be done in pairs?',               '2026-03-16 10:00:00', '2026-03-23 23:59:00'),
(21,  1,  1, 'Which topic should the final review session cover?',   '2026-12-15 10:00:00', '2027-01-15 23:59:00');

INSERT INTO poll_option (poll_id, option_no, option_text) VALUES
( 1, 1, 'Normalization'),        ( 1, 2, 'SQL joins'),               ( 1, 3, 'ER modeling'),
( 2, 1, 'In class'),             ( 2, 2, 'Recorded video'),          ( 2, 3, 'Poster session'),
( 3, 1, 'Monday 17:00'),         ( 3, 2, 'Wednesday 17:00'),         ( 3, 3, 'Friday 13:00'),
( 4, 1, 'Yes, one page'),        ( 4, 2, 'Yes, two pages'),          ( 4, 3, 'No'),
( 5, 1, 'Microservices'),        ( 5, 2, 'Event-driven'),            ( 5, 3, 'Layered'),
( 6, 1, 'JUnit'),                ( 6, 2, 'pytest'),                  ( 6, 3, 'Jest'),
( 7, 1, 'Very useful'),          ( 7, 2, 'Somewhat useful'),         ( 7, 3, 'Not useful'),
( 8, 1, '12 December'),          ( 8, 2, '15 December'),             ( 8, 3, '17 December'),
( 9, 1, 'HTTP'),                 ( 9, 2, 'DNS'),                     ( 9, 3, 'TCP congestion control'),
(10, 1, 'Python'),               (10, 2, 'Java'),                    (10, 3, 'C'),
(11, 1, 'AWS'),                  (11, 2, 'Azure'),                   (11, 3, 'Google Cloud'),
(12, 1, 'Easy'),                 (12, 2, 'Moderate'),                (12, 3, 'Hard'),
(13, 1, 'Yes'),                  (13, 2, 'Maybe'),                   (13, 3, 'No'),
(14, 1, 'Excel Solver'),         (14, 2, 'Python PuLP'),             (14, 3, 'LINGO'),
(15, 1, 'Logisim'),              (15, 2, 'Quartus'),                 (15, 3, 'Digital'),
(16, 1, 'Housing prices'),       (16, 2, 'Customer churn'),          (16, 3, 'Image classification'),
(17, 1, 'MySQL'),                (17, 2, 'PostgreSQL'),              (17, 3, 'SQLite'),
(18, 1, 'draw.io'),              (18, 2, 'StarUML'),                 (18, 3, 'Visual Paradigm'),
(19, 1, 'Trees'),                (19, 2, 'Graphs'),                  (19, 3, 'Hashing'),
(20, 1, 'Yes, in pairs'),        (20, 2, 'No, individually'),        (20, 3, 'Groups of three'),
(21, 1, 'Transactions'),         (21, 2, 'Indexes and EXPLAIN'),     (21, 3, 'Triggers and procedures');

-- Votes: enrolled students vote once per poll within 1-47 hours after the
-- poll opens. Every fourth student does not vote. Poll 21 gets no votes.
INSERT INTO vote (student_id, poll_id, option_no, voted_at)
SELECT e.student_id,
       p.poll_id,
       1 + (e.student_id + p.poll_id) MOD 3,
       p.created_at + INTERVAL (1 + e.student_id MOD 47) HOUR
FROM enrollment e
JOIN poll p ON p.course_id = e.course_id
WHERE e.student_id MOD 4 <> 0
  AND p.poll_id <> 21
ORDER BY p.poll_id, e.student_id;

-- =====================================================================
-- 9. Checks
-- =====================================================================

-- 9a. Row counts (every main table 20+, submission 200+).
SELECT 'app_user'          AS table_name, COUNT(*) AS row_count FROM app_user
UNION ALL SELECT 'student',           COUNT(*) FROM student
UNION ALL SELECT 'teacher',           COUNT(*) FROM teacher
UNION ALL SELECT 'course',            COUNT(*) FROM course
UNION ALL SELECT 'teaches',           COUNT(*) FROM teaches
UNION ALL SELECT 'enrollment',        COUNT(*) FROM enrollment
UNION ALL SELECT 'assignment',        COUNT(*) FROM assignment
UNION ALL SELECT 'submission',        COUNT(*) FROM submission
UNION ALL SELECT 'grade',             COUNT(*) FROM grade
UNION ALL SELECT 'discussion_thread', COUNT(*) FROM discussion_thread
UNION ALL SELECT 'message',           COUNT(*) FROM message
UNION ALL SELECT 'poll',              COUNT(*) FROM poll
UNION ALL SELECT 'poll_option',       COUNT(*) FROM poll_option
UNION ALL SELECT 'vote',              COUNT(*) FROM vote;

-- 9b. Business rules from docs/relational_schema.md section 4.
--     Every violation count must be 0.
SELECT 'BR1 user without exactly one subtype row' AS rule_checked, COUNT(*) AS violations
FROM app_user u
WHERE (SELECT COUNT(*) FROM student s WHERE s.user_id = u.user_id)
    + (SELECT COUNT(*) FROM teacher t WHERE t.user_id = u.user_id) <> 1
UNION ALL
SELECT 'BR2 submission by a student not enrolled in the course', COUNT(*)
FROM submission s
JOIN assignment a ON a.assignment_id = s.assignment_id
WHERE NOT EXISTS (SELECT 1 FROM enrollment e
                  WHERE e.student_id = s.student_id AND e.course_id = a.course_id)
UNION ALL
SELECT 'BR3 submission outside published_at .. due_date', COUNT(*)
FROM submission s
JOIN assignment a ON a.assignment_id = s.assignment_id
WHERE s.submitted_at < a.published_at
   OR s.submitted_at > a.due_date
   OR s.updated_at  > a.due_date
UNION ALL
SELECT 'BR4 submission changed after it was graded', COUNT(*)
FROM submission s
JOIN grade g ON g.assignment_id = s.assignment_id AND g.submission_no = s.submission_no
WHERE g.graded_at < COALESCE(s.updated_at, s.submitted_at)
UNION ALL
SELECT 'BR5 score above max_points', COUNT(*)
FROM grade g
JOIN assignment a ON a.assignment_id = g.assignment_id
WHERE g.score > a.max_points
UNION ALL
SELECT 'BR6 grade given by a teacher who does not teach the course', COUNT(*)
FROM grade g
JOIN assignment a ON a.assignment_id = g.assignment_id
WHERE NOT EXISTS (SELECT 1 FROM teaches t
                  WHERE t.teacher_id = g.teacher_id AND t.course_id = a.course_id)
UNION ALL
SELECT 'BR7 thread opened by someone other than the submission owner', COUNT(*)
FROM discussion_thread t
JOIN grade g ON g.grade_id = t.grade_id
JOIN submission s ON s.assignment_id = g.assignment_id AND s.submission_no = g.submission_no
WHERE t.student_id <> s.student_id
UNION ALL
SELECT 'BR8 message author is neither the thread student nor a course teacher', COUNT(*)
FROM message m
JOIN discussion_thread t ON t.thread_id = m.thread_id
JOIN grade g ON g.grade_id = t.grade_id
JOIN assignment a ON a.assignment_id = g.assignment_id
WHERE m.author_id <> t.student_id
  AND NOT EXISTS (SELECT 1 FROM teaches tc
                  WHERE tc.teacher_id = m.author_id AND tc.course_id = a.course_id)
UNION ALL
SELECT 'BR9 vote by a non-enrolled student or outside the poll period', COUNT(*)
FROM vote v
JOIN poll p ON p.poll_id = v.poll_id
WHERE v.voted_at < p.created_at
   OR v.voted_at > p.closes_at
   OR NOT EXISTS (SELECT 1 FROM enrollment e
                  WHERE e.student_id = v.student_id AND e.course_id = p.course_id)
UNION ALL
SELECT 'BR10 poll with fewer than two options', COUNT(*)
FROM poll p
WHERE (SELECT COUNT(*) FROM poll_option o WHERE o.poll_id = p.poll_id) < 2
UNION ALL
SELECT 'BR11 submission_no not numbered 1..n per assignment', COUNT(*)
FROM (SELECT assignment_id FROM submission
      GROUP BY assignment_id HAVING MAX(submission_no) <> COUNT(*)) AS x
UNION ALL
SELECT 'BR11 message_no not numbered 1..n per thread', COUNT(*)
FROM (SELECT thread_id FROM message
      GROUP BY thread_id HAVING MAX(message_no) <> COUNT(*)) AS x
UNION ALL
SELECT 'BR12 course without a teacher', COUNT(*)
FROM course c
WHERE NOT EXISTS (SELECT 1 FROM teaches t WHERE t.course_id = c.course_id)
UNION ALL
SELECT 'BR13 message sent after its thread was resolved', COUNT(*)
FROM message m
JOIN discussion_thread t ON t.thread_id = m.thread_id
WHERE t.status = 'resolved' AND m.sent_at > t.resolved_at
UNION ALL
SELECT 'BR13 grade with more than one open thread', COUNT(*)
FROM (SELECT grade_id FROM discussion_thread
      WHERE status = 'open'
      GROUP BY grade_id HAVING COUNT(*) > 1) AS x;
