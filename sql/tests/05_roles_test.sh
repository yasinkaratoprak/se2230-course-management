#!/usr/bin/env bash
# =====================================================================
# SE 2230 Database Systems · Project 9.3 · Course-Management System
# tests/05_roles_test.sh : log in as each role user and check privileges
#
# Run after 01 → 05 from the repository root:
#   MYSQL_ROOT_PASSWORD='<root password>' bash sql/tests/05_roles_test.sh
# If student_user and teacher_user have their own passwords, pass them too:
#   STUDENT_DB_PASSWORD='...' TEACHER_DB_PASSWORD='...' \
#     MYSQL_ROOT_PASSWORD='<root password>' bash sql/tests/05_roles_test.sh
# The mysql client command can be changed with MYSQL, for example for a
# Docker container:
#   MYSQL='docker exec -i se2230-mysql8 mysql' MYSQL_ROOT_PASSWORD=rootpw \
#     bash sql/tests/05_roles_test.sh
#
# Every check logs in as student_user or teacher_user (05_roles.sql),
# runs one statement and compares the result with the expected outcome:
#   OK      the statement must succeed
#   1142    table privilege missing  (ERROR 1142: ... command denied)
#   1370    routine privilege missing (ERROR 1370: execute command denied)
#   has:X   the statement must succeed and its output must contain X
#   empty   the statement must succeed and return no row
# Writes use fixtures created by root (assignment 9101 and poll 9101 in
# course 4, open from yesterday until next week), so the result does not
# depend on the date. Root deletes the fixtures and everything the tests
# wrote, then checks that the row counts are the same as before.
# The users connect as 'user'@'localhost', so run the client on the
# database host (or inside its container).
# =====================================================================

set -u

MYSQL=${MYSQL:-mysql}
ROOT_PW=${MYSQL_ROOT_PASSWORD:?Set MYSQL_ROOT_PASSWORD to the MySQL root password}
DB=se2230_course_management
# Same passwords as in .env. The defaults are the placeholders from
# 05_roles.sql; set both variables if you changed them with ALTER USER.
STUDENT_PW=${STUDENT_DB_PASSWORD:-change_me_student}
TEACHER_PW=${TEACHER_DB_PASSWORD:-change_me_teacher}

run_as() {   # user password sql
    $MYSQL --default-character-set=utf8mb4 -u"$1" -p"$2" -N -B "$DB" -e "$3" 2>&1 | grep -v 'Using a password'
}
root() {
    run_as root "$ROOT_PW" "$1"
}

COUNTS="SELECT CONCAT_WS(' ', (SELECT COUNT(*) FROM assignment), (SELECT COUNT(*) FROM submission),
               (SELECT COUNT(*) FROM grade), (SELECT COUNT(*) FROM grade_audit),
               (SELECT COUNT(*) FROM poll), (SELECT COUNT(*) FROM poll_option),
               (SELECT COUNT(*) FROM vote), (SELECT COUNT(*) FROM discussion_thread),
               (SELECT COUNT(*) FROM message), (SELECT COUNT(*) FROM course),
               (SELECT COUNT(*) FROM teaches), (SELECT COUNT(*) FROM enrollment))"
CLEANUP="DELETE t FROM discussion_thread t JOIN grade g ON g.grade_id = t.grade_id
           WHERE g.assignment_id = 9101;
         DELETE au FROM grade_audit au JOIN grade g ON g.grade_id = au.grade_id
           WHERE g.assignment_id = 9101;
         DELETE FROM grade WHERE assignment_id = 9101;
         DELETE FROM assignment WHERE assignment_id = 9101;
         DELETE FROM poll WHERE poll_id = 9101;
         DELETE a FROM assignment a JOIN course c ON c.course_id = a.course_id
           WHERE c.course_code = 'ZZ 9101';
         DELETE FROM course WHERE course_code = 'ZZ 9101';"

