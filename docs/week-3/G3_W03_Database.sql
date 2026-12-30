-- ============================================================
-- PawCare Clinic - Group 3 - Week 3 (Topic 11)
-- One script: creates the whole database from empty, with sample data.
--
-- Design: Thiha Thu's version 2 database, repository kaungkaung453/vet-clinic,
--         branch integration/pawcare-v2, commit 3707a17 (29 December 2026).
-- Put together into one file by Claude (AI assistant), which also added the
-- comments and some sample data. See the data dictionary, section 6.
--
-- For MariaDB 10.4 (XAMPP). In phpMyAdmin: open the Import page, choose
-- this file and press Go. Or in a terminal: mysql -u root < G3_W03_Database.sql
--
-- SAFE: if a database named pawcare_v2 already exists, the script stops at
-- the first command and changes nothing. To test next to an existing copy,
-- change the name pawcare_v2 in the two lines under PART 1.
--
-- All sample people, pets and medicines are not real.
-- The password of every sample account is: password
-- Do not use these accounts on a public website.
-- ============================================================

-- ------------------------------------------------------------
-- PART 1. Create the empty database
-- ------------------------------------------------------------
CREATE DATABASE pawcare_v2 CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE pawcare_v2;

SET NAMES utf8mb4 COLLATE utf8mb4_unicode_ci;
SET time_zone = '+07:00';
-- Strict mode: wrong values are refused, not changed silently.
SET SESSION sql_mode = 'STRICT_ALL_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,NO_ENGINE_SUBSTITUTION';

-- ------------------------------------------------------------
-- PART 2. Create the 18 tables, with keys and rules
-- ------------------------------------------------------------

