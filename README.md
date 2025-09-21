# Clinic Booking System Database

## 📌 Project Overview
This project is a **relational database management system (RDBMS)** designed for a **Clinic Booking System**.  
It is implemented in **MySQL** and demonstrates good database design practices.

The database supports:
- Patient records
- Doctor records and specialties
- Clinic rooms
- Appointment scheduling
- Services offered
- Prescriptions and medications
- Billing and payments

---

## 🛠️ Features Implemented
- **Well-structured tables** with clear data types
- **Constraints**: `PRIMARY KEY`, `FOREIGN KEY`, `NOT NULL`, `UNIQUE`
- **Relationships**:
  - One-to-One (e.g., appointment → invoice)
  - One-to-Many (e.g., doctor → appointments, patient → appointments)
  - Many-to-Many (e.g., doctor ↔ specialties, prescription ↔ medications)

---

## 📂 File Included
- **`clinic_db.sql`** → contains:
  - `CREATE DATABASE` statement
  - All `CREATE TABLE` statements
  - Relationship constraints (foreign keys, unique, not null)
  - (Optional) Sample seed data for quick testing

---

## ▶️ How to Run
1. Open **MySQL Workbench** or **phpMyAdmin**.
2. Run the SQL file:
   ```sql
   SOURCE path/to/clinic_db.sql;
