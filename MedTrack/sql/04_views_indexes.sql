-- PHASE 3: REPORTING VIEWS + INDEXES
CREATE OR REPLACE VIEW v_live_queue AS
SELECT q.token_id,q.token_date,q.doctor_id,d.doctor_name,dep.department_name,
       q.token_number,p.patient_id,p.full_name AS patient_name,p.phone,
       a.appointment_time,a.reason,q.queue_status
FROM queue_tokens q
JOIN appointments a ON a.appointment_id=q.appointment_id
JOIN patients p ON p.patient_id=a.patient_id
JOIN doctors d ON d.doctor_id=q.doctor_id
JOIN departments dep ON dep.department_id=d.department_id
WHERE q.queue_status IN ('WAITING','CALLED','IN_PROGRESS');

CREATE OR REPLACE VIEW v_doctor_daily_summary AS
SELECT a.appointment_date,d.doctor_id,d.doctor_name,dep.department_name,
       COUNT(*) AS total_appointments,
       COUNT(*) FILTER (WHERE a.status='COMPLETED') AS completed,
       COUNT(*) FILTER (WHERE a.status IN ('BOOKED','CHECKED_IN')) AS waiting_or_booked,
       COUNT(*) FILTER (WHERE a.status='CANCELLED') AS cancelled
FROM appointments a JOIN doctors d USING(doctor_id)
JOIN departments dep USING(department_id)
GROUP BY a.appointment_date,d.doctor_id,d.doctor_name,dep.department_name;

CREATE OR REPLACE VIEW v_patient_visit_history AS
SELECT p.patient_id,p.full_name,a.appointment_id,a.appointment_date,a.appointment_time,
       d.doctor_name,dep.department_name,a.status,c.diagnosis,c.follow_up_date
FROM patients p JOIN appointments a USING(patient_id)
JOIN doctors d USING(doctor_id) JOIN departments dep USING(department_id)
LEFT JOIN consultations c USING(appointment_id);

CREATE OR REPLACE VIEW v_revenue_summary AS
SELECT b.bill_id,b.appointment_id,p.full_name AS patient_name,d.doctor_name,
       b.amount,b.bill_status,COALESCE(SUM(pay.amount),0) AS amount_received,
       b.amount-COALESCE(SUM(pay.amount),0) AS balance
FROM bills b JOIN appointments a USING(appointment_id)
JOIN patients p USING(patient_id) JOIN doctors d USING(doctor_id)
LEFT JOIN payments pay USING(bill_id)
GROUP BY b.bill_id,b.appointment_id,p.full_name,d.doctor_name,b.amount,b.bill_status;

CREATE INDEX IF NOT EXISTS idx_appointments_doctor_date ON appointments(doctor_id,appointment_date,status);
CREATE INDEX IF NOT EXISTS idx_appointments_patient_date ON appointments(patient_id,appointment_date DESC);
CREATE INDEX IF NOT EXISTS idx_queue_doctor_date_status ON queue_tokens(doctor_id,token_date,queue_status,token_number);
CREATE INDEX IF NOT EXISTS idx_payments_bill ON payments(bill_id);
CREATE INDEX IF NOT EXISTS idx_consultations_followup ON consultations(follow_up_date) WHERE follow_up_date IS NOT NULL;