-- 1. users
-- People who can sign in: customers, vets and administrators (C1, C2, V1, A1, A2).
CREATE TABLE users (
    user_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    full_name VARCHAR(100) NOT NULL,
    email VARCHAR(120) NOT NULL UNIQUE,
    password_hash VARCHAR(255) NOT NULL,
    phone VARCHAR(25),
    role ENUM('customer','vet','admin') NOT NULL DEFAULT 'customer',
    specialization VARCHAR(100),
    status ENUM('active','inactive') NOT NULL DEFAULT 'active',
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;

-- 2. pets
-- Pets. Each pet belongs to one customer (C3).
CREATE TABLE pets (
    pet_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    owner_id INT UNSIGNED NOT NULL,
    name VARCHAR(80) NOT NULL,
    species VARCHAR(50) NOT NULL,
    breed VARCHAR(80),
    gender ENUM('Male','Female','Unknown') NOT NULL DEFAULT 'Unknown',
    dob DATE,
    weight_kg DECIMAL(7,2) CHECK(weight_kg > 0),
    notes TEXT,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    UNIQUE(pet_id,owner_id),
    FOREIGN KEY(owner_id) REFERENCES users(user_id)
) ENGINE=InnoDB;

-- 3. service_resources
-- What can be reserved: each vet, and each bathing or grooming station (A4).
CREATE TABLE service_resources (
    resource_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(120) NOT NULL,
    resource_type ENUM('vet','bathing','grooming','other') NOT NULL,
    vet_id INT UNSIGNED UNIQUE,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    CHECK((resource_type='vet' AND vet_id IS NOT NULL) OR (resource_type<>'vet' AND vet_id IS NULL)),
    FOREIGN KEY(vet_id) REFERENCES users(user_id)
) ENGINE=InnoDB;

-- 4. services
-- Services the clinic sells, with price and duration (A3).
CREATE TABLE services (
    service_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(120) NOT NULL,
    category ENUM('Check-up','Vaccination','Bathing','Grooming','Other') NOT NULL,
    description TEXT,
    price DECIMAL(10,2) NOT NULL CHECK(price>=0),
    duration_minutes SMALLINT UNSIGNED NOT NULL CHECK(duration_minutes>0),
    requires_vet BOOLEAN NOT NULL,
    resource_type ENUM('vet','bathing','grooming','other') NOT NULL,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CHECK((requires_vet=1 AND resource_type='vet') OR (requires_vet=0 AND resource_type<>'vet')),
    CONSTRAINT cl08_category CHECK(category <> '' AND (category <> 'Vaccination' OR requires_vet=1))
) ENGINE=InnoDB;

-- 5. clinic_settings
-- Opening hours for each weekday. 1 = Monday, 7 = Sunday (A4).
CREATE TABLE clinic_settings (
    weekday TINYINT UNSIGNED PRIMARY KEY CHECK(weekday BETWEEN 1 AND 7),
    opens_at TIME NOT NULL,
    closes_at TIME NOT NULL,
    is_open BOOLEAN NOT NULL DEFAULT TRUE,
    CHECK(opens_at<closes_at)
) ENGINE=InnoDB;

-- 6. vet_schedules
-- Working hours of each vet (A4, V8).
CREATE TABLE vet_schedules (
    schedule_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    vet_id INT UNSIGNED NOT NULL,
    start_at DATETIME NOT NULL,
    end_at DATETIME NOT NULL,
    CHECK(start_at<end_at),
    INDEX(vet_id,start_at,end_at),
    FOREIGN KEY(vet_id) REFERENCES users(user_id)
) ENGINE=InnoDB;

-- 7. appointments
-- One visit for one pet (C4, A5, V2).
CREATE TABLE appointments (
    appt_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    customer_id INT UNSIGNED NOT NULL,
    pet_id INT UNSIGNED NOT NULL,
    preferred_vet_id INT UNSIGNED,
    vet_id INT UNSIGNED,
    start_at DATETIME NOT NULL,
    end_at DATETIME NOT NULL,
    status ENUM('Pending','Confirmed','Checked in','In progress','Completed','Cancelled','No-show') NOT NULL DEFAULT 'Pending',
    customer_notes TEXT,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CHECK(start_at<end_at),
    INDEX(pet_id,start_at,end_at),
    FOREIGN KEY(pet_id,customer_id) REFERENCES pets(pet_id,owner_id),
    FOREIGN KEY(customer_id) REFERENCES users(user_id),
    FOREIGN KEY(preferred_vet_id) REFERENCES users(user_id),
    FOREIGN KEY(vet_id) REFERENCES users(user_id)
) ENGINE=InnoDB;

-- 8. appointment_services
-- The services inside a visit. The price is saved at booking time (C4, V7, A6).
CREATE TABLE appointment_services (
    id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    appt_id INT UNSIGNED NOT NULL,
    service_id INT UNSIGNED NOT NULL,
    service_name VARCHAR(120) NOT NULL,
    unit_price DECIMAL(10,2) NOT NULL CHECK(unit_price>=0),
    duration_minutes SMALLINT UNSIGNED NOT NULL CHECK(duration_minutes>0),
    requires_vet BOOLEAN NOT NULL,
    resource_type ENUM('vet','bathing','grooming','other') NOT NULL,
    start_at DATETIME NOT NULL,
    end_at DATETIME NOT NULL,
    status ENUM('Pending','In progress','Completed','Cancelled') NOT NULL DEFAULT 'Pending',
    completed_by INT UNSIGNED,
    completed_at DATETIME,
    cancellation_reason TEXT,
    is_vaccination TINYINT UNSIGNED NULL DEFAULT NULL,
    CHECK(start_at<end_at),
    CHECK(TIMESTAMPDIFF(MINUTE,start_at,end_at)=duration_minutes),
    CHECK((requires_vet=1 AND resource_type='vet') OR (requires_vet=0 AND resource_type<>'vet')),
    CHECK(status<>'Completed' OR (completed_by IS NOT NULL AND completed_at IS NOT NULL)),
    CHECK(status<>'Cancelled' OR cancellation_reason IS NOT NULL),
    CONSTRAINT cl08_snapshot CHECK(is_vaccination IS NULL OR is_vaccination=0 OR (is_vaccination=1 AND requires_vet=1)),
    UNIQUE(appt_id,service_id),
    UNIQUE(id,appt_id),
    FOREIGN KEY(appt_id) REFERENCES appointments(appt_id),
    FOREIGN KEY(service_id) REFERENCES services(service_id),
    FOREIGN KEY(completed_by) REFERENCES users(user_id)
) ENGINE=InnoDB;

-- 9. resource_reservations
-- The time a vet or station is reserved for one service (rule 4).
CREATE TABLE resource_reservations (
    reservation_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    appointment_service_id INT UNSIGNED NOT NULL,
    resource_id INT UNSIGNED NOT NULL,
    start_at DATETIME NOT NULL,
    end_at DATETIME NOT NULL,
    released_at DATETIME,
    active_service_id INT UNSIGNED AS (IF(released_at IS NULL,appointment_service_id,NULL)) PERSISTENT,
    UNIQUE(active_service_id),
    CHECK(start_at<end_at),
    INDEX(resource_id,released_at,start_at,end_at),
    FOREIGN KEY(appointment_service_id) REFERENCES appointment_services(id),
    FOREIGN KEY(resource_id) REFERENCES service_resources(resource_id)
) ENGINE=InnoDB;

-- 10. appointment_status_history
-- Every status change of a visit (rule 7).
CREATE TABLE appointment_status_history (
    history_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    appt_id INT UNSIGNED NOT NULL,
    old_status ENUM('Pending','Confirmed','Checked in','In progress','Completed','Cancelled','No-show'),
    new_status ENUM('Pending','Confirmed','Checked in','In progress','Completed','Cancelled','No-show') NOT NULL,
    changed_by INT UNSIGNED,
    reason TEXT,
    changed_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY(appt_id) REFERENCES appointments(appt_id),
    FOREIGN KEY(changed_by) REFERENCES users(user_id)
) ENGINE=InnoDB;

-- 11. medical_records
-- One examination for one visit (V4, C5, V3).
CREATE TABLE medical_records (
    record_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    appt_id INT UNSIGNED NOT NULL UNIQUE,
    vet_id INT UNSIGNED NOT NULL,
    exam_date DATE NOT NULL,
    weight_kg DECIMAL(7,2) CHECK(weight_kg>0),
    temperature_c DECIMAL(4,1),
    heart_rate SMALLINT UNSIGNED,
    respiratory_rate SMALLINT UNSIGNED,
    symptoms TEXT,
    diagnosis TEXT NOT NULL,
    treatment TEXT NOT NULL,
    clinical_notes TEXT,
    finalised_at DATETIME,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY(appt_id) REFERENCES appointments(appt_id),
    FOREIGN KEY(vet_id) REFERENCES users(user_id)
) ENGINE=InnoDB;

-- 12. prescriptions
-- Medicines given in an examination (V5).
CREATE TABLE prescriptions (
    prescription_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    record_id INT UNSIGNED NOT NULL,
    medication_name VARCHAR(150) NOT NULL,
    dosage VARCHAR(120) NOT NULL,
    frequency VARCHAR(120) NOT NULL,
    duration VARCHAR(120) NOT NULL,
    instructions TEXT,
    FOREIGN KEY(record_id) REFERENCES medical_records(record_id)
) ENGINE=InnoDB;

-- 13. vaccinations
-- Vaccines given, and the next due date (V5, C6).
CREATE TABLE vaccinations (
    vaccination_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    record_id INT UNSIGNED NOT NULL,
    vaccine_name VARCHAR(120) NOT NULL,
    administered_at DATE NOT NULL,
    next_due_date DATE,
    appointment_service_id INT UNSIGNED NULL DEFAULT NULL,
    CHECK(next_due_date IS NULL OR next_due_date>administered_at),
    INDEX(next_due_date),
    INDEX record_id (record_id),
    FOREIGN KEY(record_id) REFERENCES medical_records(record_id),
    INDEX cl09_service (appointment_service_id),
    CONSTRAINT cl09_service_fk FOREIGN KEY(appointment_service_id) REFERENCES appointment_services(id)
        ON UPDATE RESTRICT ON DELETE RESTRICT
) ENGINE=InnoDB;

-- 14. medical_record_amendments
-- Could item: corrections to a finalised record (V6).
CREATE TABLE medical_record_amendments (
    amendment_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    record_id INT UNSIGNED NOT NULL,
    amended_by INT UNSIGNED NOT NULL,
    reason TEXT NOT NULL,
    amendment_text TEXT NOT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY(record_id) REFERENCES medical_records(record_id),
    FOREIGN KEY(amended_by) REFERENCES users(user_id)
) ENGINE=InnoDB;

-- 15. invoices
-- One bill for one visit (A7, C7).
CREATE TABLE invoices (
    invoice_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    appt_id INT UNSIGNED NOT NULL UNIQUE,
    admin_id INT UNSIGNED,
    total_amount DECIMAL(12,2) NOT NULL DEFAULT 0 CHECK(total_amount>=0),
    payment_status ENUM('Unpaid','Paid','Void') NOT NULL DEFAULT 'Unpaid',
    issued_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    UNIQUE(invoice_id,appt_id),
    FOREIGN KEY(appt_id) REFERENCES appointments(appt_id),
    FOREIGN KEY(admin_id) REFERENCES users(user_id)
) ENGINE=InnoDB;

-- 16. invoice_items
-- The lines of an invoice, one for each completed service (A7, C7).
CREATE TABLE invoice_items (
    item_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    invoice_id INT UNSIGNED NOT NULL,
    appt_id INT UNSIGNED NOT NULL,
    appointment_service_id INT UNSIGNED NOT NULL UNIQUE,
    description VARCHAR(150) NOT NULL,
    quantity INT UNSIGNED NOT NULL DEFAULT 1 CHECK(quantity=1),
    unit_price DECIMAL(10,2) NOT NULL CHECK(unit_price>=0),
    line_total DECIMAL(12,2) AS (quantity*unit_price) PERSISTENT,
    FOREIGN KEY(invoice_id,appt_id) REFERENCES invoices(invoice_id,appt_id),
    FOREIGN KEY(appointment_service_id,appt_id) REFERENCES appointment_services(id,appt_id)
) ENGINE=InnoDB;

-- 17. payments
-- One full payment for one invoice (A7).
CREATE TABLE payments (
    payment_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    invoice_id INT UNSIGNED NOT NULL UNIQUE,
    recorded_by INT UNSIGNED NOT NULL,
    amount DECIMAL(12,2) NOT NULL CHECK(amount>=0),
    method ENUM('Cash','Bank Transfer') NOT NULL,
    reference_no VARCHAR(120),
    paid_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY(invoice_id) REFERENCES invoices(invoice_id),
    FOREIGN KEY(recorded_by) REFERENCES users(user_id)
) ENGINE=InnoDB;

-- 18. audit_logs
-- Could item: history of important actions (part of A8).
CREATE TABLE audit_logs (
    audit_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    actor_id INT UNSIGNED,
    action VARCHAR(80) NOT NULL,
    entity_type VARCHAR(80) NOT NULL,
    entity_id BIGINT UNSIGNED,
    details TEXT,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    INDEX(entity_type,entity_id),
    FOREIGN KEY(actor_id) REFERENCES users(user_id)
) ENGINE=InnoDB;

-- ------------------------------------------------------------
-- PART 3. Sample data
-- The data is added before the triggers in PART 4, because some sample
-- visits are already finished and the triggers protect finished visits.
-- ------------------------------------------------------------
START TRANSACTION;

-- Accounts: 1 administrator, 3 vets, 5 customers
INSERT INTO users (user_id, full_name, email, password_hash, phone, role, specialization) VALUES
(1,'Clinic Manager','admin@vetclinic.local','$2y$10$92IXUNpkjO0rOQ5byMi.Ye4oKoEa3Ro9llC/.og/at2.uheWG/igi','0901000001','admin',NULL),
(2,'Dr. Minh Tran','vet1@vetclinic.local','$2y$10$92IXUNpkjO0rOQ5byMi.Ye4oKoEa3Ro9llC/.og/at2.uheWG/igi','0901000002','vet','General Veterinary Medicine'),
(3,'Dr. Lan Nguyen','vet2@vetclinic.local','$2y$10$92IXUNpkjO0rOQ5byMi.Ye4oKoEa3Ro9llC/.og/at2.uheWG/igi','0901000003','vet','Surgery & Vaccination'),
(4,'Thiha Thu','customer@vetclinic.local','$2y$10$92IXUNpkjO0rOQ5byMi.Ye4oKoEa3Ro9llC/.og/at2.uheWG/igi','0901000004','customer',NULL),
(5,'Dr. An Le','vet3@vetclinic.local','$2y$10$92IXUNpkjO0rOQ5byMi.Ye4oKoEa3Ro9llC/.og/at2.uheWG/igi',NULL,'vet','Preventive Care'),
(6,'Mai Nguyen','customer2@vetclinic.local','$2y$10$92IXUNpkjO0rOQ5byMi.Ye4oKoEa3Ro9llC/.og/at2.uheWG/igi',NULL,'customer',NULL),
(7,'Alex Chen','customer3@vetclinic.local','$2y$10$92IXUNpkjO0rOQ5byMi.Ye4oKoEa3Ro9llC/.og/at2.uheWG/igi',NULL,'customer',NULL),
(8,'Linh Pham','customer4@vetclinic.local','$2y$10$92IXUNpkjO0rOQ5byMi.Ye4oKoEa3Ro9llC/.og/at2.uheWG/igi',NULL,'customer',NULL),
(9,'Sam Taylor','customer5@vetclinic.local','$2y$10$92IXUNpkjO0rOQ5byMi.Ye4oKoEa3Ro9llC/.og/at2.uheWG/igi',NULL,'customer',NULL);

INSERT INTO pets (pet_id, owner_id, name, species, breed, gender, dob, weight_kg, notes) VALUES
(1,4,'Milo','Dog','Golden Retriever','Male','2024-03-15',18.5,NULL),
(2,4,'Luna','Cat','British Shorthair','Female','2025-01-10',4.2,NULL),
(3,4,'Biscuit','Dog','Corgi','Male','2023-12-12',12,NULL),
(4,6,'Bella','Dog','Poodle','Female','2023-04-01',6,NULL),
(5,6,'Coco','Cat','Domestic Shorthair','Male','2024-06-01',4,NULL),
(6,7,'Max','Dog','Labrador','Male','2022-02-01',28,NULL),
(7,7,'Snow','Rabbit','Lop','Female','2025-03-01',2,NULL),
(8,8,'Nala','Cat','Persian','Female','2024-05-01',4.5,NULL),
(9,9,'Rocky','Dog','Beagle','Male','2023-08-01',12,NULL),
(10,9,'Oreo','Cat','Domestic Shorthair','Male','2025-01-01',3.5,NULL);

INSERT INTO services (service_id, name, category, price, duration_minutes, requires_vet, resource_type) VALUES
(1,'General Health Check-up','Check-up',15,30,1,'vet'),
(2,'Core Vaccination (5-in-1 / Rabies)','Vaccination',25,15,1,'vet'),
(3,'Medicated Pet Bathing','Bathing',12,30,0,'bathing'),
(4,'Full Grooming & Nail Trim','Grooming',22,60,0,'grooming'),
(5,'Follow-up Examination','Check-up',10,20,1,'vet'),
(6,'Wellness Consultation','Check-up',20,30,1,'vet'),
(7,'Basic Bathing','Bathing',10,30,0,'bathing'),
(8,'Nail Trim','Grooming',8,15,0,'grooming');

INSERT INTO service_resources (resource_id, name, resource_type, vet_id) VALUES
(1,'Dr. Minh Tran','vet',2),
(2,'Dr. Lan Nguyen','vet',3),
(3,'Dr. An Le','vet',5),
(4,'Bathing station 1','bathing',NULL),
(5,'Bathing station 2','bathing',NULL),
(6,'Grooming station 1','grooming',NULL),
(7,'Grooming station 2','grooming',NULL);

INSERT INTO clinic_settings (weekday, opens_at, closes_at, is_open) VALUES
(1,'08:00:00','17:00:00',1),
(2,'08:00:00','17:00:00',1),
(3,'08:00:00','17:00:00',1),
(4,'08:00:00','17:00:00',1),
(5,'08:00:00','17:00:00',1),
(6,'08:00:00','17:00:00',1),
(7,'08:00:00','17:00:00',0);

-- Vet hours: vets 2, 3 and 5 work 08:00 to 17:00, Monday to Saturday,
-- from 21 December 2026 to 6 March 2027 (198 rows).
INSERT INTO vet_schedules (vet_id, start_at, end_at)
WITH RECURSIVE days AS (
    SELECT DATE '2026-12-21' AS d
    UNION ALL
    SELECT d + INTERVAL 1 DAY FROM days WHERE d < '2027-03-06'
)
SELECT u.user_id, TIMESTAMP(days.d, '08:00:00'), TIMESTAMP(days.d, '17:00:00')
FROM users u
JOIN days
WHERE u.role = 'vet' AND WEEKDAY(days.d) <> 6
ORDER BY u.user_id, days.d;

-- Vet hours for the two November sample visits that needed a vet
INSERT INTO vet_schedules (vet_id, start_at, end_at) VALUES
(3,'2026-11-16 08:00:00','2026-11-16 17:00:00'),
(5,'2026-11-18 08:00:00','2026-11-18 17:00:00');

-- Visits 1 to 15 are in December. Visits 16 to 18 are in November, so the
-- monthly report has two months to compare. Visits 19 and 20 are in January.
INSERT INTO appointments (appt_id, customer_id, pet_id, preferred_vet_id, vet_id, start_at, end_at, status, customer_notes, created_at) VALUES
(1,4,1,2,2,'2026-12-21 09:00:00','2026-12-21 10:45:00','Completed','Demonstration booking','2026-12-20 09:00:00'),
(2,4,2,2,2,'2026-12-21 11:00:00','2026-12-21 11:15:00','Completed','Demonstration booking','2026-12-20 11:00:00'),
(3,4,3,NULL,NULL,'2026-12-21 13:00:00','2026-12-21 13:30:00','Completed','Demonstration booking','2026-12-20 13:00:00'),
(4,6,4,NULL,NULL,'2026-12-22 09:00:00','2026-12-22 10:00:00','Completed','Demonstration booking','2026-12-21 09:00:00'),
(5,6,5,2,2,'2026-12-22 11:00:00','2026-12-22 11:30:00','Completed','Demonstration booking','2026-12-21 11:00:00'),
(6,7,6,2,2,'2026-12-22 13:00:00','2026-12-22 13:30:00','Completed','Demonstration booking','2026-12-21 13:00:00'),
(7,7,7,NULL,NULL,'2026-12-23 09:00:00','2026-12-23 09:30:00','Cancelled','Demonstration booking','2026-12-22 09:00:00'),
(8,8,8,NULL,NULL,'2026-12-23 11:00:00','2026-12-23 12:00:00','No-show','Demonstration booking','2026-12-22 11:00:00'),
(9,9,9,2,2,'2026-12-23 13:00:00','2026-12-23 13:30:00','Completed','Demonstration booking','2026-12-22 13:00:00'),
(10,9,10,NULL,NULL,'2026-12-24 09:00:00','2026-12-24 09:30:00','Confirmed','Demonstration booking','2026-12-23 09:00:00'),
(11,4,1,NULL,NULL,'2026-12-24 11:00:00','2026-12-24 12:00:00','Pending','Demonstration booking','2026-12-23 11:00:00'),
(12,4,2,2,2,'2026-12-24 13:00:00','2026-12-24 13:30:00','Confirmed','Demonstration booking','2026-12-23 13:00:00'),
(13,4,3,NULL,NULL,'2026-12-25 09:00:00','2026-12-25 09:30:00','Pending','Demonstration booking','2026-12-24 09:00:00'),
(14,6,4,NULL,NULL,'2026-12-25 11:00:00','2026-12-25 12:00:00','Confirmed','Demonstration booking','2026-12-24 11:00:00'),
(15,6,5,2,NULL,'2026-12-25 13:00:00','2026-12-25 13:30:00','Pending','Demonstration booking','2026-12-24 13:00:00'),
(16,6,4,3,3,'2026-11-16 09:00:00','2026-11-16 10:00:00','Completed','Demonstration booking','2026-11-14 09:00:00'),
(17,9,10,NULL,5,'2026-11-18 10:00:00','2026-11-18 10:15:00','Completed','Demonstration booking','2026-11-16 10:00:00'),
(18,8,8,NULL,NULL,'2026-11-20 14:00:00','2026-11-20 14:15:00','Completed','Demonstration booking','2026-11-19 14:00:00'),
(19,7,6,3,3,'2027-01-05 09:00:00','2027-01-05 09:45:00','Confirmed','Demonstration booking','2026-12-28 09:00:00'),
(20,8,8,NULL,NULL,'2027-01-06 10:00:00','2027-01-06 11:00:00','Pending','Demonstration booking','2026-12-28 10:00:00');

INSERT INTO appointment_services (id, appt_id, service_id, service_name, unit_price, duration_minutes, requires_vet, resource_type, start_at, end_at, status, completed_by, completed_at, cancellation_reason, is_vaccination) VALUES
(1,1,1,'General Health Check-up',15,30,1,'vet','2026-12-21 09:00:00','2026-12-21 09:30:00','Completed',2,'2026-12-21 09:30:00',NULL,0),
(2,1,2,'Core Vaccination (5-in-1 / Rabies)',25,15,1,'vet','2026-12-21 09:30:00','2026-12-21 09:45:00','Completed',2,'2026-12-21 09:45:00',NULL,1),
(3,1,4,'Full Grooming & Nail Trim',22,60,0,'grooming','2026-12-21 09:45:00','2026-12-21 10:45:00','Completed',1,'2026-12-21 10:45:00',NULL,0),
(4,2,2,'Core Vaccination (5-in-1 / Rabies)',25,15,1,'vet','2026-12-21 11:00:00','2026-12-21 11:15:00','Completed',2,'2026-12-21 11:15:00',NULL,1),
(5,3,3,'Medicated Pet Bathing',12,30,0,'bathing','2026-12-21 13:00:00','2026-12-21 13:30:00','Completed',1,'2026-12-21 13:30:00',NULL,0),
(6,4,4,'Full Grooming & Nail Trim',22,60,0,'grooming','2026-12-22 09:00:00','2026-12-22 10:00:00','Completed',1,'2026-12-22 10:00:00',NULL,0),
(7,5,1,'General Health Check-up',15,30,1,'vet','2026-12-22 11:00:00','2026-12-22 11:30:00','Completed',2,'2026-12-22 11:30:00',NULL,0),
(8,6,1,'General Health Check-up',15,30,1,'vet','2026-12-22 13:00:00','2026-12-22 13:30:00','Completed',2,'2026-12-22 13:30:00',NULL,0),
(9,7,3,'Medicated Pet Bathing',12,30,0,'bathing','2026-12-23 09:00:00','2026-12-23 09:30:00','Cancelled',NULL,NULL,'Appointment cancelled',0),
(10,8,4,'Full Grooming & Nail Trim',22,60,0,'grooming','2026-12-23 11:00:00','2026-12-23 12:00:00','Cancelled',NULL,NULL,'Appointment no-show',0),
(11,9,1,'General Health Check-up',15,30,1,'vet','2026-12-23 13:00:00','2026-12-23 13:30:00','Completed',2,'2026-12-23 13:30:00',NULL,0),
(12,10,3,'Medicated Pet Bathing',12,30,0,'bathing','2026-12-24 09:00:00','2026-12-24 09:30:00','Pending',NULL,NULL,NULL,0),
(13,11,4,'Full Grooming & Nail Trim',22,60,0,'grooming','2026-12-24 11:00:00','2026-12-24 12:00:00','Pending',NULL,NULL,NULL,0),
(14,12,1,'General Health Check-up',15,30,1,'vet','2026-12-24 13:00:00','2026-12-24 13:30:00','Pending',NULL,NULL,NULL,0),
(15,13,3,'Medicated Pet Bathing',12,30,0,'bathing','2026-12-25 09:00:00','2026-12-25 09:30:00','Pending',NULL,NULL,NULL,0),
(16,14,4,'Full Grooming & Nail Trim',22,60,0,'grooming','2026-12-25 11:00:00','2026-12-25 12:00:00','Pending',NULL,NULL,NULL,0),
(17,15,1,'General Health Check-up',15,30,1,'vet','2026-12-25 13:00:00','2026-12-25 13:30:00','Pending',NULL,NULL,NULL,0),
(18,16,1,'General Health Check-up',15,30,1,'vet','2026-11-16 09:00:00','2026-11-16 09:30:00','Completed',3,'2026-11-16 09:30:00',NULL,0),
(19,16,7,'Basic Bathing',10,30,0,'bathing','2026-11-16 09:30:00','2026-11-16 10:00:00','Cancelled',NULL,NULL,'The pet was not well enough for a bath',0),
(20,17,2,'Core Vaccination (5-in-1 / Rabies)',25,15,1,'vet','2026-11-18 10:00:00','2026-11-18 10:15:00','Completed',5,'2026-11-18 10:15:00',NULL,1),
(21,18,8,'Nail Trim',8,15,0,'grooming','2026-11-20 14:00:00','2026-11-20 14:15:00','Completed',1,'2026-11-20 14:15:00',NULL,0),
(22,19,1,'General Health Check-up',15,30,1,'vet','2027-01-05 09:00:00','2027-01-05 09:30:00','Pending',NULL,NULL,NULL,0),
(23,19,2,'Core Vaccination (5-in-1 / Rabies)',25,15,1,'vet','2027-01-05 09:30:00','2027-01-05 09:45:00','Pending',NULL,NULL,NULL,1),
(24,20,4,'Full Grooming & Nail Trim',22,60,0,'grooming','2027-01-06 10:00:00','2027-01-06 11:00:00','Pending',NULL,NULL,NULL,0);

INSERT INTO resource_reservations (appointment_service_id, resource_id, start_at, end_at, released_at) VALUES
(1,1,'2026-12-21 09:00:00','2026-12-21 09:30:00','2026-12-21 10:45:00'),
(2,1,'2026-12-21 09:30:00','2026-12-21 09:45:00','2026-12-21 10:45:00'),
(3,6,'2026-12-21 09:45:00','2026-12-21 10:45:00','2026-12-21 10:45:00'),
(4,1,'2026-12-21 11:00:00','2026-12-21 11:15:00','2026-12-21 11:15:00'),
(5,4,'2026-12-21 13:00:00','2026-12-21 13:30:00','2026-12-21 13:30:00'),
(6,6,'2026-12-22 09:00:00','2026-12-22 10:00:00','2026-12-22 10:00:00'),
(7,1,'2026-12-22 11:00:00','2026-12-22 11:30:00','2026-12-22 11:30:00'),
(8,1,'2026-12-22 13:00:00','2026-12-22 13:30:00','2026-12-22 13:30:00'),
(9,4,'2026-12-23 09:00:00','2026-12-23 09:30:00','2026-12-23 09:30:00'),
(10,6,'2026-12-23 11:00:00','2026-12-23 12:00:00','2026-12-23 12:00:00'),
(11,1,'2026-12-23 13:00:00','2026-12-23 13:30:00','2026-12-23 13:30:00'),
(12,4,'2026-12-24 09:00:00','2026-12-24 09:30:00',NULL),
(13,6,'2026-12-24 11:00:00','2026-12-24 12:00:00',NULL),
(14,1,'2026-12-24 13:00:00','2026-12-24 13:30:00',NULL),
(15,4,'2026-12-25 09:00:00','2026-12-25 09:30:00',NULL),
(16,6,'2026-12-25 11:00:00','2026-12-25 12:00:00',NULL),
(17,1,'2026-12-25 13:00:00','2026-12-25 13:30:00',NULL),
(18,2,'2026-11-16 09:00:00','2026-11-16 09:30:00','2026-11-16 10:00:00'),
(19,4,'2026-11-16 09:30:00','2026-11-16 10:00:00','2026-11-16 09:30:00'),
(20,3,'2026-11-18 10:00:00','2026-11-18 10:15:00','2026-11-18 10:15:00'),
(21,6,'2026-11-20 14:00:00','2026-11-20 14:15:00','2026-11-20 14:15:00'),
(22,2,'2027-01-05 09:00:00','2027-01-05 09:30:00',NULL),
(23,2,'2027-01-05 09:30:00','2027-01-05 09:45:00',NULL),
(24,7,'2027-01-06 10:00:00','2027-01-06 11:00:00',NULL);

INSERT INTO appointment_status_history (appt_id, old_status, new_status, changed_by, changed_at) VALUES
(1,NULL,'Pending',4,'2026-12-20 09:00:00'),
(1,'Pending','Confirmed',1,'2026-12-21 07:00:00'),
(1,'Confirmed','Checked in',1,'2026-12-21 09:00:00'),
(1,'Checked in','In progress',1,'2026-12-21 09:00:00'),
(1,'In progress','Completed',1,'2026-12-21 10:45:00'),
(2,NULL,'Pending',4,'2026-12-20 11:00:00'),
(2,'Pending','Confirmed',1,'2026-12-21 09:00:00'),
(2,'Confirmed','Checked in',1,'2026-12-21 11:00:00'),
(2,'Checked in','In progress',1,'2026-12-21 11:00:00'),
(2,'In progress','Completed',1,'2026-12-21 11:15:00'),
(3,NULL,'Pending',4,'2026-12-20 13:00:00'),
(3,'Pending','Confirmed',1,'2026-12-21 11:00:00'),
(3,'Confirmed','Checked in',1,'2026-12-21 13:00:00'),
(3,'Checked in','In progress',1,'2026-12-21 13:00:00'),
(3,'In progress','Completed',1,'2026-12-21 13:30:00'),
(4,NULL,'Pending',6,'2026-12-21 09:00:00'),
(4,'Pending','Confirmed',1,'2026-12-22 07:00:00'),
(4,'Confirmed','Checked in',1,'2026-12-22 09:00:00'),
(4,'Checked in','In progress',1,'2026-12-22 09:00:00'),
(4,'In progress','Completed',1,'2026-12-22 10:00:00'),
(5,NULL,'Pending',6,'2026-12-21 11:00:00'),
(5,'Pending','Confirmed',1,'2026-12-22 09:00:00'),
(5,'Confirmed','Checked in',1,'2026-12-22 11:00:00'),
(5,'Checked in','In progress',1,'2026-12-22 11:00:00'),
(5,'In progress','Completed',1,'2026-12-22 11:30:00'),
(6,NULL,'Pending',7,'2026-12-21 13:00:00'),
(6,'Pending','Confirmed',1,'2026-12-22 11:00:00'),
(6,'Confirmed','Checked in',1,'2026-12-22 13:00:00'),
(6,'Checked in','In progress',1,'2026-12-22 13:00:00'),
(6,'In progress','Completed',1,'2026-12-22 13:30:00'),
(7,NULL,'Pending',7,'2026-12-22 09:00:00'),
(7,'Pending','Cancelled',1,'2026-12-23 07:00:00'),
(8,NULL,'Pending',8,'2026-12-22 11:00:00'),
(8,'Pending','Confirmed',1,'2026-12-23 09:00:00'),
(8,'Confirmed','No-show',1,'2026-12-23 12:00:00'),
(9,NULL,'Pending',9,'2026-12-22 13:00:00'),
(9,'Pending','Confirmed',1,'2026-12-23 11:00:00'),
(9,'Confirmed','Checked in',1,'2026-12-23 13:00:00'),
(9,'Checked in','In progress',1,'2026-12-23 13:00:00'),
(9,'In progress','Completed',1,'2026-12-23 13:30:00'),
(10,NULL,'Pending',9,'2026-12-23 09:00:00'),
(10,'Pending','Confirmed',1,'2026-12-24 07:00:00'),
(11,NULL,'Pending',4,'2026-12-23 11:00:00'),
(12,NULL,'Pending',4,'2026-12-23 13:00:00'),
(12,'Pending','Confirmed',1,'2026-12-24 11:00:00'),
(13,NULL,'Pending',4,'2026-12-24 09:00:00'),
(14,NULL,'Pending',6,'2026-12-24 11:00:00'),
(14,'Pending','Confirmed',1,'2026-12-25 09:00:00'),
(15,NULL,'Pending',6,'2026-12-24 13:00:00'),
(16,NULL,'Pending',6,'2026-11-14 09:00:00'),
(16,'Pending','Confirmed',1,'2026-11-15 08:00:00'),
(16,'Confirmed','Checked in',1,'2026-11-16 09:00:00'),
(16,'Checked in','In progress',1,'2026-11-16 09:00:00'),
(16,'In progress','Completed',1,'2026-11-16 10:00:00'),
(17,NULL,'Pending',9,'2026-11-16 10:00:00'),
(17,'Pending','Confirmed',1,'2026-11-17 08:00:00'),
(17,'Confirmed','Checked in',1,'2026-11-18 10:00:00'),
(17,'Checked in','In progress',1,'2026-11-18 10:00:00'),
(17,'In progress','Completed',1,'2026-11-18 10:15:00'),
(18,NULL,'Pending',8,'2026-11-19 14:00:00'),
(18,'Pending','Confirmed',1,'2026-11-20 08:00:00'),
(18,'Confirmed','Checked in',1,'2026-11-20 14:00:00'),
(18,'Checked in','In progress',1,'2026-11-20 14:00:00'),
(18,'In progress','Completed',1,'2026-11-20 14:15:00'),
(19,NULL,'Pending',7,'2026-12-28 09:00:00'),
(19,'Pending','Confirmed',1,'2026-12-28 11:00:00'),
(20,NULL,'Pending',8,'2026-12-28 10:00:00');

INSERT INTO medical_records (record_id, appt_id, vet_id, exam_date, weight_kg, temperature_c, heart_rate, respiratory_rate, symptoms, diagnosis, treatment, finalised_at) VALUES
(1,1,2,'2026-12-21',18.5,38.6,95,22,'None. Yearly check-up.','Healthy','Vaccine given. No other treatment.','2026-12-21 10:45:00'),
(2,2,2,'2026-12-21',4.2,38.5,170,26,'None. Visit for a vaccine.','Healthy','Vaccine given. No other treatment.','2026-12-21 11:15:00'),
(3,5,2,'2026-12-22',4,39.2,190,30,'Sneezing and watery eyes','Mild cold','Eye drops and rest','2026-12-22 11:30:00'),
(4,6,2,'2026-12-22',28,38.7,90,20,'Scratching the left ear','Mild ear infection','Ear cleaned. Ear drops given.','2026-12-22 13:30:00'),
(5,9,2,'2026-12-23',12,38.5,100,24,'None. Yearly check-up.','Healthy','No treatment needed','2026-12-23 13:30:00'),
(6,16,3,'2026-11-16',6,38.8,110,24,'Eating less than usual','Mild stomach upset','Light food for three days','2026-11-16 10:00:00'),
(7,17,5,'2026-11-18',3.5,38.4,175,28,'None. Visit for a vaccine.','Healthy','Vaccine given. No other treatment.','2026-11-18 10:15:00');

-- The medicine names and amounts are only examples, not medical advice.
INSERT INTO prescriptions (record_id, medication_name, dosage, frequency, duration, instructions) VALUES
(3,'Demo eye drops','1 drop in each eye','Twice a day','7 days','Clean the eyes first'),
(4,'Demo ear drops','3 drops in the left ear','Once a day','10 days',NULL),
(6,'Demo stomach tablet','1 tablet','Once a day','3 days','Give with food');

INSERT INTO vaccinations (record_id, vaccine_name, administered_at, next_due_date, appointment_service_id) VALUES
(1,'Demo vaccine','2026-12-21','2027-12-21',2),
(2,'Demo vaccine','2026-12-21','2027-12-21',4),
(7,'Demo vaccine','2026-11-18','2027-01-13',20);

INSERT INTO medical_record_amendments (record_id, amended_by, reason, amendment_text, created_at) VALUES
(4,2,'One detail was missing','The right ear was also checked and is healthy.','2026-12-23 09:00:00');

INSERT INTO invoices (invoice_id, appt_id, admin_id, total_amount, payment_status, issued_at) VALUES
(1,1,1,62,'Unpaid','2026-12-21 10:45:00'),
(2,2,1,25,'Paid','2026-12-21 11:15:00'),
(3,3,1,12,'Unpaid','2026-12-21 13:30:00'),
(4,4,1,22,'Paid','2026-12-22 10:00:00'),
(5,5,1,15,'Unpaid','2026-12-22 11:30:00'),
(6,6,1,15,'Paid','2026-12-22 13:30:00'),
(7,9,1,15,'Unpaid','2026-12-23 13:30:00'),
(8,16,1,15,'Paid','2026-11-16 10:00:00'),
(9,17,1,25,'Paid','2026-11-18 10:15:00'),
(10,18,1,8,'Void','2026-11-20 14:15:00');

INSERT INTO invoice_items (invoice_id, appt_id, appointment_service_id, description, unit_price) VALUES
(1,1,1,'General Health Check-up',15),
(1,1,2,'Core Vaccination (5-in-1 / Rabies)',25),
(1,1,3,'Full Grooming & Nail Trim',22),
(2,2,4,'Core Vaccination (5-in-1 / Rabies)',25),
(3,3,5,'Medicated Pet Bathing',12),
(4,4,6,'Full Grooming & Nail Trim',22),
(5,5,7,'General Health Check-up',15),
(6,6,8,'General Health Check-up',15),
(7,9,11,'General Health Check-up',15),
(8,16,18,'General Health Check-up',15),
(9,17,20,'Core Vaccination (5-in-1 / Rabies)',25),
(10,18,21,'Nail Trim',8);

INSERT INTO payments (invoice_id, recorded_by, amount, method, reference_no, paid_at) VALUES
(2,1,25,'Cash',NULL,'2026-12-21 11:15:00'),
(4,1,22,'Cash',NULL,'2026-12-22 10:00:00'),
(6,1,15,'Cash',NULL,'2026-12-22 13:30:00'),
(8,1,15,'Bank Transfer','DEMO-0001','2026-11-16 10:05:00'),
(9,1,25,'Cash',NULL,'2026-11-18 10:20:00');

INSERT INTO audit_logs (actor_id, action, entity_type, entity_id, details, created_at) VALUES
(1,'VOID_INVOICE','invoices',10,'Sample action: invoice marked Void','2026-11-20 14:30:00');

COMMIT;

-- ------------------------------------------------------------
-- PART 4. Triggers and procedures (rules that keys cannot check)
-- A trigger runs by itself before a row is added, changed or deleted.
-- If a rule is broken, it refuses the change and gives an error message.
-- These are the same 17 triggers and 2 procedures as in the repository.
-- ------------------------------------------------------------
DELIMITER //

-- cl08_insert: A new booked service must be marked correctly as vaccination or not.
CREATE TRIGGER cl08_insert
BEFORE INSERT ON appointment_services FOR EACH ROW
BEGIN
    DECLARE expected_flag TINYINT DEFAULT NULL;
    SELECT (category = 'Vaccination') INTO expected_flag
      FROM services WHERE service_id = NEW.service_id LOCK IN SHARE MODE;
    IF expected_flag IS NULL OR NOT (NEW.is_vaccination <=> expected_flag)
       OR (NEW.is_vaccination = 1 AND NEW.requires_vet <> 1) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'CL08 invalid booking snapshot';
    END IF;
END//

-- cl08_update: The saved name, price and duration, and a completed service, cannot change (rule 6).
CREATE TRIGGER cl08_update
BEFORE UPDATE ON appointment_services FOR EACH ROW
BEGIN
    IF OLD.id <> NEW.id OR OLD.appt_id <> NEW.appt_id OR OLD.service_id <> NEW.service_id
       OR OLD.requires_vet <> NEW.requires_vet OR OLD.resource_type <> NEW.resource_type
       OR OLD.unit_price <> NEW.unit_price OR OLD.duration_minutes <> NEW.duration_minutes
       OR BINARY OLD.service_name <> BINARY NEW.service_name
       OR (OLD.status = 'Completed' AND (NEW.status <> 'Completed'
           OR NOT (OLD.completed_by <=> NEW.completed_by) OR NOT (OLD.completed_at <=> NEW.completed_at))) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'CL08 immutable service identity';
    END IF;
    IF NOT (OLD.is_vaccination <=> NEW.is_vaccination) THEN
        IF OLD.is_vaccination IS NOT NULL THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'CL08 immutable classification';
        END IF;
        IF BINARY USER() NOT IN ('pc_cl08_review_1@localhost','pc_cl08_review_1@127.0.0.1')
           OR NOT EXISTS (
               SELECT 1 FROM audit_logs WHERE entity_type = 'appointment_services'
               AND entity_id = OLD.id AND actor_id = 1 AND action = 'CL10_RESOLVE'
               AND JSON_VALUE(details, '$.classification') = NEW.is_vaccination
               AND CHAR_LENGTH(TRIM(JSON_VALUE(details, '$.evidence'))) > 0
               AND CHAR_LENGTH(TRIM(JSON_VALUE(details, '$.reason'))) > 0
           ) THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'CL10 controlled review required';
        END IF;
    END IF;
END//

-- cl10_resolve: Only for old bookings from before the vaccination mark. Not needed in a new database.
CREATE PROCEDURE cl10_resolve(
    IN p_id INT UNSIGNED, IN p_value TINYINT UNSIGNED, IN p_evidence TEXT, IN p_reason TEXT
)
SQL SECURITY DEFINER
MODIFIES SQL DATA
BEGIN
    DECLARE actor INT UNSIGNED DEFAULT NULL;
    DECLARE pending_id INT UNSIGNED DEFAULT NULL;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;
    IF @@in_transaction <> 1 OR BINARY USER() NOT IN
       ('pc_cl08_review_1@localhost','pc_cl08_review_1@127.0.0.1') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'CL10 authenticated review transaction required';
    END IF;
    IF p_value IS NULL OR p_value NOT IN (0,1)
       OR COALESCE(p_evidence,'') NOT REGEXP '[[:alnum:]]'
       OR COALESCE(p_reason,'') NOT REGEXP '[[:alnum:]]' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'CL10 evidence and reason required';
    END IF;
    SELECT user_id INTO actor FROM users
        WHERE user_id = 1 AND role = 'admin' AND status = 'active' LOCK IN SHARE MODE;
    IF actor IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'CL10 inactive reviewer';
    END IF;
    SELECT id INTO pending_id FROM appointment_services WHERE id = p_id
        AND is_vaccination IS NULL AND (p_value = 0 OR requires_vet = 1) FOR UPDATE;
    IF pending_id IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'CL10 not unresolved';
    END IF;
    INSERT INTO audit_logs(actor_id,action,entity_type,entity_id,details)
    VALUES (actor,'CL10_RESOLVE','appointment_services',p_id,
            JSON_OBJECT('classification',p_value,'evidence',p_evidence,'reason',p_reason,'login',USER()));
    UPDATE appointment_services SET is_vaccination = p_value
        WHERE id = p_id AND is_vaccination IS NULL;
    IF ROW_COUNT() <> 1 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'CL10 stale resolution';
    END IF;
END//

-- cl09_validate: Helper: checks that a vaccine belongs to a completed vaccination service of the same visit.
CREATE PROCEDURE cl09_validate(IN p_record INT UNSIGNED, IN p_item INT UNSIGNED)
SQL SECURITY DEFINER
READS SQL DATA
BEGIN
    DECLARE matched INT UNSIGNED DEFAULT NULL;
    SELECT s.id INTO matched
      FROM appointment_services s JOIN medical_records m ON m.appt_id = s.appt_id
      WHERE s.id = p_item AND m.record_id = p_record AND m.finalised_at IS NULL
        AND s.status = 'Completed' AND s.requires_vet = 1 AND s.is_vaccination = 1
        AND s.completed_by = m.vet_id LOCK IN SHARE MODE;
    IF matched IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'CL09 invalid vaccination service or record';
    END IF;
END//

-- cl09_insert: Uses the helper when a vaccine is added.
CREATE TRIGGER cl09_insert
BEFORE INSERT ON vaccinations FOR EACH ROW
BEGIN
    CALL cl09_validate(NEW.record_id, NEW.appointment_service_id);
END//

-- cl09_update: Uses the helper when a vaccine is changed.
CREATE TRIGGER cl09_update
BEFORE UPDATE ON vaccinations FOR EACH ROW
BEGIN
    IF OLD.record_id <> NEW.record_id OR OLD.appointment_service_id IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'CL09 protected vaccination history';
    END IF;
    CALL cl09_validate(NEW.record_id, NEW.appointment_service_id);
END//

-- cl09_delete: Uses the helper when a vaccine is deleted.
CREATE TRIGGER cl09_delete
BEFORE DELETE ON vaccinations FOR EACH ROW
BEGIN
    CALL cl09_validate(OLD.record_id, OLD.appointment_service_id);
END//

-- cl09_record: A finalised medical record cannot be changed (rule 9).
CREATE TRIGGER cl09_record
BEFORE UPDATE ON medical_records FOR EACH ROW
BEGIN
    IF NEW.appt_id <> OLD.appt_id OR NEW.vet_id <> OLD.vet_id
        OR NEW.record_id <> OLD.record_id OR OLD.finalised_at IS NOT NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'CL09 protected medical record';
    END IF;
END//

-- pc_record_insert: Only the assigned vet can start a record, while the visit is In progress.
CREATE TRIGGER pc_record_insert
BEFORE INSERT ON medical_records FOR EACH ROW
BEGIN
    IF NEW.finalised_at IS NOT NULL OR NOT EXISTS (
        SELECT 1 FROM appointments a JOIN users u ON u.user_id=a.vet_id
        WHERE a.appt_id=NEW.appt_id AND a.status='In progress' AND a.vet_id=NEW.vet_id
          AND u.status='active' AND u.role='vet' LOCK IN SHARE MODE
    ) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Draft requires assigned veterinarian';
    END IF;
END//

-- pc_record_update: A record can be finalised only when the medical services and vaccines are complete.
CREATE TRIGGER pc_record_update
BEFORE UPDATE ON medical_records FOR EACH ROW
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM appointments a JOIN users u ON u.user_id=a.vet_id
        WHERE a.appt_id=OLD.appt_id AND a.status='In progress' AND a.vet_id=OLD.vet_id
          AND u.status='active' AND u.role='vet' LOCK IN SHARE MODE
    ) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Inactive clinical visit';
    END IF;
    IF NEW.finalised_at IS NOT NULL AND (
        NEW.diagnosis NOT REGEXP '[^[:space:]]' OR NEW.treatment NOT REGEXP '[^[:space:]]'
        OR NOT EXISTS (SELECT 1 FROM appointment_services s WHERE s.appt_id=OLD.appt_id
            AND s.requires_vet=1 AND s.status='Completed' LOCK IN SHARE MODE)
        OR EXISTS (SELECT 1 FROM appointment_services s WHERE s.appt_id=OLD.appt_id
            AND s.requires_vet=1 AND s.status<>'Cancelled' AND (
                s.status<>'Completed' OR NOT (s.completed_by <=> OLD.vet_id) OR s.is_vaccination IS NULL
                OR (s.is_vaccination=1 AND NOT EXISTS (SELECT 1 FROM vaccinations v
                    WHERE v.record_id=OLD.record_id AND v.appointment_service_id=s.id LOCK IN SHARE MODE))
            ) LOCK IN SHARE MODE)
        OR EXISTS (SELECT 1 FROM vaccinations v LEFT JOIN appointment_services s ON s.id=v.appointment_service_id
            WHERE v.record_id=OLD.record_id AND (s.id IS NULL OR s.appt_id<>OLD.appt_id
              OR NOT (s.is_vaccination <=> 1) OR s.status<>'Completed'
              OR v.vaccine_name NOT REGEXP '[^[:space:]]' OR v.administered_at>CURRENT_DATE
              OR v.administered_at<'1000-01-01' OR v.next_due_date<=v.administered_at) LOCK IN SHARE MODE)
    ) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Incomplete clinical documentation';
    END IF;
