## 2. ER diagram and assumptions

![ER diagram in Chen notation](../er_diagram.png)

The ER diagram (Chen notation) has 11 entity sets. USER is specialized into STUDENT and TEACHER (total, disjoint), so every user is exactly one of them. SUBMISSION is a weak entity identified within ASSIGNMENT by `submission_no`, MESSAGE within DISCUSSION_THREAD by `message_no`, and POLL_OPTION within POLL by `option_no`. TEACHES, ENROLLS and VOTES are many-to-many; ENROLLS carries `enrolled_at` and VOTES carries `voted_at`. RECEIVES links SUBMISSION and GRADE 1:1 (optional for the submission, total for the grade). PUBLISHES and CREATES are 1:N from TEACHER, and a note on VOTES limits a student to one option per poll. The derived attribute `vote_count` of POLL_OPTION is computed, not stored.

**Assumptions** (rules the diagram cannot express):

1. Email addresses and student numbers are unique; only a password hash is stored.
2. A student is enrolled in the same course at most once.
3. An assignment's maximum points are positive and its due date is later than its publishing time. The publishing teacher must teach the course.
4. Only an enrolled student submits, at most once per assignment; a resubmission updates the same record. A submission has text, a file URL or both.
5. Submissions are open from publishing until the due date. A graded submission cannot be edited.
6. Only a teacher of the course grades; a submission has at most one grade, with a score between 0 and the maximum points. A grade may be given before the due date.
7. A student opens a discussion only about the grade of their own submission. The student and the course teachers reply; a course teacher resolves it.
8. A grade may have several threads over time, but at most one open at a time, and a resolved thread accepts no new messages.
9. `thread_type` is `question` or `regrade_request`; `status` is `open` or `resolved`, and `resolved_at` is set only when it is resolved.
10. A poll has at least two options and closes after it is created. Only enrolled students vote, while the poll is open, once per poll, for an option of that poll. A vote cannot be changed or withdrawn.
11. `submission_no`, `message_no` and `option_no` are numbered from 1 within their owner.
12. Deleting a poll deletes its options and votes, deleting a thread deletes its messages, and deleting an assignment deletes its ungraded submissions. A course with assignments or polls, an assignment with graded submissions and a user with submissions, grades or messages cannot be deleted.
