# SE 2230 Database Systems — Course Management System

Project 9.3 · 2026–2027 Fall, Section 1 · Üzeyir Yasin Karatoprak (23070001083), Nisan Coşkun (23070001045), Yavuzalp Yavan (24070001009)

Repository: `se2230-course-management` (setup from a clean MySQL 8 server: run `sql/01` → `sql/07` in order, then the Flask app in `app/`; see `README.md`).

## 1. Project and requirements

The system supports a university course the way a small learning-management system does. Teachers create course offerings, enroll students, publish assignments and grade the submissions. Students submit their work before the deadline, read their grades and open a discussion when they question a grade. Teachers also run short polls in a course. The instructor approved six core use cases:

| Use case | Summary |
|---|---|
| UC1 Course & assignment management | A teacher creates a course offering, enrolls students and publishes assignments with a due date and maximum points. |
| UC2 Assignment submission | An enrolled student submits text or a file link before the deadline and may resubmit until it is graded. |
| UC3 Grading & feedback | A teacher of the course gives one grade with feedback per submission and may update it; every change is audited. |
| UC4 Grade discussion | The student opens a question or regrade thread on their own grade; the student and the course teachers reply; a teacher resolves it. |
| UC5 Course polls | A teacher creates a poll with at least two options; each enrolled student votes once while it is open. |
| UC6 Progress & reporting | Students see their grades and upcoming deadlines; teachers see submission counts and averages. |

**Requirement statements.**

| ID | Requirement |
|---|---|
| R1 | Each user has a unique email, a hashed password, a name and a creation time, and is exactly one of student or teacher. |
| R2 | A student has a unique student number and an enrollment year; a teacher has a title and a department. |
| R3 | A teacher creates a course with a code, name and semester. Every course has at least one teacher; a teacher may teach many courses. |
| R4 | A teacher enrolls a student in a course they teach, at most once per course; the enrollment time is recorded. |
| R5 | A teacher publishes an assignment for a course they teach, with a title, description, due date and maximum points; the publisher and time are recorded. |
| R6 | An enrolled student submits text and/or a file URL before the due date, with at most one submission per assignment. |
| R7 | A student updates their submission until the due date or until it is graded, whichever comes first. |
| R8 | A teacher of the course gives one grade (score and feedback) per submission and may update it; the score is between 0 and the maximum points. |
| R9 | A student opens a discussion thread (question or regrade request) about the grade of their own submission. |
| R10 | The thread's student and the course teachers post messages in it; a teacher of the course resolves it. |
| R11 | A teacher creates a poll with at least two options for a course they teach; each enrolled student votes for at most one option before it closes. |
| R12 | Students view their own grades and upcoming deadlines; teachers view submission counts and average scores per assignment. |

The project is built in four phases: the ER design (Phase 1), the relational schema, sample data and normalization case study (Phase 2), queries, views, routines, triggers and roles (Phase 3), and a Flask web application on top of the database (Phase 4).