END//

-- pc_visit_update: A closed visit cannot change. A visit is completed only when its services and record are done.
CREATE TRIGGER pc_visit_update
BEFORE UPDATE ON appointments FOR EACH ROW
BEGIN
    IF OLD.status IN ('Cancelled','No-show','Completed')
        OR (OLD.status IN ('Checked in','In progress') AND NOT (OLD.vet_id <=> NEW.vet_id))
        OR (NEW.status='Completed' AND (OLD.status<>'In progress'
            OR NOT EXISTS (SELECT 1 FROM appointment_services WHERE appt_id=OLD.appt_id
                AND status='Completed' LOCK IN SHARE MODE)
            OR EXISTS (SELECT 1 FROM appointment_services s WHERE s.appt_id=OLD.appt_id
                AND s.status<>'Cancelled' AND (s.status<>'Completed'
                    OR (s.requires_vet=1 AND (s.is_vaccination IS NULL OR NOT (s.completed_by <=> NEW.vet_id)
                        OR NOT EXISTS (SELECT 1 FROM medical_records m WHERE m.appt_id=OLD.appt_id
                            AND m.vet_id=NEW.vet_id AND m.finalised_at IS NOT NULL
                            AND (s.is_vaccination=0 OR EXISTS (SELECT 1 FROM vaccinations v
                                WHERE v.record_id=m.record_id AND v.appointment_service_id=s.id LOCK IN SHARE MODE))
                            LOCK IN SHARE MODE)))) LOCK IN SHARE MODE))) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Visit closure rejected';
    END IF;
