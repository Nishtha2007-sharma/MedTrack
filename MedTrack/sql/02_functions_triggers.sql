-- PHASE 2: STORED FUNCTIONS + TRIGGERS
CREATE OR REPLACE FUNCTION fn_next_token(p_doctor_id BIGINT, p_token_date DATE)
RETURNS INTEGER LANGUAGE plpgsql AS $$
DECLARE v_next INTEGER;
BEGIN
  -- Serialize token allocation per doctor/date to avoid duplicate numbers.
  PERFORM pg_advisory_xact_lock(hashtextextended(p_doctor_id::TEXT || ':' || p_token_date::TEXT, 0));
  SELECT COALESCE(MAX(token_number),0)+1 INTO v_next
  FROM queue_tokens WHERE doctor_id=p_doctor_id AND token_date=p_token_date;
  RETURN v_next;
END; $$;

CREATE OR REPLACE FUNCTION trg_create_queue_token()
RETURNS TRIGGER LANGUAGE plpgsql AS $$
DECLARE v_token INTEGER;
BEGIN
  IF NEW.status <> 'CANCELLED' THEN
    v_token := fn_next_token(NEW.doctor_id, NEW.appointment_date);
    INSERT INTO queue_tokens(appointment_id,doctor_id,token_date,token_number)
    VALUES (NEW.appointment_id,NEW.doctor_id,NEW.appointment_date,v_token);
  END IF;
  RETURN NEW;
END; $$;
DROP TRIGGER IF EXISTS after_appointment_insert_token ON appointments;
CREATE TRIGGER after_appointment_insert_token
AFTER INSERT ON appointments FOR EACH ROW EXECUTE FUNCTION trg_create_queue_token();

CREATE OR REPLACE FUNCTION trg_sync_queue_status()
RETURNS TRIGGER LANGUAGE plpgsql AS $$
DECLARE v_queue_status VARCHAR(20);
BEGIN
  IF NEW.status IS DISTINCT FROM OLD.status THEN
    v_queue_status := CASE NEW.status
      WHEN 'BOOKED' THEN 'WAITING'
      WHEN 'CHECKED_IN' THEN 'WAITING'
      WHEN 'IN_CONSULTATION' THEN 'IN_PROGRESS'
      WHEN 'COMPLETED' THEN 'COMPLETED'
      WHEN 'CANCELLED' THEN 'CANCELLED'
      WHEN 'NO_SHOW' THEN 'SKIPPED'
      ELSE 'WAITING' END;
    UPDATE queue_tokens SET queue_status=v_queue_status,
      called_at=CASE WHEN NEW.status='IN_CONSULTATION' THEN COALESCE(called_at,NOW()) ELSE called_at END,
      completed_at=CASE WHEN NEW.status='COMPLETED' THEN NOW() ELSE completed_at END
    WHERE appointment_id=NEW.appointment_id;
    INSERT INTO audit_log(table_name,record_id,action,old_status,new_status)
    VALUES ('appointments',NEW.appointment_id,'STATUS_UPDATE',OLD.status,NEW.status);
  END IF;
  RETURN NEW;
END; $$;
DROP TRIGGER IF EXISTS after_appointment_status_change ON appointments;
CREATE TRIGGER after_appointment_status_change
AFTER UPDATE OF status ON appointments FOR EACH ROW EXECUTE FUNCTION trg_sync_queue_status();

CREATE OR REPLACE FUNCTION sp_record_payment(p_bill_id BIGINT,p_amount NUMERIC,p_method VARCHAR,p_reference VARCHAR DEFAULT NULL)
RETURNS BIGINT LANGUAGE plpgsql AS $$
DECLARE v_payment_id BIGINT; v_total NUMERIC; v_paid NUMERIC;
BEGIN
  IF p_amount IS NULL OR p_amount <= 0 THEN RAISE EXCEPTION 'Payment amount must be greater than zero'; END IF;
  INSERT INTO payments(bill_id,amount,payment_method,payment_reference)
  VALUES(p_bill_id,p_amount,p_method,p_reference) RETURNING payment_id INTO v_payment_id;
  SELECT amount INTO v_total FROM bills WHERE bill_id=p_bill_id FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'Bill % does not exist',p_bill_id; END IF;
  SELECT COALESCE(SUM(amount),0) INTO v_paid FROM payments WHERE bill_id=p_bill_id;
  UPDATE bills SET bill_status=CASE WHEN v_paid>=v_total THEN 'PAID' ELSE 'PARTIAL' END WHERE bill_id=p_bill_id;
  RETURN v_payment_id;
END; $$;
