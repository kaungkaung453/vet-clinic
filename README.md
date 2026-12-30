# Veterinary Clinic & Pet Care Website

Graduation project (Topic #11) by **Kaung Sithu**, **Thiha Thu**, and **Yan Naing Win**.

## Tech Stack
- PHP 8.2 (PDO)
- MariaDB 10.4
- Bootstrap 5

## Local Setup (XAMPP)
1. Clone this repository into `C:\xampp\htdocs\vet-clinic`.
2. Start **Apache** and **MySQL** in the XAMPP Control Panel.
3. Open `http://localhost/phpmyadmin`, and import `database/schema_v2.sql`, then `database/seed_v2.sql`. They make the `pawcare_v2` database that the website uses.
4. Check database credentials in `config/db.php` if your MySQL user/password differs from default XAMPP settings.
5. Open `http://localhost/vet-clinic/public/login.php`.

## Demo Accounts
- **Admin:** `admin@vetclinic.local` / `password`
- **Vet:** `vet1@vetclinic.local` / `password`
- **Customer:** `customer@vetclinic.local` / `password`

## Documents
The Week 3 design documents are in [docs/week-3](docs/week-3).
