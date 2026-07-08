<div align="center">

# 📚 Advanced Library Management System (ALMS)

**A multi-branch library relational database — normalized to 3NF, with triggers, stored procedures, full-text search, and a Metabase reporting layer.**

Built for CS306 – Database Management

[![MySQL](https://img.shields.io/badge/MySQL-8.x-4479A1?logo=mysql&logoColor=white)](https://www.mysql.com/)
[![Metabase](https://img.shields.io/badge/Metabase-Reporting-509EE3?logo=metabase&logoColor=white)](https://www.metabase.com/)
[![3NF](https://img.shields.io/badge/Normalization-3NF-success)]()
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)

</div>

---

## Overview

Most small library chains either run on spreadsheets or on single-branch software that has no concept of "the same book sitting at three different addresses with three different statuses." ALMS is a relational database designed to fix that: it models a multi-branch library where inventory, members, and policy are shared, but every physical copy, loan, and return is tracked independently.

The project takes a semi-structured, six-file source dataset and rebuilds it as a normalized **15-table 3NF schema** in MySQL, then layers on the things that make a database actually usable in production: referential integrity, triggers that enforce business rules the schema alone can't express, stored procedures, full-text search, a simple recommendation engine, and a set of Metabase dashboards for reporting.

## Key Features

- **15-table 3NF relational schema** — 5 lookup tables, 4 master entities, 2 bridge (M:N) tables, 4 operational/event tables
- **Physical vs. logical book separation** (`book` vs. `book_copy`) enabling true multi-branch inventory tracking
- **14 triggers** covering audit logging, borrow-eligibility enforcement, automatic fine calculation, copy status transitions, and FIFO waitlist fulfillment
- **4 stored procedures**, including `sp_search_books` (full-text + keyword search) and `sp_suggest_for_member` (collaborative-filtering book recommendations)
- **7 reporting views** exposing active/overdue loans, member standing, branch inventory, book popularity, and audit history
- **Full audit trail** — every INSERT/UPDATE/DELETE on the critical tables is logged automatically, with the acting user attributed via session variables
- **Metabase dashboards** built on top of the schema for executive reporting
- Fully documented, step-by-step **normalization analysis** (1NF → 2NF → 3NF) starting from the raw source data

## Entity-Relationship Diagram

<p align="center">
  <img src="docs/images/erd_preview.png" alt="ALMS Entity-Relationship Diagram" width="850">
</p>

*Full-resolution ERD (UML/Connolly & Begg notation) available at [`erd/ALMS_ERD.pdf`](erd/ALMS_ERD.pdf).*

## Schema at a Glance

| Category | Tables | Purpose |
|---|---|---|
| **Lookup** | `employee_position`, `member_type`, `publisher`, `category`, `author` | Single source of truth for repeating values; removes transitive dependencies |
| **Master** | `branch`, `employee`, `member`, `book` | The core real-world entities, each with a stable identifier |
| **Bridge** | `book_author`, `book_category` | Resolve the two genuine many-to-many relationships |
| **Operational** | `book_copy`, `issued_status`, `return_status`, `reservation` | Time-based events referencing master/lookup data, never duplicating it |

One deliberate advanced pattern: `branch.manager_id` and `employee.branch_id` form a circular foreign-key pair. It's resolved with a deferred `ALTER TABLE` after both tables exist — branches load with a `NULL` manager first, employees load next, and managers are wired up afterward.

## Business Rules Enforced

- A member can borrow, return, and reserve books at any branch
- Fines are calculated as `overdue_days × daily_rate`, where the rate depends on member type (Student / Faculty / Guest)
- A member cannot exceed their type's active borrow limit, and only `Active` members may borrow
- When a copy is unavailable, members join a FIFO waitlist (`reservation`), fulfilled automatically on the next matching return
- Every book has one or more authors and belongs to one or more categories (true M:N relationships)
- Every change to `member`, `book_copy`, and `issued_status` is captured in `audit_log`

## Project Structure

```
ALMS-Advanced-Library-Management-System/
├── sql/
│   ├── 01_schema_creation.sql        # 15-table 3NF schema, constraints, deferred FK
│   ├── 02_data_insertion.sql         # Seed data + fine backfill
│   ├── 03_triggers_procedures.sql    # Audit log, 14 triggers, 2 core procedures
│   ├── 04_operations.sql             # CRUD + 30 advanced SQL queries (joins, subqueries, aggregates)
│   └── 05_views_fulltext.sql         # 7 views, FULLTEXT search, recommendation engine
├── docs/
│   ├── ALMS_ProjectReport.pdf        # Full project report (problem statement → conclusion)
│   ├── ALMS_Normalization_PK_FK.pdf  # 1NF → 2NF → 3NF walkthrough, PK/FK catalogue
│   └── ALMS_ProjectProposal.pdf      # Original project proposal
├── erd/
│   └── ALMS_ERD.pdf                  # Entity-Relationship Diagram (UML notation)
└── data/
    └── *.csv                         # Original semi-structured source dataset
```

## Getting Started

**Requirements:** MySQL 8.x, and optionally [Metabase](https://www.metabase.com/) for dashboards.

Run the SQL scripts **in order** — each one depends on the tables and data created by the last:

```bash
mysql -u root -p < sql/01_schema_creation.sql
mysql -u root -p < sql/02_data_insertion.sql
mysql -u root -p < sql/03_triggers_procedures.sql
mysql -u root -p < sql/04_operations.sql
mysql -u root -p < sql/05_views_fulltext.sql
```

Then, to try the higher-level features:

```sql
-- Issue and return a book through the procedures (fires eligibility checks,
-- audit logging, and copy-status triggers automatically)
CALL sp_issue_book('IS201', 'C101', 3, 'E104');
CALL sp_return_book('RS201', 'IS201', 'Good', 'E104');

-- Full-text + keyword search across title, author, category, and ISBN
CALL sp_search_books('fantasy');

-- Collaborative-filtering recommendations for a member
CALL sp_suggest_for_member('C101');

-- Reporting views
SELECT * FROM v_overdue_loans;
SELECT * FROM v_branch_inventory;
SELECT * FROM v_book_popularity ORDER BY times_borrowed DESC;
```

## Tech Stack

- **Database:** MySQL 8.x
- **Reporting / BI:** Metabase (JAR-based deployment)
- **Design:** ERD in UML multiplicity notation (Connolly & Begg), Semantic Net diagrams for relationship justification

## Documentation

Full write-ups live in [`docs/`](docs/):

- **Project Report** — problem statement, business rules, ERD, implementation details, and three management reports
- **Normalization Analysis** — anomaly analysis on the raw source data, entity dictionary, and the full 1NF → 2NF → 3NF decomposition with a worked example

## Authors

- Abdalkarim Alaraj
- Yahya Abushar

Supervised by Expert Adnan Fehratbegović · CS306 Database Management, Prof. Kazeem Oladejo

## License

This project is licensed under the [MIT License](LICENSE).