END//

-- pc_service_insert: A service can be added only to a Pending visit, and must be an active service.
CREATE TRIGGER pc_service_insert
BEFORE INSERT ON appointment_services FOR EACH ROW
BEGIN
    IF NEW.status<>'Pending' OR NOT EXISTS (SELECT 1 FROM appointments
        WHERE appt_id=NEW.appt_id AND status='Pending' LOCK IN SHARE MODE)
        OR NOT EXISTS (SELECT 1 FROM services WHERE service_id=NEW.service_id
            AND requires_vet=NEW.requires_vet AND resource_type=NEW.resource_type AND is_active=1
            LOCK IN SHARE MODE) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid booked service';
    END IF;
END//

-- pc_service_update: A vet completes medical services. An administrator completes the others (V7, A6).
CREATE TRIGGER pc_service_update
BEFORE UPDATE ON appointment_services FOR EACH ROW
BEGIN
    IF NEW.status<>OLD.status THEN
        IF OLD.status IN ('Completed','Cancelled') OR NEW.status='Pending'
            OR (NEW.status='Cancelled' AND COALESCE(NEW.cancellation_reason,'') NOT REGEXP '[[:alpha:]].*[[:alpha:]]')
            OR (NEW.status='Completed' AND (OLD.status<>'In progress' OR NEW.completed_at IS NULL
                OR NOT EXISTS (SELECT 1 FROM users u JOIN appointments a ON a.appt_id=OLD.appt_id
                    WHERE u.user_id=NEW.completed_by AND u.status='active'
                    AND ((OLD.requires_vet=1 AND u.role='vet' AND u.user_id=a.vet_id)
                        OR (OLD.requires_vet=0 AND u.role='admin')) LOCK IN SHARE MODE)))
            OR NOT EXISTS (SELECT 1 FROM appointments WHERE appt_id=OLD.appt_id
                AND (status='In progress' OR (NEW.status='Cancelled' AND status IN
                    ('Pending','Confirmed','Cancelled','No-show'))) LOCK IN SHARE MODE) THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid service transition';
        END IF;
    END IF;
