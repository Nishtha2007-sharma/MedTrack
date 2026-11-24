# Faculty Demonstration Checklist

1. Open pgAdmin and connect to the `medtrack` database.
2. Expand `Schemas → public → Tables`; show the 12 relational tables.
3. Right-click `patients` → View/Edit Data → All Rows. Repeat for `doctors`, `appointments`, and `queue_tokens`.
4. Open Query Tool and execute Q1–Q5 in `sql/05_demo_queries.sql`.
5. Show joins, GROUP BY/HAVING, subquery, CASE and information_schema queries (Q3, Q7–Q11).
6. Show stored function `SELECT fn_next_token(1,CURRENT_DATE);`.
7. Insert a new appointment using the sample statement below, then show the automatically generated queue token:

```sql
INSERT INTO appointments(patient_id,doctor_id,appointment_date,appointment_time,reason)
VALUES (1,1,CURRENT_DATE,TIME '13:00','Faculty live demo') RETURNING appointment_id;
SELECT * FROM queue_tokens ORDER BY token_id DESC LIMIT 5;
```

8. Update appointment status and show trigger synchronization:

```sql
UPDATE appointments SET status='IN_CONSULTATION' WHERE appointment_id=<the_id_returned_above>;
SELECT appointment_id,queue_status FROM queue_tokens WHERE appointment_id=<the_id_returned_above>;
SELECT * FROM audit_log ORDER BY audit_id DESC LIMIT 5;
```

9. Run `sql/06_test_cases.sql`; PostgreSQL NOTICE messages show each passing test. The script rolls back its test data.
10. Explain indexes and `EXPLAIN ANALYZE` using Q12–Q13.

All names and patient data in this project are fictional demonstration records.
