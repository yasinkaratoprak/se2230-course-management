# Phase 1 Use Cases, Requirements and Assumptions

This document details the six instructor-approved core use cases listed in the [README](../README.md), states the system requirements in plain English and lists the rules the [ER diagram](er_diagram.png) cannot show. Entity and relationship names in capitals refer to the ER diagram.

## Actors

- **Student**: a USER specialized as STUDENT. Enrolls in courses, submits assignments, discusses grades and votes in polls.
- **Teacher**: a USER specialized as TEACHER. Teaches courses, publishes assignments, grades submissions, answers discussions and creates polls.

Every user is exactly one of the two (disjoint, total specialization).

## Core Use Cases

### UC1 Course & Assignment Management

- **Actor:** Teacher
- **Preconditions:** The teacher is logged in.
- **Main flow:**
  1. The teacher creates a course with a course code, course name and semester and becomes one of its teachers (TEACHES).
  2. The teacher enrolls existing students in the course. The system records the enrollment time (ENROLLS.enrolled_at).
  3. The teacher publishes an assignment for the course with a title, description, due date and maximum points. The system records the publishing teacher (PUBLISHES) and the publishing time.
- **Alternative flows:** The student is already enrolled in the course, so the system rejects the duplicate enrollment. The due date is not after the publishing time, so the system rejects the assignment.
- **Postconditions:** The course, its enrollments and the assignment are stored and visible to enrolled students.
- **ER elements:** COURSE, TEACHES, ENROLLS, ASSIGNMENT, HAS, PUBLISHES

### UC2 Assignment Submission

- **Actor:** Student
- **Preconditions:** The student is enrolled in the course, and the assignment is published and its due date has not passed.
- **Main flow:**
  1. The student opens an active assignment of one of their courses.
  2. The student enters text content and/or a file URL and submits.
  3. The system stores the submission with the next `submission_no` for that assignment and the submission time.
- **Alternative flows:** The student updates an existing submission before the deadline. The system changes the same record and sets `updated_at`. If the deadline has passed or the submission is graded, the system rejects the change.
- **Postconditions:** The assignment has exactly one submission from the student.
- **ER elements:** SUBMISSION (weak), SUBMISSION_OF, SUBMITS

### UC3 Grading & Feedback

- **Actor:** Teacher
- **Preconditions:** The teacher teaches the course of the assignment, and the submission exists.
- **Main flow:**
  1. The teacher lists the submissions of an assignment.
  2. The teacher enters a score and written feedback for a submission.
  3. The system stores the grade with the grading teacher (GIVES) and the grading time.
- **Alternative flows:** The teacher updates an existing grade, for example after a regrade request. The system keeps the same grade and sets `updated_at`. A score outside 0 to `max_points` is rejected.
- **Postconditions:** The submission has one grade and can no longer be edited by the student.
- **ER elements:** GRADE, RECEIVES, GIVES

### UC4 Grade Discussion (Regrade Requests)

- **Actors:** Student (opens), Teacher (responds and resolves)
- **Preconditions:** The student's own submission has a grade.
- **Main flow:**
  1. The student opens a discussion thread about the grade with a subject and a type (question or regrade request) and writes the first message.
  2. The student and the teachers of the course exchange messages in the thread.
  3. A teacher resolves the thread. The system sets the status to resolved and records `resolved_at`.
- **Alternative flows:** The teacher changes the grade during the discussion (UC3 update flow) before resolving it.
- **Postconditions:** The thread and its messages are stored, and the thread is resolved.
- **ER elements:** DISCUSSION_THREAD, ABOUT, OPENS, MESSAGE (weak), CONTAINS, WRITES

### UC5 Course Polls

- **Actors:** Teacher (creates), Student (votes), any user of the course (views results)
- **Preconditions:** The teacher teaches the course. A voting student is enrolled in it.
- **Main flow:**
  1. The teacher creates a poll for the course with a question, a closing time and at least two options.
  2. An enrolled student selects one option before the closing time. The system records the vote time.
  3. Users of the course view the number of votes for each option.