END//

-- pc_rx_insert: Medicines can be added only while the record is not finalised.
CREATE TRIGGER pc_rx_insert
BEFORE INSERT ON prescriptions FOR EACH ROW
BEGIN
    IF NEW.medication_name NOT REGEXP '[^[:space:]]' OR NEW.dosage NOT REGEXP '[^[:space:]]' OR NEW.frequency NOT REGEXP '[^[:space:]]' OR NEW.duration NOT REGEXP '[^[:space:]]' OR NOT EXISTS (SELECT 1 FROM medical_records m JOIN appointments a ON a.appt_id=m.appt_id
        JOIN users u ON u.user_id=m.vet_id WHERE m.record_id=NEW.record_id AND m.finalised_at IS NULL
        AND a.status='In progress' AND a.vet_id=m.vet_id AND u.role='vet' AND u.status='active'
        LOCK IN SHARE MODE) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Clinical documentation rejected';
    END IF;
END//

-- pc_rx_update: Medicines can be changed only while the record is not finalised.
CREATE TRIGGER pc_rx_update
BEFORE UPDATE ON prescriptions FOR EACH ROW
BEGIN
    IF NEW.record_id<>OLD.record_id OR NEW.medication_name NOT REGEXP '[^[:space:]]' OR NEW.dosage NOT REGEXP '[^[:space:]]' OR NEW.frequency NOT REGEXP '[^[:space:]]' OR NEW.duration NOT REGEXP '[^[:space:]]' OR NOT EXISTS (SELECT 1 FROM medical_records m JOIN appointments a ON a.appt_id=m.appt_id
        JOIN users u ON u.user_id=m.vet_id WHERE m.record_id=NEW.record_id AND m.finalised_at IS NULL
        AND a.status='In progress' AND a.vet_id=m.vet_id AND u.role='vet' AND u.status='active'
        LOCK IN SHARE MODE) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Clinical documentation rejected';
    END IF;
