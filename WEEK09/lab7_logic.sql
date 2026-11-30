-- ============================================
-- VUA-SEN307 Lab 7: Views, Stored Procedures and Triggers
-- Name: ISINTUME THANKGOD KOSISOCHUKWU   Matric: VUG/SEN/25/14777
-- ============================================

USE sen307_vug_sen_25_14777;

CREATE OR REPLACE VIEW student_course_summary AS
SELECT s.student_id, s.matric_no, s.full_name,
COUNT(e.course_id) AS total_courses
FROM Student s
LEFT JOIN Enrolment e ON s.student_id = e.student_id
GROUP BY s.student_id, s.matric_no, s.full_name;

SELECT * FROM student_course_summary ORDER BY total_courses DESC;

DROP PROCEDURE IF EXISTS enroll_student;

DELIMITER //

CREATE PROCEDURE enroll_student(IN p_student_id INT, IN p_course_id INT)
BEGIN

    IF NOT EXISTS (
        SELECT 1 FROM Enrolment
        WHERE student_id = p_student_id
        AND course_id = p_course_id
    ) THEN

        INSERT INTO Enrolment (student_id, course_id)
        VALUES (p_student_id, p_course_id);

        SELECT 'Enrolment successful' AS message;

    ELSE

        SELECT 'Student is already registered for this course' AS message;

    END IF;

END //

DELIMITER ;


-- =====================================
-- PART 3: TRIGGER
-- =====================================

DROP TRIGGER IF EXISTS trg_enrolment_capacity;

DELIMITER //

CREATE TRIGGER trg_enrolment_capacity
BEFORE INSERT ON Enrolment
FOR EACH ROW
BEGIN

    DECLARE current_count INT;

    SELECT COUNT(*) INTO current_count
    FROM Enrolment
    WHERE course_id = NEW.course_id
      AND academic_session = NEW.academic_session;

    IF current_count >= 40 THEN

        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Enrolment rejected: course has reached its maximum capacity of 40 students';

    END IF;

END //

DELIMITER ;

-- Step 1: Create 40 temporary test students

SET SESSION cte_max_recursion_depth = 1000;

INSERT INTO Student (matric_no, full_name)
WITH RECURSIVE seq(n) AS (
    SELECT 1
    UNION ALL
    SELECT n + 1 FROM seq WHERE n < 40
)
SELECT
    CONCAT('CAP', LPAD(n, 4, '0')),
    CONCAT('Capacity Test ', n)
FROM seq;

-- Step 2: Fill course 3 up to exactly 40 students

SET @needed = 40 - (
    SELECT COUNT(*)
    FROM Enrolment
    WHERE course_id = 3
);

PREPARE fill FROM
'INSERT INTO Enrolment (student_id, course_id)
 SELECT student_id, 3 FROM Student
 WHERE matric_no LIKE ''CAP%''
 ORDER BY student_id LIMIT ?';

EXECUTE fill USING @needed;

DEALLOCATE PREPARE fill;

SELECT COUNT(*) AS students_in_course_3
FROM Enrolment
WHERE course_id = 3;

-- Step 3: Attempt the 41st enrolment

CALL enroll_student(
    (SELECT student_id FROM Student
     WHERE matric_no = 'CAP0040'),
    3
);

SET @needed = 40 - (
    SELECT COUNT(*)
    FROM Enrolment
    WHERE course_id = 3
);

SET @needed = 40 - (
    SELECT COUNT(*)
    FROM Enrolment
    WHERE course_id = 3
    AND academic_session = '2025/2026'
);

SET SQL_SAFE_UPDATES = 0;

DELETE FROM Enrolment
WHERE student_id IN (
    SELECT student_id
    FROM Student
    WHERE matric_no LIKE 'CAP%'
);

DELETE FROM Student
WHERE matric_no LIKE 'CAP%';

SET SQL_SAFE_UPDATES = 1;



SELECT COUNT(*) AS remaining_CAP_students
FROM Student
WHERE matric_no LIKE 'CAP%';

SELECT s.student_id, s.full_name, e.course_id
FROM Student s
LEFT JOIN Enrolment e ON s.student_id = e.student_id
ORDER BY s.student_id
LIMIT 10;
CALL enroll_student(1, 1);

SELECT COUNT(*) AS total
FROM Enrolment
WHERE course_id = 3
AND academic_session = '2025/2026';

SELECT s.student_id, s.matric_no, e.course_id
FROM Student s
JOIN Enrolment e ON s.student_id = e.student_id
WHERE e.course_id = 3
AND e.academic_session = '2025/2026'
AND s.matric_no LIKE 'CAP%';

SELECT student_id, matric_no, full_name
FROM Student
WHERE student_id IN (91, 126);

DELETE FROM Enrolment
WHERE student_id = 91
AND course_id = 3
AND academic_session = '2025/2026';

CALL enroll_student(1, 3);