- **Alternative flows:** The student has already voted in the poll, or the poll is closed, so the system rejects the vote.
- **Postconditions:** The vote is stored, and the results include it.
- **ER elements:** POLL, CREATES, INCLUDES, POLL_OPTION (weak), HAS_OPTION, VOTES

### UC6 Progress & Reporting

- **Actors:** Student, Teacher
- **Preconditions:** The user is logged in.
- **Main flow (student):** The student views their grades and feedback per course and the assignments with upcoming due dates that they have not yet submitted.
- **Main flow (teacher):** The teacher selects a course they teach and views, for each assignment, the number of submitted, missing and graded submissions and the average score.
- **Postconditions:** No data is changed.
- **ER elements:** ENROLLS, ASSIGNMENT, SUBMISSION, GRADE

## Requirement Statements

| ID | Requirement | Use case |
|----|-------------|----------|
| R1 | The system shall store each user with a unique email address, a hashed password, a first and last name and a creation time, and shall classify each user as exactly one of student or teacher. | All |
| R2 | The system shall store a unique student number and an enrollment year for each student, and a title and a department for each teacher. | All |
| R3 | A teacher shall be able to create a course with a course code, course name and semester. Every course shall be taught by at least one teacher, and a teacher may teach many courses. | UC1 |
| R4 | A teacher shall be able to enroll a student in a course they teach. A student may be enrolled in many courses but only once in the same course, and the enrollment time shall be recorded. | UC1 |
| R5 | A teacher shall be able to publish an assignment for a course they teach, with a title, description, due date and maximum points. The system shall record the publishing teacher and time. | UC1 |
| R6 | An enrolled student shall be able to submit text content and/or a file URL for a published assignment before its due date, and shall have at most one submission per assignment. | UC2 |
| R7 | A student shall be able to update their own submission until the due date or until it is graded, whichever comes first. | UC2 |
| R8 | A teacher of the course shall be able to give one grade with a score and feedback to each submission and later update it. The score shall be between 0 and the assignment's maximum points. | UC3 |
| R9 | A student shall be able to open a discussion thread, marked as a question or a regrade request, about the grade of their own submission. | UC4 |
| R10 | The student who opened a thread and the teachers of the course shall be able to post messages in it, and a teacher of the course shall be able to resolve it. | UC4 |
| R11 | A teacher shall be able to create a poll with at least two options for a course they teach. Each enrolled student shall be able to vote for at most one option per poll before the poll closes. | UC5 |
| R12 | Students shall be able to view their own grades and upcoming deadlines, and teachers shall be able to view submission counts and average scores per assignment for the courses they teach. | UC6 |

## Assumptions

The [ER assumptions](assumptions.md) already cover course-level permissions for publishing and grading, one submission per student per assignment, the submission window, the grade score range, who may open, reply to and close a discussion, and one vote per student per poll. The rules below complement them. Combine both lists into one assumptions section in the proposal.

1. Email addresses and student numbers are unique. Only a password hash is stored.
2. A student can be enrolled in the same course only once.
3. An assignment's maximum points are greater than zero, and its due date is later than its publishing time.
4. A submission contains text content, a file URL or both. It cannot be empty.
5. `submission_no` is numbered from 1 within each assignment, `message_no` from 1 within each thread and `option_no` from 1 within each poll.
6. A grade can be given at any time after the submission is made, including before the due date.
7. `thread_type` takes the values `question` or `regrade_request`. `status` takes the values `open` or `resolved`. `resolved_at` is set only when the status is `resolved`.
8. A grade can have several threads over time, but at most one of them can be open at a time. No new messages can be posted in a resolved thread.
9. A poll has at least two options, and its closing time is later than its creation time.
10. A vote cannot be changed or withdrawn after it is cast.
11. `vote_count` is a derived attribute. It is computed from VOTES and not stored.
12. Deleting a poll deletes its options and votes, deleting a thread deletes its messages, and deleting an assignment deletes its submissions while none of them is graded. A course that still has assignments or polls, an assignment with graded submissions and a user with submissions, grades or messages cannot be deleted.