END//

-- pc_rx_delete: Medicines can be deleted only while the record is not finalised.
CREATE TRIGGER pc_rx_delete
BEFORE DELETE ON prescriptions FOR EACH ROW
BEGIN
    IF NOT EXISTS (SELECT 1 FROM medical_records m JOIN appointments a ON a.appt_id=m.appt_id
        JOIN users u ON u.user_id=m.vet_id WHERE m.record_id=OLD.record_id AND m.finalised_at IS NULL
        AND a.status='In progress' AND a.vet_id=m.vet_id AND u.role='vet' AND u.status='active'
        LOCK IN SHARE MODE) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Clinical documentation rejected';
    END IF;
END//

-- pc_dose_insert: Vaccines can be added only while the record is not finalised.
CREATE TRIGGER pc_dose_insert
BEFORE INSERT ON vaccinations FOR EACH ROW
BEGIN
    IF NEW.vaccine_name NOT REGEXP '[^[:space:]]' OR NEW.administered_at>CURRENT_DATE OR NEW.administered_at<'1000-01-01' OR NEW.next_due_date<=NEW.administered_at OR NOT EXISTS (SELECT 1 FROM medical_records m JOIN appointments a ON a.appt_id=m.appt_id
        JOIN users u ON u.user_id=m.vet_id WHERE m.record_id=NEW.record_id AND m.finalised_at IS NULL
        AND a.status='In progress' AND a.vet_id=m.vet_id AND u.role='vet' AND u.status='active'
        LOCK IN SHARE MODE) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Clinical documentation rejected';
    END IF;
