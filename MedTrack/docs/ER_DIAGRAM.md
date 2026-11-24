# MedTrack — ER Model

```mermaid
erDiagram
  DEPARTMENTS ||--o{ DOCTORS : contains
  PATIENTS ||--o{ APPOINTMENTS : books
  DOCTORS ||--o{ APPOINTMENTS : attends
  APPOINTMENTS ||--|| QUEUE_TOKENS : generates
  APPOINTMENTS ||--o| CONSULTATIONS : has
  CONSULTATIONS ||--o| PRESCRIPTIONS : creates
  PRESCRIPTIONS ||--o{ PRESCRIPTION_ITEMS : includes
  MEDICINES ||--o{ PRESCRIPTION_ITEMS : prescribed_as
  APPOINTMENTS ||--o| BILLS : billed_as
  BILLS ||--o{ PAYMENTS : receives
  APPOINTMENTS ||--o{ AUDIT_LOG : status_changes
```

## Normalization notes
- 1NF: attributes are atomic; medicines are not stored as comma-separated values. Each prescribed medicine is a separate `prescription_items` row.
- 2NF: tables use single-column surrogate primary keys; relationship-specific attributes live in their relationship tables.
- 3NF: department names are stored once in `departments`, doctor data in `doctors`, medicine catalog data in `medicines`; appointment rows store only foreign keys rather than repeating descriptive data.

## Relationship summary
- One department has many doctors.
- One patient can book many appointments; one doctor can attend many appointments.
- Each appointment creates at most one queue token and can have one consultation and one bill.
- A consultation can have one prescription, which can contain multiple medicines through `prescription_items`.
- A bill can receive multiple payments.
