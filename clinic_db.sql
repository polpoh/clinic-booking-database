-- clinic_db.sql
-- Complete relational schema for a Clinic Booking System
-- Includes CREATE DATABASE, CREATE TABLEs, constraints, relationships, and minimal seed data.

DROP DATABASE IF EXISTS clinic_db;
CREATE DATABASE clinic_db
  CHARACTER SET = 'utf8mb4'
  COLLATE = 'utf8mb4_unicode_ci';
USE clinic_db;

-- Clinics
CREATE TABLE clinic (
  clinic_id INT AUTO_INCREMENT PRIMARY KEY,
  name VARCHAR(200) NOT NULL,
  address VARCHAR(400),
  phone VARCHAR(30),
  email VARCHAR(150),
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;

-- System users (admin, receptionist, etc.)
CREATE TABLE users (
  user_id INT AUTO_INCREMENT PRIMARY KEY,
  username VARCHAR(80) NOT NULL UNIQUE,
  password_hash VARCHAR(255) NOT NULL,
  full_name VARCHAR(200),
  role ENUM('admin','reception','doctor','pharmacist') NOT NULL DEFAULT 'reception',
  email VARCHAR(150) UNIQUE,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;

-- Medical specialties (for doctors)
CREATE TABLE specialties (
  specialty_id INT AUTO_INCREMENT PRIMARY KEY,
  name VARCHAR(150) NOT NULL UNIQUE,
  description TEXT
) ENGINE=InnoDB;

-- Rooms within a clinic
CREATE TABLE rooms (
  room_id INT AUTO_INCREMENT PRIMARY KEY,
  clinic_id INT NOT NULL,
  room_number VARCHAR(50) NOT NULL,
  type ENUM('consult','treatment','surgery','lab') DEFAULT 'consult',
  capacity INT DEFAULT 1,
  UNIQUE (clinic_id, room_number),
  FOREIGN KEY (clinic_id) REFERENCES clinic(clinic_id) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB;

-- Appointment statuses
CREATE TABLE appointment_status (
  status_id TINYINT PRIMARY KEY,
  name VARCHAR(50) NOT NULL UNIQUE
) ENGINE=InnoDB;

INSERT INTO appointment_status (status_id, name) VALUES
(1,'scheduled'), (2,'checked_in'), (3,'in_consultation'), (4,'completed'), (5,'cancelled'), (6,'no_show')
ON DUPLICATE KEY UPDATE name=VALUES(name);

-- Patients
CREATE TABLE patients (
  patient_id INT AUTO_INCREMENT PRIMARY KEY,
  firstname VARCHAR(120) NOT NULL,
  lastname VARCHAR(120) NOT NULL,
  date_of_birth DATE,
  gender ENUM('male','female','other'),
  phone VARCHAR(30),
  email VARCHAR(150),
  national_id VARCHAR(100),
  address VARCHAR(400),
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  UNIQUE (email),
  UNIQUE (national_id)
) ENGINE=InnoDB;

-- Doctors (linked to clinic and optionally to a users account)
CREATE TABLE doctors (
  doctor_id INT AUTO_INCREMENT PRIMARY KEY,
  clinic_id INT NOT NULL,
  user_id INT DEFAULT NULL,
  firstname VARCHAR(120) NOT NULL,
  lastname VARCHAR(120) NOT NULL,
  phone VARCHAR(30),
  email VARCHAR(150),
  license_number VARCHAR(100) NOT NULL UNIQUE,
  hire_date DATE,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (clinic_id) REFERENCES clinic(clinic_id) ON DELETE CASCADE ON UPDATE CASCADE,
  FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE=InnoDB;

-- M:N: doctors <-> specialties
CREATE TABLE doctor_specialties (
  doctor_id INT NOT NULL,
  specialty_id INT NOT NULL,
  PRIMARY KEY (doctor_id, specialty_id),
  FOREIGN KEY (doctor_id) REFERENCES doctors(doctor_id) ON DELETE CASCADE ON UPDATE CASCADE,
  FOREIGN KEY (specialty_id) REFERENCES specialties(specialty_id) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB;

-- Appointments (core 1:N relationships: patient -> appointments, doctor -> appointments)
CREATE TABLE appointments (
  appointment_id BIGINT AUTO_INCREMENT PRIMARY KEY,
  clinic_id INT NOT NULL,
  patient_id INT NOT NULL,
  doctor_id INT NOT NULL,
  room_id INT,
  scheduled_start DATETIME NOT NULL,
  scheduled_end DATETIME NOT NULL,
  status_id TINYINT NOT NULL DEFAULT 1,
  reason VARCHAR(500),
  notes TEXT,
  created_by INT,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NULL DEFAULT NULL ON UPDATE CURRENT_TIMESTAMP,
  CONSTRAINT chk_time CHECK (scheduled_end > scheduled_start),
  FOREIGN KEY (clinic_id) REFERENCES clinic(clinic_id) ON DELETE CASCADE ON UPDATE CASCADE,
  FOREIGN KEY (patient_id) REFERENCES patients(patient_id) ON DELETE CASCADE ON UPDATE CASCADE,
  FOREIGN KEY (doctor_id) REFERENCES doctors(doctor_id) ON DELETE CASCADE ON UPDATE CASCADE,
  FOREIGN KEY (room_id) REFERENCES rooms(room_id) ON DELETE SET NULL ON UPDATE CASCADE,
  FOREIGN KEY (status_id) REFERENCES appointment_status(status_id) ON DELETE RESTRICT ON UPDATE CASCADE,
  FOREIGN KEY (created_by) REFERENCES users(user_id) ON DELETE SET NULL ON UPDATE CASCADE,
  INDEX idx_appointment_doctor_time (doctor_id, scheduled_start, scheduled_end),
  INDEX idx_appointment_patient_time (patient_id, scheduled_start)
) ENGINE=InnoDB;

-- Services (billable services) and M:N link to appointments
CREATE TABLE services (
  service_id INT AUTO_INCREMENT PRIMARY KEY,
  name VARCHAR(200) NOT NULL,
  code VARCHAR(80) UNIQUE,
  description TEXT,
  price DECIMAL(10,2) DEFAULT 0.00
) ENGINE=InnoDB;

CREATE TABLE appointment_services (
  appointment_service_id BIGINT AUTO_INCREMENT PRIMARY KEY,
  appointment_id BIGINT NOT NULL,
  service_id INT NOT NULL,
  quantity INT NOT NULL DEFAULT 1,
  unit_price DECIMAL(10,2) NOT NULL,
  FOREIGN KEY (appointment_id) REFERENCES appointments(appointment_id) ON DELETE CASCADE ON UPDATE CASCADE,
  FOREIGN KEY (service_id) REFERENCES services(service_id) ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB;

-- Medications, prescriptions, and prescription items (M:N)
CREATE TABLE medications (
  medication_id INT AUTO_INCREMENT PRIMARY KEY,
  name VARCHAR(200) NOT NULL,
  generic_name VARCHAR(200),
  manufacturer VARCHAR(200),
  dosage_form VARCHAR(100),
  strength VARCHAR(100),
  UNIQUE (name, strength)
) ENGINE=InnoDB;

CREATE TABLE prescriptions (
  prescription_id BIGINT AUTO_INCREMENT PRIMARY KEY,
  appointment_id BIGINT NOT NULL,
  prescribed_by INT NOT NULL,
  date_prescribed DATE NOT NULL DEFAULT (CURRENT_DATE),
  notes TEXT,
  FOREIGN KEY (appointment_id) REFERENCES appointments(appointment_id) ON DELETE CASCADE ON UPDATE CASCADE,
  FOREIGN KEY (prescribed_by) REFERENCES doctors(doctor_id) ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB;

CREATE TABLE prescription_items (
  prescription_item_id BIGINT AUTO_INCREMENT PRIMARY KEY,
  prescription_id BIGINT NOT NULL,
  medication_id INT NOT NULL,
  dosage VARCHAR(200),
  frequency VARCHAR(100),
  duration VARCHAR(100),
  quantity INT DEFAULT 1,
  FOREIGN KEY (prescription_id) REFERENCES prescriptions(prescription_id) ON DELETE CASCADE ON UPDATE CASCADE,
  FOREIGN KEY (medication_id) REFERENCES medications(medication_id) ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB;

-- Billing: invoices, invoice items, payments
CREATE TABLE invoices (
  invoice_id BIGINT AUTO_INCREMENT PRIMARY KEY,
  appointment_id BIGINT,
  patient_id INT NOT NULL,
  clinic_id INT NOT NULL,
  total_amount DECIMAL(12,2) NOT NULL DEFAULT 0.00,
  issued_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  paid BOOLEAN DEFAULT FALSE,
  UNIQUE (appointment_id),
  FOREIGN KEY (appointment_id) REFERENCES appointments(appointment_id) ON DELETE SET NULL ON UPDATE CASCADE,
  FOREIGN KEY (patient_id) REFERENCES patients(patient_id) ON DELETE CASCADE ON UPDATE CASCADE,
  FOREIGN KEY (clinic_id) REFERENCES clinic(clinic_id) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB;

CREATE TABLE invoice_items (
  invoice_item_id BIGINT AUTO_INCREMENT PRIMARY KEY,
  invoice_id BIGINT NOT NULL,
  description VARCHAR(400),
  amount DECIMAL(12,2) NOT NULL,
  FOREIGN KEY (invoice_id) REFERENCES invoices(invoice_id) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB;

CREATE TABLE payments (
  payment_id BIGINT AUTO_INCREMENT PRIMARY KEY,
  invoice_id BIGINT NOT NULL,
  amount DECIMAL(12,2) NOT NULL,
  method ENUM('cash','mpesa','card','insurance','other') DEFAULT 'cash',
  paid_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  reference VARCHAR(200),
  FOREIGN KEY (invoice_id) REFERENCES invoices(invoice_id) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB;

-- Audit logs
CREATE TABLE audit_logs (
  log_id BIGINT AUTO_INCREMENT PRIMARY KEY,
  user_id INT,
  action VARCHAR(200),
  details TEXT,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE=InnoDB;

-- -------------------------
-- Minimal seed data for testing (optional, can be removed before submission)
-- -------------------------
INSERT INTO clinic (name, address, phone, email) VALUES
('Kilifi Family Clinic', 'Kilifi, Kenya', '+254700000000', 'info@kilifi-clinic.co.ke');

INSERT INTO users (username, password_hash, full_name, role, email) VALUES
('admin', 'hash_admin_pass', 'System Admin', 'admin', 'admin@clinic.test'),
('recept1', 'hash_recept1', 'Receptionist One', 'reception', 'recept1@clinic.test');

INSERT INTO specialties (name, description) VALUES
('General Practice','Primary care physician'),
('Pediatrics','Children health'),
('Dermatology','Skin specialist');

INSERT INTO rooms (clinic_id, room_number, type) VALUES
(1,'101','consult'), (1,'102','treatment');

INSERT INTO doctors (clinic_id, firstname, lastname, phone, email, license_number, hire_date) VALUES
(1,'James','Mwangi','+254722000001','j.mwangi@clinic.test','LIC-KE-0001','2020-03-01'),
(1,'Aisha','Odongo','+254722000002','a.odongo@clinic.test','LIC-KE-0002','2021-07-15');

INSERT INTO doctor_specialties (doctor_id, specialty_id) VALUES
(1,1),(1,3),(2,1),(2,2);

INSERT INTO patients (firstname, lastname, date_of_birth, gender, phone, email, national_id, address) VALUES
('Peter','Njoroge','1990-05-12','male','+254722100001','peter.njor@sample.test','ID1001','Kilifi town'),
('Grace','Wanjiru','2015-06-20','female','+254722100002','grace.w@sample.test','ID1002','Kilifi estate');

INSERT INTO services (name, code, price) VALUES
('General Consultation','CONS-GP', 500.00),
('Child Vaccine','VAX-CH', 1500.00);

INSERT INTO medications (name, generic_name, dosage_form, strength) VALUES
('Amoxicillin','Amoxicillin','Tablet','500mg'),
('Paracetamol','Paracetamol','Tablet','500mg');

INSERT INTO appointments (clinic_id, patient_id, doctor_id, room_id, scheduled_start, scheduled_end, status_id, reason, created_by)
VALUES
(1, 1, 1, 1, '2025-09-22 09:00:00', '2025-09-22 09:20:00', 1, 'Fever and cough', 2),
(1, 2, 2, 2, '2025-09-22 09:30:00', '2025-09-22 09:45:00', 1, 'Vaccination', 2);

INSERT INTO appointment_services (appointment_id, service_id, quantity, unit_price)
VALUES (1, 1, 1, 500.00), (2, 2, 1, 1500.00);

INSERT INTO prescriptions (appointment_id, prescribed_by, notes) VALUES
(1, 1, 'Give Amoxicillin for 5 days');

INSERT INTO prescription_items (prescription_id, medication_id, dosage, frequency, duration, quantity)
VALUES (1, 1, '500mg', '3 times/day', '5 days', 15);

INSERT INTO invoices (appointment_id, patient_id, clinic_id, total_amount, paid) VALUES
(1, 1, 1, 500.00, FALSE),
(2, 2, 1, 1500.00, FALSE);

INSERT INTO invoice_items (invoice_id, description, amount) VALUES
(1, 'General Consultation', 500.00),
(2, 'Child Vaccine', 1500.00);

-- End of file
