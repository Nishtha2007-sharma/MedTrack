-- PHASE 2: FICTIONAL DEMO DATA (safe to re-run)
INSERT INTO departments(department_id,department_name,floor_no) VALUES
 (1,'General Medicine',1),(2,'Cardiology',2),(3,'Dermatology',3),(4,'Orthopedics',2)
ON CONFLICT (department_id) DO UPDATE SET department_name=EXCLUDED.department_name,floor_no=EXCLUDED.floor_no;
INSERT INTO doctors(doctor_id,department_id,doctor_name,specialization,phone,consultation_fee) VALUES
 (1,1,'Dr Aditi Sharma','General Physician','9000000001',500),
 (2,2,'Dr Rohan Mehta','Cardiologist','9000000002',900),
 (3,3,'Dr Neha Kapoor','Dermatologist','9000000003',700),
 (4,4,'Dr Arjun Rao','Orthopedic Surgeon','9000000004',800)
ON CONFLICT (doctor_id) DO UPDATE SET department_id=EXCLUDED.department_id,doctor_name=EXCLUDED.doctor_name,specialization=EXCLUDED.specialization,consultation_fee=EXCLUDED.consultation_fee;
INSERT INTO patients(patient_id,full_name,date_of_birth,gender,phone,email,blood_group) VALUES
 (1,'Aarav Verma','2002-04-12','Male','9810000001','aarav.demo@example.com','B+'),
 (2,'Isha Gupta','1998-09-23','Female','9810000002','isha.demo@example.com','O+'),
 (3,'Kabir Singh','1985-01-05','Male','9810000003','kabir.demo@example.com','A+'),
 (4,'Meera Joshi','2000-06-18','Female','9810000004','meera.demo@example.com','AB+'),
 (5,'Vivaan Khan','1992-11-30','Male','9810000005','vivaan.demo@example.com','O-'),
 (6,'Ananya Das','1979-02-14','Female','9810000006','ananya.demo@example.com','A-')
ON CONFLICT (patient_id) DO NOTHING;
INSERT INTO appointments(appointment_id,patient_id,doctor_id,appointment_date,appointment_time,reason,status) VALUES
 (1,1,1,CURRENT_DATE,TIME '09:00','Routine fever and fatigue','CHECKED_IN'),
 (2,2,1,CURRENT_DATE,TIME '09:15','Seasonal allergy','BOOKED'),
 (3,3,2,CURRENT_DATE,TIME '09:30','Chest discomfort','BOOKED'),
 (4,4,3,CURRENT_DATE,TIME '10:00','Skin irritation','BOOKED'),
 (5,5,1,CURRENT_DATE + 1,TIME '09:00','Follow-up visit','BOOKED'),
 (6,6,4,CURRENT_DATE,TIME '10:30','Knee pain','BOOKED')
ON CONFLICT (appointment_id) DO NOTHING;
INSERT INTO medicines(medicine_id,medicine_name,strength,unit_price) VALUES
 (1,'Paracetamol','500 mg',2.50),(2,'Cetirizine','10 mg',4.00),(3,'Vitamin D3','60000 IU',18.00),
 (4,'Antacid','500 mg',3.00),(5,'Topical Moisturizer','50 g',95.00)
ON CONFLICT (medicine_id) DO UPDATE SET medicine_name=EXCLUDED.medicine_name,strength=EXCLUDED.strength,unit_price=EXCLUDED.unit_price;
-- Align identity sequences after explicit demo IDs.
SELECT setval(pg_get_serial_sequence('departments','department_id'), GREATEST((SELECT COALESCE(MAX(department_id),1) FROM departments),1));
SELECT setval(pg_get_serial_sequence('doctors','doctor_id'), GREATEST((SELECT COALESCE(MAX(doctor_id),1) FROM doctors),1));
SELECT setval(pg_get_serial_sequence('patients','patient_id'), GREATEST((SELECT COALESCE(MAX(patient_id),1) FROM patients),1));
SELECT setval(pg_get_serial_sequence('appointments','appointment_id'), GREATEST((SELECT COALESCE(MAX(appointment_id),1) FROM appointments),1));
SELECT setval(pg_get_serial_sequence('medicines','medicine_id'), GREATEST((SELECT COALESCE(MAX(medicine_id),1) FROM medicines),1));
