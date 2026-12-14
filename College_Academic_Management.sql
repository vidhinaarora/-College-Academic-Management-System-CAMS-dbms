-- CAMS SQL extracted from project phases
-- Phase 1 contains requirements only; no SQL code.
-- Phase 2 is ER/schema design; implementation SQL appears in Phase 3 and Phase 4.

-- PHASE 3: PostgreSQL schema, sample data, and verification queries
CREATE TABLE Department (
CREATE TABLE Instructor (
ALTER TABLE Department ADD CONSTRAINT department_head_same_department_fk
CREATE TABLE Programme (
CREATE TABLE Student (
CREATE TABLE StudentPhone (
CREATE TABLE Course (
CREATE TABLE Semester (
CREATE TABLE Classroom (
CREATE TABLE CourseOffering (
CREATE TABLE Enrollment (
CREATE TABLE Assessment (
CREATE TABLE AssessmentResult (
BEGIN;
INSERT INTO Department VALUES (1,'Computing',NULL,'Block A',101);
INSERT INTO Instructor VALUES (101,'Asha',NULL,'Rao','asha.rao@example.edu','555-0101','2020-06-01','Professor',1);
INSERT INTO Programme VALUES (10,'BSc Computer Science','Bachelor',4,1);
INSERT INTO Student VALUES (1001,'Mira',NULL,'Shah',DATE '2005-04-12','mira.shah@example.edu',DATE '2024-08-01',10,'Active');
INSERT INTO StudentPhone VALUES (1001,'555-0199');
INSERT INTO Course VALUES (20,'CS101','Database Systems',4,NULL,1,NULL);
INSERT INTO Semester VALUES (30,'Fall','2026-27',DATE '2026-08-01',DATE '2026-12-15','Open');
INSERT INTO Classroom VALUES (40,'Block A','101',60,'Lecture');
INSERT INTO CourseOffering VALUES (50,'A','MWF','10:00','10:50',40,'Open',20,30,101,40);
INSERT INTO Enrollment VALUES (60,DATE '2026-08-02','Enrolled',1001,50);
INSERT INTO Assessment VALUES (70,'Midterm','Exam',50,40,DATE '2026-10-10',50);
INSERT INTO AssessmentResult VALUES (80,42,DATE '2026-10-10','Graded',60,70,50);
COMMIT;
-- Schema and row counts
SELECT table_name FROM information_schema.tables WHERE table_schema = 'public' ORDER BY table_name;
SELECT 'Student' AS relation, COUNT(*) FROM Student UNION ALL
SELECT 'CourseOffering', COUNT(*) FROM CourseOffering UNION ALL
SELECT 'Enrollment', COUNT(*) FROM Enrollment UNION ALL
SELECT 'AssessmentResult', COUNT(*) FROM AssessmentResult;
-- Multi-table join: student, programme, offering, assessment and result
SELECT s.StudentID, s.FirstName, s.LastName, p.ProgrammeName, c.CourseCode,
sem.TermName, sem.AcademicYear, a.AssessmentName, r.MarksObtained,
100.0 * r.MarksObtained / a.MaxMarks AS Percentage
FROM AssessmentResult r
JOIN Enrollment e ON (e.EnrollmentID,e.OfferingID)=(r.EnrollmentID,r.OfferingID)
JOIN Student s ON s.StudentID=e.StudentID
JOIN Programme p ON p.ProgrammeID=s.ProgrammeID
JOIN CourseOffering o ON o.OfferingID=r.OfferingID
JOIN Course c ON c.CourseID=o.CourseID
JOIN Semester sem ON sem.SemesterID=o.SemesterID
JOIN Assessment a ON (a.AssessmentID,a.OfferingID)=(r.AssessmentID,r.OfferingID);
-- Referential-integrity checks (each should return zero rows)
SELECT r.ResultID FROM AssessmentResult r LEFT JOIN Enrollment e
ON (e.EnrollmentID,e.OfferingID)=(r.EnrollmentID,r.OfferingID) WHERE e.EnrollmentID IS NULL;
SELECT r.ResultID FROM AssessmentResult r LEFT JOIN Assessment a
ON (a.AssessmentID,a.OfferingID)=(r.AssessmentID,r.OfferingID) WHERE a.AssessmentID IS NULL;
-- Check marks against max marks; should return zero rows
SELECT r.ResultID FROM AssessmentResult r JOIN Assessment a
ON (a.AssessmentID,a.OfferingID)=(r.AssessmentID,r.OfferingID)
WHERE r.MarksObtained > a.MaxMarks;
-- Percentage view, derived rather than stored
CREATE VIEW AssessmentResultView AS
SELECT r.*, CASE WHEN r.MarksObtained IS NOT NULL
THEN 100.0*r.MarksObtained/a.MaxMarks END AS Percentage
FROM AssessmentResult r JOIN Assessment a
ON (a.AssessmentID,a.OfferingID)=(r.AssessmentID,r.OfferingID);
SELECT * FROM AssessmentResultView;

-- PHASE 4: MySQL snippets present in the supplied document
-- Apply only if these columns are not already AUTO_INCREMENT.
ALTER TABLE Enrollment MODIFY EnrollmentID BIGINT NOT NULL AUTO_INCREMENT;
ALTER TABLE AssessmentResult MODIFY ResultID BIGINT NOT NULL AUTO_INCREMENT;
-- MySQL Workbench or mysql client: change the statement delimiter
DELIMITER $$
Create the routines and triggers below in this order after the tables and constraints exist. Restore the delimiter to a semicolon when finished.
A Cursor programs
Cursor 1: Open enrollment roster
Aim. Build a roster of currently enrolled students in offerings whose course offering and semester are both Open.
Need and justification. Staff can repeatedly request an accurate roster without exporting and re-filtering enrollment data by hand.
MySQL code:
CREATE PROCEDURE sp_open_enrollment_roster()
BEGIN
DECLARE v_done BOOLEAN DEFAULT FALSE;
DECLARE v_student_id BIGINT;
DECLARE v_first VARCHAR(60);
DECLARE v_last VARCHAR(60);
DECLARE v_course VARCHAR(30);
DECLARE v_term VARCHAR(30);
DECLARE v_year VARCHAR(9);
DECLARE v_offering BIGINT;
DECLARE cur_roster CURSOR FOR
SELECT s.StudentID, s.FirstName, s.LastName, c.CourseCode,
sem.TermName, sem.AcademicYear, o.OfferingID
FROM Enrollment e
JOIN Student s ON s.StudentID = e.StudentID
JOIN CourseOffering o ON o.OfferingID = e.OfferingID
JOIN Course c ON c.CourseID = o.CourseID
JOIN Semester sem ON sem.SemesterID = o.SemesterID
WHERE e.EnrollmentStatus = 'Enrolled'
AND o.OfferingStatus = 'Open' AND sem.SemesterStatus = 'Open'
ORDER BY o.OfferingID, s.LastName, s.FirstName, s.StudentID;
DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = TRUE;
DECLARE EXIT HANDLER FOR SQLEXCEPTION
BEGIN
DROP TEMPORARY TABLE IF EXISTS tmp_open_roster;
RESIGNAL;
END;
DROP TEMPORARY TABLE IF EXISTS tmp_open_roster;
CREATE TEMPORARY TABLE tmp_open_roster (
StudentID BIGINT, FirstName VARCHAR(60), LastName VARCHAR(60),
CourseCode VARCHAR(30), TermName VARCHAR(30), AcademicYear VARCHAR(9), OfferingID BIGINT
);
OPEN cur_roster;
roster_loop: LOOP
FETCH cur_roster INTO v_student_id,v_first,v_last,v_course,v_term,v_year,v_offering;
IF v_done THEN LEAVE roster_loop; END IF;
INSERT INTO tmp_open_roster VALUES
(v_student_id,v_first,v_last,v_course,v_term,v_year,v_offering);
END LOOP;
CLOSE cur_roster;
SELECT * FROM tmp_open_roster ORDER BY OfferingID, LastName, FirstName, StudentID;
DROP TEMPORARY TABLE tmp_open_roster;
END$$
CALL sp_open_enrollment_roster();
CALL sp_current_weighted_averages();
SET @new_enrollment_id=NULL;
CALL sp_enroll_student(1001,50,@new_enrollment_id);
SELECT @new_enrollment_id AS EnrollmentID;
SET @new_result_id=NULL;
CALL sp_record_assessment_grade(60,70,42.00,@new_result_id);
SELECT @new_result_id AS ResultID;
SELECT fn_result_percentage(80) AS Percentage;
SELECT fn_current_weighted_average(1001,50) AS CurrentWeightedAverage;
-- Valid insert should succeed (use a new enrollment-assessment pair).
-- Invalid insert should return SQLSTATE 45000:
INSERT INTO AssessmentResult
(MarksObtained,SubmissionDate,ResultStatus,EnrollmentID,AssessmentID,OfferingID)
VALUES (999,CURRENT_DATE,'Graded',60,70,50);
UPDATE Assessment SET MaxMarks=40 WHERE AssessmentID=70 AND OfferingID=50;
UPDATE Assessment SET MaxMarks=55 WHERE AssessmentID=70 AND OfferingID=50;
DELIMITER ;
SELECT ResultID, fn_result_percentage(ResultID) AS Percentage
FROM AssessmentResult;
SELECT StudentID, OfferingID,
fn_current_weighted_average(StudentID,OfferingID) AS CurrentAverage
FROM Enrollment;
CALL sp_open_enrollment_roster();
CALL sp_current_weighted_averages();

-- NOTE: The supplied Phase 4 file refers to procedure and function code blocks, but their SQL definitions are not present as extractable text in the provided DOCX. The available CALL examples are included above; the missing definitions must be obtained from the original source or supplied separately.