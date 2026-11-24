-- PHASE 3/5: FACULTY DEMO QUERY BANK. Run each query separately in pgAdmin Query Tool.

-- Q1. List all base tables in the database.
SELECT table_name FROM information_schema.tables
WHERE table_schema='public' AND table_type='BASE TABLE' ORDER BY table_name;

-- Q2. Show all patients.
SELECT * FROM patients ORDER BY patient_id;

-- Q3. Show all doctors with their department.
SELECT d.doctor_id,d.doctor_name,d.specialization,dep.department_name,d.consultation_fee
FROM doctors d JOIN departments dep USING(department_id) ORDER BY d.doctor_id;

-- Q4. Live queue with patient names, token numbers and statuses.
SELECT * FROM v_live_queue ORDER BY doctor_id,token_number;

-- Q5. Daily doctor-wise OPD summary.
SELECT * FROM v_doctor_daily_summary ORDER BY appointment_date,doctor_id;

-- Q6. Full visit history for one patient (change patient_id as needed).
SELECT * FROM v_patient_visit_history WHERE patient_id=1 ORDER BY appointment_date DESC;

-- Q7. Department-wise appointment count.
SELECT dep.department_name,COUNT(a.appointment_id) AS appointment_count
FROM departments dep LEFT JOIN doctors d USING(department_id)
LEFT JOIN appointments a USING(doctor_id)
GROUP BY dep.department_name ORDER BY appointment_count DESC;

-- Q8. Patients who have more than one appointment (HAVING).
SELECT p.patient_id,p.full_name,COUNT(*) AS visits
FROM patients p JOIN appointments a USING(patient_id)
GROUP BY p.patient_id,p.full_name HAVING COUNT(*)>1;

-- Q9. Subquery: doctors whose fee is above the average consultation fee.
SELECT doctor_name,consultation_fee FROM doctors
WHERE consultation_fee>(SELECT AVG(consultation_fee) FROM doctors);

-- Q10. CASE expression: readable appointment status.
SELECT appointment_id,patient_id,status,
CASE status WHEN 'COMPLETED' THEN 'Visit finished' WHEN 'CANCELLED' THEN 'Cancelled'
WHEN 'IN_CONSULTATION' THEN 'With doctor' ELSE 'Pending/active' END AS status_label
FROM appointments ORDER BY appointment_id;

-- Q11. Show constraints and foreign-key relationships.
SELECT tc.table_name,tc.constraint_name,tc.constraint_type,kcu.column_name
FROM information_schema.table_constraints tc
LEFT JOIN information_schema.key_column_usage kcu
ON tc.constraint_name=kcu.constraint_name AND tc.table_schema=kcu.table_schema
WHERE tc.table_schema='public' ORDER BY tc.table_name,tc.constraint_type;

-- Q12. Show indexes created for performance.
SELECT tablename,indexname,indexdef FROM pg_indexes
WHERE schemaname='public' ORDER BY tablename,indexname;

-- Q13. Explain query plan (run before/after index demonstration if desired).
EXPLAIN ANALYZE SELECT * FROM appointments
WHERE doctor_id=1 AND appointment_date=CURRENT_DATE AND status='BOOKED';

-- Q14. Call the token-number function (does not insert a token).
SELECT fn_next_token(1,CURRENT_DATE) AS next_token_preview;

-- Q15. Transaction demonstration. Run the whole block; it rolls back its test patient.
BEGIN;
INSERT INTO patients(full_name,gender,phone,email) VALUES
('Transaction Demo Patient','Other','9899990000','rollback.demo@example.com');
SELECT * FROM patients WHERE phone='9899990000';
ROLLBACK;
SELECT * FROM patients WHERE phone='9899990000'; -- returns 0 rows after rollback
