-- PHASE 4: AUTOMATED DBMS TESTS. All test writes are rolled back at the end.
BEGIN;
DO $$
DECLARE v_count INTEGER; v_appt BIGINT; v_token INTEGER; v_duplicate INTEGER; v_failed BOOLEAN := FALSE;
BEGIN
  -- TC01: seeded departments exist.
  SELECT COUNT(*) INTO v_count FROM departments;
  IF v_count < 4 THEN RAISE EXCEPTION 'TC01 FAILED: expected at least 4 departments'; END IF;
  RAISE NOTICE 'TC01 PASS: department seed data';

  -- TC02: patient phone is unique (expect unique_violation).
  BEGIN
    INSERT INTO patients(full_name,phone) VALUES ('Duplicate Phone Test','9810000001');
  EXCEPTION WHEN unique_violation THEN v_failed := TRUE;
  END;
  IF NOT v_failed THEN RAISE EXCEPTION 'TC02 FAILED: duplicate phone was accepted'; END IF;
  RAISE NOTICE 'TC02 PASS: UNIQUE patient phone constraint';

  -- TC03: negative consultation fee is rejected.
  v_failed := FALSE;
  BEGIN
    INSERT INTO doctors(department_id,doctor_name,specialization,consultation_fee)
    VALUES (1,'Invalid Fee Doctor','Testing',-10);
  EXCEPTION WHEN check_violation THEN v_failed := TRUE;
  END;
  IF NOT v_failed THEN RAISE EXCEPTION 'TC03 FAILED: negative fee was accepted'; END IF;
  RAISE NOTICE 'TC03 PASS: CHECK consultation fee';

  -- TC04: FK rejects an appointment for a missing patient.
  v_failed := FALSE;
  BEGIN
    INSERT INTO appointments(patient_id,doctor_id,appointment_date,appointment_time)
    VALUES (999999,1,CURRENT_DATE,TIME '12:00');
  EXCEPTION WHEN foreign_key_violation THEN v_failed := TRUE;
  END;
  IF NOT v_failed THEN RAISE EXCEPTION 'TC04 FAILED: invalid patient FK was accepted'; END IF;
  RAISE NOTICE 'TC04 PASS: FOREIGN KEY appointment patient';

  -- TC05: inserting an appointment automatically creates a queue token.
  INSERT INTO patients(full_name,phone) VALUES ('Queue Trigger Test','9899990001') RETURNING patient_id INTO v_count;
  INSERT INTO appointments(patient_id,doctor_id,appointment_date,appointment_time,reason)
  VALUES (v_count,1,CURRENT_DATE,TIME '12:15','Automated trigger test') RETURNING appointment_id INTO v_appt;
  SELECT token_number INTO v_token FROM queue_tokens WHERE appointment_id=v_appt;
  IF v_token IS NULL OR v_token<1 THEN RAISE EXCEPTION 'TC05 FAILED: queue token not generated'; END IF;
  RAISE NOTICE 'TC05 PASS: appointment trigger generated token %',v_token;

  -- TC06: appointment status trigger synchronizes queue status.
  UPDATE appointments SET status='IN_CONSULTATION' WHERE appointment_id=v_appt;
  IF (SELECT queue_status FROM queue_tokens WHERE appointment_id=v_appt) <> 'IN_PROGRESS'
    THEN RAISE EXCEPTION 'TC06 FAILED: queue status not synchronized'; END IF;
  RAISE NOTICE 'TC06 PASS: appointment status trigger';

  -- TC07: valid bill and payment function.
  INSERT INTO bills(appointment_id,amount) VALUES(v_appt,500) RETURNING bill_id INTO v_count;
  PERFORM sp_record_payment(v_count,500,'UPI','TEST-MEDTRACK-001');
  IF (SELECT bill_status FROM bills WHERE bill_id=v_count) <> 'PAID'
    THEN RAISE EXCEPTION 'TC07 FAILED: bill did not become PAID'; END IF;
  RAISE NOTICE 'TC07 PASS: payment function and bill status';

  -- TC08: invalid payment amount is rejected.
  v_failed := FALSE;
  BEGIN
    PERFORM sp_record_payment(v_count,0,'CASH','TEST-MEDTRACK-INVALID');
  EXCEPTION WHEN raise_exception THEN v_failed := TRUE;
  END;
  IF NOT v_failed THEN RAISE EXCEPTION 'TC08 FAILED: zero payment was accepted'; END IF;
  RAISE NOTICE 'TC08 PASS: payment validation';

  -- TC09: reporting view returns the new patient visit.
  IF NOT EXISTS (SELECT 1 FROM v_patient_visit_history WHERE appointment_id=v_appt)
    THEN RAISE EXCEPTION 'TC09 FAILED: visit history view missing row'; END IF;
  RAISE NOTICE 'TC09 PASS: patient visit history view';

  -- TC10: token uniqueness constraint (attempt to change this row to an already-used token).
  SELECT MIN(token_number) INTO v_duplicate FROM queue_tokens
    WHERE doctor_id=1 AND token_date=CURRENT_DATE AND appointment_id<>v_appt;
  v_failed := FALSE;
  BEGIN
    UPDATE queue_tokens SET token_number=v_duplicate WHERE appointment_id=v_appt;
  EXCEPTION WHEN unique_violation THEN v_failed := TRUE;
  END;
  IF NOT v_failed THEN RAISE EXCEPTION 'TC10 FAILED: duplicate token was accepted'; END IF;
  RAISE NOTICE 'TC10 PASS: unique doctor/date/token constraint';
END $$;
ROLLBACK;