END//

-- pc_dose_update: Vaccines can be changed only while the record is not finalised.
CREATE TRIGGER pc_dose_update
BEFORE UPDATE ON vaccinations FOR EACH ROW
BEGIN
    IF NEW.record_id<>OLD.record_id OR NEW.vaccine_name NOT REGEXP '[^[:space:]]' OR NEW.administered_at>CURRENT_DATE OR NEW.administered_at<'1000-01-01' OR NEW.next_due_date<=NEW.administered_at OR NOT EXISTS (SELECT 1 FROM medical_records m JOIN appointments a ON a.appt_id=m.appt_id
        JOIN users u ON u.user_id=m.vet_id WHERE m.record_id=NEW.record_id AND m.finalised_at IS NULL
        AND a.status='In progress' AND a.vet_id=m.vet_id AND u.role='vet' AND u.status='active'
        LOCK IN SHARE MODE) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Clinical documentation rejected';
    END IF;
END//

-- pc_dose_delete: Vaccines can be deleted only while the record is not finalised.
CREATE TRIGGER pc_dose_delete
BEFORE DELETE ON vaccinations FOR EACH ROW
BEGIN
    IF NOT EXISTS (SELECT 1 FROM medical_records m JOIN appointments a ON a.appt_id=m.appt_id
        JOIN users u ON u.user_id=m.vet_id WHERE m.record_id=OLD.record_id AND m.finalised_at IS NULL
        AND a.status='In progress' AND a.vet_id=m.vet_id AND u.role='vet' AND u.status='active'
        LOCK IN SHARE MODE) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Clinical documentation rejected';
    END IF;
END//

DELIMITER ;

-- ------------------------------------------------------------
-- PART 5. Show the result
-- Expected: 18 tables, 17 triggers, 9 users, 10 pets, 20 appointments.
-- ------------------------------------------------------------
SELECT
    (SELECT COUNT(*) FROM information_schema.tables
      WHERE table_schema = DATABASE() AND table_type = 'BASE TABLE') AS tables_made,
    (SELECT COUNT(*) FROM information_schema.triggers
      WHERE trigger_schema = DATABASE()) AS triggers_made,
    (SELECT COUNT(*) FROM users) AS users,
    (SELECT COUNT(*) FROM pets) AS pets,
    (SELECT COUNT(*) FROM appointments) AS appointments;