# ---------------------------------------------------------------------
# Fixtures (root): course 4 is MATH 2050, taught by teacher 4; student 24
# is enrolled in it and has not voted in any of its polls.
# ---------------------------------------------------------------------
root "$CLEANUP" >/dev/null
BEFORE=$(root "$COUNTS")
SETUP_OUT=$(root "
INSERT INTO assignment (assignment_id, course_id, published_by, title, description,
                        due_date, max_points, published_at)
VALUES (9101, 4, 4, 'Role Test Assignment', 'Created by 05_roles_test.sh.',
        NOW() + INTERVAL 7 DAY, 10.00, NOW() - INTERVAL 1 DAY);
INSERT INTO poll (poll_id, course_id, created_by, question, created_at, closes_at)
VALUES (9101, 4, 4, 'Role test poll', NOW() - INTERVAL 1 HOUR, NOW() + INTERVAL 7 DAY);
INSERT INTO poll_option (poll_id, option_no, option_text)
VALUES (9101, 1, 'Yes'), (9101, 2, 'No');")
if [ -n "$SETUP_OUT" ]; then
    echo "Fixture setup failed (is 05_roles.sql loaded and the root password right?):"
    echo "$SETUP_OUT"
    exit 2
fi

n=0; passed=0; failed=0
printf '%-3s  %-4s  %-12s  %-58s  %s\n' '#' 'RES' 'USER' 'CHECK' 'RESULT'
printf '%s\n' "------------------------------------------------------------------------------------------------------------------------------------------"

check() {   # user password expect description sql
    local user=$1 pw=$2 expect=$3 desc=$4 sql=$5 out ok=0 shown
    out=$(run_as "$user" "$pw" "$sql")
    case $expect in
        OK)    [[ $out != *ERROR* ]] && ok=1 ;;
        has:*) [[ $out != *ERROR* && $out == *"${expect#has:}"* ]] && ok=1 ;;
        empty) [[ -z $out ]] && ok=1 ;;
        *)     [[ $out == *"ERROR $expect"* ]] && ok=1 ;;
    esac
    n=$((n + 1))
    if [ $ok -eq 1 ]; then passed=$((passed + 1)); res=PASS; else failed=$((failed + 1)); res=FAIL; fi
    shown=$(printf '%s' "$out" | head -1 | sed -E 's/ at line [0-9]+//; s/\t/ | /g' | cut -c1-110)
    [ -z "$shown" ] && shown='OK'
    printf '%-3s  %-4s  %-12s  %-58s  %s\n' "$n" "$res" "$user" "$desc" "$shown"
}

S=student_user; T=teacher_user

# ---------------------------------------------------------------------
# student_role
# ---------------------------------------------------------------------
check $S "$STUDENT_PW" has:student_role 'Logged in with the default role student_role' \
    "SELECT CURRENT_USER(), CURRENT_ROLE()"
check $S "$STUDENT_PW" OK   'Reads users through v_public_user' \
    "SELECT COUNT(*) FROM v_public_user"
check $S "$STUDENT_PW" 1142 'Cannot read email or password_hash in app_user' \
    "SELECT email, password_hash FROM app_user LIMIT 1"
check $S "$STUDENT_PW" OK   'Reads v_upcoming_deadlines' \
    "SELECT COUNT(*) FROM v_upcoming_deadlines"
check $S "$STUDENT_PW" OK   'Reads v_poll_results' \
    "SELECT COUNT(*) FROM v_poll_results"
check $S "$STUDENT_PW" 1142 'Cannot read the teacher view v_class_grades' \
    "SELECT COUNT(*) FROM v_class_grades"
check $S "$STUDENT_PW" OK   'Submits through sp_submit_assignment' \
    "CALL sp_submit_assignment(24, 9101, 'Role test submission')"
check $S "$STUDENT_PW" 1142 'Cannot insert into submission directly' \
    "INSERT INTO submission (assignment_id, submission_no, student_id, content) VALUES (9101, 2, 25, 'x')"
check $S "$STUDENT_PW" 1142 'Cannot update submission directly' \
    "UPDATE submission SET content = 'x' WHERE assignment_id = 9101"
check $S "$STUDENT_PW" 1142 "Cannot read other students' grades (no SELECT on grade)" \
    "SELECT COUNT(*) FROM grade"
check $S "$STUDENT_PW" 1142 'Cannot read submissions directly' \
    "SELECT COUNT(*) FROM submission"
check $S "$STUDENT_PW" "has:Role test submission" 'Reads own work through sp_student_work' \
    "CALL sp_student_work(24, 4)"
check $S "$STUDENT_PW" 1142 'Cannot read discussion threads directly' \
    "SELECT COUNT(*) FROM discussion_thread"
check $S "$STUDENT_PW" 1142 'Cannot write messages directly' \
    "INSERT INTO message (thread_id, message_no, author_id, body) VALUES (5, 3, 25, 'x')"
check $S "$STUDENT_PW" "has:Question about ER Diagram" 'Lists own threads through sp_student_threads' \
    "CALL sp_student_threads(21)"
check $S "$STUDENT_PW" "has:Question about ER Diagram" 'Reads own thread through sp_thread_view' \
    "CALL sp_thread_view(1, 21)"
check $S "$STUDENT_PW" empty "sp_thread_view shows nothing of another student's thread" \
    "CALL sp_thread_view(5, 21)"
