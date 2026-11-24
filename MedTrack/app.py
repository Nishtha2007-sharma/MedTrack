#!/usr/bin/env python3
"""MedTrack DBMS Capstone — PostgreSQL-backed demo CLI.
Run: python app.py | Configure PGHOST, PGPORT, PGDATABASE, PGUSER, PGPASSWORD.
"""
import os
import sys
import getpass
import psycopg2
from psycopg2 import sql
from psycopg2.extras import RealDictCursor


def connect():
    user = os.getenv('PGUSER') or input('PostgreSQL username [postgres]: ').strip() or 'postgres'
    password = os.getenv('PGPASSWORD')
    if password is None:
        password = getpass.getpass('PostgreSQL password: ')
    return psycopg2.connect(host=os.getenv('PGHOST', 'localhost'),
        port=os.getenv('PGPORT', '5432'), dbname=os.getenv('PGDATABASE', 'medtrack'),
        user=user, password=password)


def show_rows(cur, query, params=None):
    cur.execute(query, params)
    if cur.description is None:
        print(f'\nQuery executed. Rows affected: {cur.rowcount}')
        return
    rows = cur.fetchall()
    cols = [d.name for d in cur.description]
    values = [[('NULL' if r[c] is None else str(r[c])) for c in cols] for r in rows]
    widths = [min(34, max([len(c)] + [len(v[i]) for v in values])) for i, c in enumerate(cols)]
    print('\n' + ' | '.join(c[:widths[i]].ljust(widths[i]) for i, c in enumerate(cols)))
    print('-+-'.join('-' * w for w in widths))
    for row in values:
        print(' | '.join(v[:widths[i]].ljust(widths[i]) for i, v in enumerate(row)))
    print(f'({len(rows)} rows)')


def list_tables(conn):
    with conn.cursor(cursor_factory=RealDictCursor) as cur:
        show_rows(cur, """SELECT table_name FROM information_schema.tables
          WHERE table_schema='public' AND table_type='BASE TABLE' ORDER BY table_name""")


def browse_table(conn):
    with conn.cursor() as cur:
        cur.execute("SELECT table_name FROM information_schema.tables WHERE table_schema='public' AND table_type='BASE TABLE' ORDER BY table_name")
        tables = [r[0] for r in cur.fetchall()]
    print('\nTables:', ', '.join(tables))
    name = input('Table name: ').strip()
    if name not in tables:
        print('Unknown table. Choose a name from the list above.'); return
    with conn.cursor(cursor_factory=RealDictCursor) as cur:
        show_rows(cur, sql.SQL('SELECT * FROM {} ORDER BY 1 LIMIT 100').format(sql.Identifier(name)))


def query_console(conn):
    print('\nSQL Query Runner — enter one SQL statement; type BACK to return.')
    while True:
        query = input('\nmedtrack=> ').strip()
        if query.upper() in ('BACK', 'EXIT', 'QUIT'):
            return
        if not query:
            continue
        try:
            with conn.cursor(cursor_factory=RealDictCursor) as cur:
                show_rows(cur, query)
            conn.commit()
        except psycopg2.Error as exc:
            conn.rollback()
            print('SQL ERROR:', (exc.diag.message_primary if exc.diag else str(exc)))


def add_patient(conn):
    name = input('Patient full name: ').strip()
    phone = input('Phone (unique): ').strip()
    gender = input('Gender [Male/Female/Other/Prefer not to say]: ').strip() or None
    email = input('Email (optional): ').strip() or None
    try:
        with conn.cursor() as cur:
            cur.execute('INSERT INTO patients(full_name,phone,gender,email) VALUES(%s,%s,%s,%s) RETURNING patient_id', (name, phone, gender, email))
            pid = cur.fetchone()[0]
        conn.commit(); print('Patient registered. Patient ID:', pid)
    except psycopg2.Error as exc:
        conn.rollback(); print('Registration failed:', exc.diag.message_primary if exc.diag else exc)


def book_appointment(conn):
    try:
        pid = int(input('Patient ID: ')); did = int(input('Doctor ID: '))
        day = input('Appointment date YYYY-MM-DD [today]: ').strip() or None
        tm = input('Appointment time HH:MM [09:00]: ').strip() or '09:00'
        reason = input('Reason: ').strip() or None
        with conn.cursor() as cur:
            cur.execute('''INSERT INTO appointments(patient_id,doctor_id,appointment_date,appointment_time,reason)
              VALUES(%s,%s,COALESCE(%s::date,CURRENT_DATE),%s::time,%s) RETURNING appointment_id''', (pid,did,day,tm,reason))
            aid = cur.fetchone()[0]
            cur.execute('SELECT token_number FROM queue_tokens WHERE appointment_id=%s', (aid,))
            token = cur.fetchone()[0]
        conn.commit(); print(f'Appointment booked. Appointment ID: {aid} | Token: OPD-{token:03d}')
    except (ValueError, psycopg2.Error) as exc:
        conn.rollback(); print('Booking failed:', exc.diag.message_primary if isinstance(exc, psycopg2.Error) and exc.diag else exc)


def update_status(conn):
    aid = input('Appointment ID: ').strip()
    status = input('New status [CHECKED_IN/IN_CONSULTATION/COMPLETED/CANCELLED/NO_SHOW]: ').strip().upper()
    allowed = {'CHECKED_IN','IN_CONSULTATION','COMPLETED','CANCELLED','NO_SHOW'}
    if status not in allowed:
        print('Invalid status.'); return
    try:
        with conn.cursor() as cur:
            cur.execute('UPDATE appointments SET status=%s WHERE appointment_id=%s', (status, aid))
            if cur.rowcount == 0: raise ValueError('Appointment ID not found')
        conn.commit(); print('Appointment and queue status updated.')
    except (ValueError, psycopg2.Error) as exc:
        conn.rollback(); print('Update failed:', exc.diag.message_primary if isinstance(exc, psycopg2.Error) and exc.diag else exc)


def main():
    try:
        conn = connect()
    except psycopg2.Error as exc:
        print('Database connection failed:', exc); print('Check PostgreSQL service and PG* environment variables.'); return 1
    print('\n=== MedTrack | Hospital OPD & Queue Management ===')
    try:
        while True:
            print('''\n1. List database tables
2. Browse table records
3. Run SQL query
4. Register patient
5. Book appointment + generate token
6. Update appointment/queue status
7. View live patient queue
8. View doctor daily summary
0. Exit''')
            choice = input('Select: ').strip()
            if choice == '0': break
            elif choice == '1': list_tables(conn)
            elif choice == '2': browse_table(conn)
            elif choice == '3': query_console(conn)
            elif choice == '4': add_patient(conn)
            elif choice == '5': book_appointment(conn)
            elif choice == '6': update_status(conn)
            elif choice == '7':
                with conn.cursor(cursor_factory=RealDictCursor) as cur: show_rows(cur, 'SELECT * FROM v_live_queue ORDER BY doctor_id,token_number')
            elif choice == '8':
                with conn.cursor(cursor_factory=RealDictCursor) as cur: show_rows(cur, 'SELECT * FROM v_doctor_daily_summary ORDER BY appointment_date,doctor_id')
            else: print('Choose a valid option.')
    finally:
        conn.close()
    return 0

if __name__ == '__main__':
    sys.exit(main())