check $S "$STUDENT_PW" 1370 'Cannot create a course (sp_create_course)' \
    "CALL sp_create_course(24, 'ZZ 9101', 'x', '2026-2027 Spring')"
check $S "$STUDENT_PW" 1142 'Cannot enroll in a course directly' \
    "INSERT INTO enrollment (student_id, course_id) VALUES (24, 16)"
check $S "$STUDENT_PW" OK   'Casts a vote in an open poll' \
    "INSERT INTO vote (student_id, poll_id, option_no) VALUES (24, 9101, 1)"
check $S "$STUDENT_PW" 1142 'BR14: cannot change a vote' \
    "UPDATE vote SET option_no = 2 WHERE student_id = 24 AND poll_id = 9101"
check $S "$STUDENT_PW" 1142 'BR14: cannot withdraw a vote' \
    "DELETE FROM vote WHERE student_id = 24 AND poll_id = 9101"
check $S "$STUDENT_PW" 1142 'Cannot give a grade' \
    "INSERT INTO grade (assignment_id, submission_no, teacher_id, score) VALUES (9101, 1, 4, 10)"
check $S "$STUDENT_PW" 1142 'Cannot read grade_audit' \
    "SELECT COUNT(*) FROM grade_audit"
check $S "$STUDENT_PW" 1142 'Cannot create a poll' \
    "INSERT INTO poll (course_id, created_by, question, closes_at) VALUES (4, 4, 'x', NOW() + INTERVAL 1 DAY)"
check $S "$STUDENT_PW" 1370 'Cannot execute fn_course_average' \
    "SELECT fn_course_average(4)"
check $S "$STUDENT_PW" has:Ahmet 'Login (sp_login): right password returns the user' \
    "CALL sp_login('ahmet.yilmaz@stu.example.edu', SHA2('sample-user-21', 256))"
check $S "$STUDENT_PW" empty 'Login (sp_login): wrong password returns no row' \
    "CALL sp_login('ahmet.yilmaz@stu.example.edu', SHA2('wrong-password', 256))"
check $S "$STUDENT_PW" empty "Login (sp_login): ' OR '1'='1 as e-mail and password fails" \
    "CALL sp_login(''' OR ''1''=''1', SHA2(''' OR ''1''=''1', 256))"

# ---------------------------------------------------------------------
# teacher_role
# ---------------------------------------------------------------------
check $T "$TEACHER_PW" has:teacher_role 'Logged in with the default role teacher_role' \
    "SELECT CURRENT_USER(), CURRENT_ROLE()"
check $T "$TEACHER_PW" OK   'Reads v_class_grades' \
    "SELECT COUNT(*) FROM v_class_grades"
check $T "$TEACHER_PW" OK   'Executes fn_course_average' \
    "SELECT fn_course_average(4)"
check $T "$TEACHER_PW" OK   'Grades the test submission' \
    "INSERT INTO grade (assignment_id, submission_no, teacher_id, score, feedback) VALUES (9101, 1, 4, 8, 'Good work.')"
check $T "$TEACHER_PW" OK   'Updates the grade' \
    "UPDATE grade SET score = 9 WHERE assignment_id = 9101 AND submission_no = 1"
check $T "$TEACHER_PW" has:teacher_user@localhost 'Reads grade_audit; the change is logged as teacher_user' \
    "SELECT au.changed_by, au.old_score, au.new_score FROM grade_audit au JOIN grade g ON g.grade_id = au.grade_id WHERE g.assignment_id = 9101"
check $T "$TEACHER_PW" OK   'Adds a poll option' \
    "INSERT INTO poll_option (poll_id, option_no, option_text) VALUES (9101, 3, 'Maybe')"
check $T "$TEACHER_PW" 1142 'Cannot read email or password_hash in app_user' \
    "SELECT email, password_hash FROM app_user LIMIT 1"
check $T "$TEACHER_PW" has:Demir 'Login (sp_login): right password returns the user' \
    "CALL sp_login('ayse.demir@uni.example.edu', SHA2('sample-user-01', 256))"
check $T "$TEACHER_PW" 1142 'Cannot delete a grade' \
    "DELETE FROM grade WHERE assignment_id = 9101"
check $T "$TEACHER_PW" 1142 'Cannot delete from grade_audit' \
    "DELETE FROM grade_audit"
check $T "$TEACHER_PW" 1142 'Cannot vote' \
    "INSERT INTO vote (student_id, poll_id, option_no) VALUES (25, 9101, 1)"
check $T "$TEACHER_PW" 1142 'BR14: cannot change a vote' \
    "UPDATE vote SET option_no = 2 WHERE student_id = 24 AND poll_id = 9101"
check $T "$TEACHER_PW" 1370 'Cannot submit for a student (sp_submit_assignment)' \
    "CALL sp_submit_assignment(25, 9101, 'x')"
check $T "$TEACHER_PW" 1370 'Cannot run the student routine sp_student_work' \
    "CALL sp_student_work(24, 4)"
check $T "$TEACHER_PW" "has:Question about ER Diagram" 'Reads a thread of a course they teach (sp_thread_view)' \
    "CALL sp_thread_view(5, 1)"
check $T "$TEACHER_PW" 1142 'Cannot write messages directly (only sp_post_message)' \
    "INSERT INTO message (thread_id, message_no, author_id, body) VALUES (5, 3, 1, 'x')"
check $T "$TEACHER_PW" 1370 'Cannot open a thread for a student (sp_open_thread)' \
    "CALL sp_open_thread(24, 1, 'x', 'question', 'x')"
check $T "$TEACHER_PW" 1142 'Cannot insert a course directly (only sp_create_course)' \
    "INSERT INTO course (course_code, course_name, semester) VALUES ('ZZ 9102', 'x', '2026-2027 Spring')"
check $T "$TEACHER_PW" 1142 "Cannot add themselves to another teacher's course" \
    "INSERT INTO teaches (teacher_id, course_id) VALUES (4, 1)"
check $T "$TEACHER_PW" OK   'Creates a course with sp_create_course (BR12)' \
    "CALL sp_create_course(4, 'ZZ 9101', 'Role Test Course', '2026-2027 Spring')"
check $T "$TEACHER_PW" OK   'Enrolls a student in it' \
    "INSERT INTO enrollment (student_id, course_id) SELECT 24, course_id FROM course WHERE course_code = 'ZZ 9101'"
check $T "$TEACHER_PW" OK   'Publishes an assignment in it' \
    "INSERT INTO assignment (course_id, published_by, title, due_date, max_points) SELECT course_id, 4, 'Role test homework', NOW() + INTERVAL 7 DAY, 10 FROM course WHERE course_code = 'ZZ 9101'"
check $T "$TEACHER_PW" 1452 'Cannot publish in a course they do not teach (fk_assignment_teaches)' \
    "INSERT INTO assignment (course_id, published_by, title, due_date, max_points) VALUES (1, 4, 'x', NOW() + INTERVAL 7 DAY, 10)"
check $T "$TEACHER_PW" 1142 'Cannot create tables (no DDL)' \
    "CREATE TABLE role_test (id INT)"
check $T "$TEACHER_PW" 1142 'Cannot drop tables (no DDL)' \
    "DROP TABLE vote"

# ---------------------------------------------------------------------
# Grade discussion on the role-test grade: student 24 asks, teacher 4
# answers and resolves the thread.
# ---------------------------------------------------------------------
G=$(root "SELECT grade_id FROM grade WHERE assignment_id = 9101")
check $S "$STUDENT_PW" OK   'Opens a thread on own grade (sp_open_thread)' \
    "CALL sp_open_thread(24, ${G:-0}, 'Role test question', 'question', 'Why 9 and not 10?')"
TH=$(root "SELECT thread_id FROM discussion_thread WHERE grade_id = ${G:-0}")
check $T "$TEACHER_PW" OK   'Answers through sp_post_message' \
    "CALL sp_post_message(${TH:-0}, 4, 'Part 2 was late.')"
check $T "$TEACHER_PW" has:1,2 'Reads the messages; they are numbered 1 and 2' \
    "SELECT GROUP_CONCAT(message_no ORDER BY message_no) FROM message WHERE thread_id = ${TH:-0}"
check $T "$TEACHER_PW" OK   'Resolves the thread' \
    "UPDATE discussion_thread SET status = 'resolved', resolved_at = NOW() WHERE thread_id = ${TH:-0}"
check $S "$STUDENT_PW" 1644 'BR13: cannot write in the resolved thread' \
    "CALL sp_post_message(${TH:-0}, 24, 'One more thing')"

# ---------------------------------------------------------------------
# Clean-up (root)
# ---------------------------------------------------------------------
root "$CLEANUP" >/dev/null
AFTER=$(root "$COUNTS")
n=$((n + 1))
if [ "$BEFORE" = "$AFTER" ]; then passed=$((passed + 1)); res=PASS; else failed=$((failed + 1)); res=FAIL; fi
printf '%-3s  %-4s  %-12s  %-58s  %s\n' "$n" "$res" root 'Clean-up: row counts are the same as before the tests' "$BEFORE -> $AFTER"

echo
echo "$n checks: $passed passed, $failed failed"
[ $failed -eq 0 ]
