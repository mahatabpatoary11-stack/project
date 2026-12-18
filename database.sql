-- =====================================================================
-- DineResort OS — Industrial Level Database Schema (MySQL 8)
-- Restaurant & Resort Operating System
-- By Mahatab · Ali Ishraq Patoary (Department of Computer)
--
-- Import:  mysql -u root -p < database.sql
-- =====================================================================

CREATE DATABASE IF NOT EXISTS dineresort_os
  CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE dineresort_os;

SET FOREIGN_KEY_CHECKS = 0;

-- ---------------------------------------------------------------------
-- 1. USERS & ROLES (Admin / Receptionist / Waiter / Customer)
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS roles (
  id          INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  name        VARCHAR(50)  NOT NULL UNIQUE,          -- admin, receptionist, waiter, customer
  description VARCHAR(255) NULL,
  created_at  TIMESTAMP DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS users (
  id            BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  role_id       INT UNSIGNED NOT NULL,
  name          VARCHAR(120) NOT NULL,
  username      VARCHAR(60)  NOT NULL UNIQUE,
  email         VARCHAR(160) NULL UNIQUE,
  phone         VARCHAR(30)  NULL,
  password_hash VARCHAR(255) NOT NULL,               -- SHA-256 / bcrypt hash
  status        ENUM('Active','Inactive','Blocked') DEFAULT 'Active',
  last_login_at TIMESTAMP NULL,
  created_at    TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at    TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  CONSTRAINT fk_users_role FOREIGN KEY (role_id) REFERENCES roles(id)
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- 2. RESTAURANTS & MENU
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS restaurants (
  id          BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  name        VARCHAR(160) NOT NULL,
  cuisine     VARCHAR(100) NULL,                     -- Bengali, Chinese, Continental...
  location    VARCHAR(255) NULL,
  phone       VARCHAR(30)  NULL,
  rating      DECIMAL(2,1) DEFAULT 0.0,
  image_url   VARCHAR(500) NULL,
  status      ENUM('Open','Closed') DEFAULT 'Open',
  created_at  TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at  TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS menu_categories (
  id            INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  restaurant_id BIGINT UNSIGNED NULL,
  name          VARCHAR(80) NOT NULL,                -- Starter, Main Course, Dessert, Beverage
  sort_order    INT DEFAULT 0,
  CONSTRAINT fk_categories_restaurant FOREIGN KEY (restaurant_id)
    REFERENCES restaurants(id) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS menu_items (
  id            BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  restaurant_id BIGINT UNSIGNED NOT NULL,
  category_id   INT UNSIGNED NULL,
  name          VARCHAR(160) NOT NULL,
  description   TEXT NULL,
  price         DECIMAL(10,2) NOT NULL,
  image_url     VARCHAR(500) NULL,
  is_popular    TINYINT(1) DEFAULT 0,
  status        ENUM('Available','Sold Out') DEFAULT 'Available',
  created_at    TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at    TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  CONSTRAINT fk_menu_restaurant FOREIGN KEY (restaurant_id)
    REFERENCES restaurants(id) ON DELETE CASCADE,
  CONSTRAINT fk_menu_category FOREIGN KEY (category_id)
    REFERENCES menu_categories(id) ON DELETE SET NULL,
  INDEX idx_menu_restaurant (restaurant_id),
  INDEX idx_menu_status (status)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS dining_tables (
  id            BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  restaurant_id BIGINT UNSIGNED NULL,
  table_number  VARCHAR(20) NOT NULL,
  seats         INT NOT NULL DEFAULT 4,
  location      VARCHAR(80) NULL,                    -- Indoor, Poolside, Garden
  status        ENUM('Available','Occupied','Reserved') DEFAULT 'Available',
  CONSTRAINT fk_tables_restaurant FOREIGN KEY (restaurant_id)
    REFERENCES restaurants(id) ON DELETE SET NULL
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- 3. CUSTOMERS
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS customers (
  id         BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  user_id    BIGINT UNSIGNED NULL,
  name       VARCHAR(120) NOT NULL,
  phone      VARCHAR(30)  NOT NULL,
  email      VARCHAR(160) NULL,
  address    VARCHAR(255) NULL,
  visits     INT DEFAULT 0,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_customers_user FOREIGN KEY (user_id)
    REFERENCES users(id) ON DELETE SET NULL,
  INDEX idx_customers_phone (phone)
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- 4. ORDERS (POS / Online) & KITCHEN
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS orders (
  id              BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  order_code      VARCHAR(30) NOT NULL UNIQUE,       -- e.g. ORD-20261218-001
  restaurant_id   BIGINT UNSIGNED NULL,
  table_id        BIGINT UNSIGNED NULL,
  customer_id     BIGINT UNSIGNED NULL,
  order_type      ENUM('Dine-in','Takeaway','Delivery','Room Service') DEFAULT 'Dine-in',
  subtotal        DECIMAL(10,2) NOT NULL DEFAULT 0,
  discount        DECIMAL(10,2) NOT NULL DEFAULT 0,
  service_charge  DECIMAL(10,2) NOT NULL DEFAULT 0,
  total           DECIMAL(10,2) NOT NULL DEFAULT 0,
  status          ENUM('Pending','Preparing','Ready','Served','Paid','Cancelled')
                  DEFAULT 'Pending',
  created_by      BIGINT UNSIGNED NULL,              -- staff user id
  created_at      TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at      TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  CONSTRAINT fk_orders_restaurant FOREIGN KEY (restaurant_id)
    REFERENCES restaurants(id) ON DELETE SET NULL,
  CONSTRAINT fk_orders_table FOREIGN KEY (table_id)
    REFERENCES dining_tables(id) ON DELETE SET NULL,
  CONSTRAINT fk_orders_customer FOREIGN KEY (customer_id)
    REFERENCES customers(id) ON DELETE SET NULL,
  INDEX idx_orders_status (status),
  INDEX idx_orders_created (created_at)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS order_items (
  id           BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  order_id     BIGINT UNSIGNED NOT NULL,
  menu_item_id BIGINT UNSIGNED NULL,
  item_name    VARCHAR(160) NOT NULL,
  unit_price   DECIMAL(10,2) NOT NULL,
  quantity     INT NOT NULL DEFAULT 1,
  line_total   DECIMAL(10,2) NOT NULL,
  CONSTRAINT fk_order_items_order FOREIGN KEY (order_id)
    REFERENCES orders(id) ON DELETE CASCADE,
  CONSTRAINT fk_order_items_menu FOREIGN KEY (menu_item_id)
    REFERENCES menu_items(id) ON DELETE SET NULL
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- 5. RESORTS, ROOMS & BOOKINGS
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS resorts (
  id           BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  name         VARCHAR(160) NOT NULL,
  location     VARCHAR(255) NULL,
  description  TEXT NULL,
  rating       DECIMAL(2,1) DEFAULT 0.0,
  image_url    VARCHAR(500) NULL,
  status       ENUM('Open','Closed') DEFAULT 'Open',
  created_at   TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at   TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS rooms (
  id            BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  resort_id     BIGINT UNSIGNED NULL,
  room_number   VARCHAR(20) NOT NULL,
  room_type     VARCHAR(100) NOT NULL,               -- Deluxe King, Family Suite...
  price_per_night DECIMAL(10,2) NOT NULL,
  capacity      INT NOT NULL DEFAULT 2,
  status        ENUM('Available','Occupied','Maintenance') DEFAULT 'Available',
  CONSTRAINT fk_rooms_resort FOREIGN KEY (resort_id)
    REFERENCES resorts(id) ON DELETE SET NULL,
  INDEX idx_rooms_status (status)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS bookings (
  id            BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  booking_code  VARCHAR(30) NOT NULL UNIQUE,         -- e.g. BKG-20261218-001
  resort_id     BIGINT UNSIGNED NULL,
  room_id       BIGINT UNSIGNED NULL,
  customer_id   BIGINT UNSIGNED NULL,
  guest_name    VARCHAR(120) NOT NULL,
  guest_phone   VARCHAR(30)  NOT NULL,
  guest_email   VARCHAR(160) NULL,
  check_in      DATE NOT NULL,
  check_out     DATE NOT NULL,
  nights        INT NOT NULL,                        -- required days selected by user
  guests        INT NOT NULL DEFAULT 1,
  price_per_night DECIMAL(10,2) NOT NULL,
  total_amount  DECIMAL(10,2) NOT NULL,
  status        ENUM('Pending Payment','Pending Verification','Confirmed',
                     'Checked-in','Checked-out','Cancelled','Rejected')
                DEFAULT 'Pending Payment',
  approved_by   BIGINT UNSIGNED NULL,                -- admin user id
  approved_at   TIMESTAMP NULL,
  created_at    TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at    TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  CONSTRAINT fk_bookings_resort FOREIGN KEY (resort_id)
    REFERENCES resorts(id) ON DELETE SET NULL,
  CONSTRAINT fk_bookings_room FOREIGN KEY (room_id)
    REFERENCES rooms(id) ON DELETE SET NULL,
  CONSTRAINT fk_bookings_customer FOREIGN KEY (customer_id)
    REFERENCES customers(id) ON DELETE SET NULL,
  CONSTRAINT chk_booking_dates CHECK (check_out > check_in),
  INDEX idx_bookings_status (status),
  INDEX idx_bookings_dates (check_in, check_out)
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- 6. PAYMENTS (bKash / Nagad / Rocket / Upay / Bank / Card / Cash)
--    User pays -> enters Transaction ID -> Admin approves -> Confirmed
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS payment_methods (
  id             INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  name           VARCHAR(60) NOT NULL UNIQUE,        -- bKash, Nagad, Rocket, Upay, Bank, Card, Cash
  account_number VARCHAR(60) NULL,                   -- merchant number shown to user
  logo_url       VARCHAR(500) NULL,
  is_active      TINYINT(1) DEFAULT 1
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS payments (
  id              BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  payment_code    VARCHAR(30) NOT NULL UNIQUE,       -- e.g. PAY-20261218-001
  booking_id      BIGINT UNSIGNED NULL,
  order_id        BIGINT UNSIGNED NULL,
  customer_name   VARCHAR(120) NOT NULL,
  customer_phone  VARCHAR(30)  NOT NULL,
  method_id       INT UNSIGNED NULL,
  method_name     VARCHAR(60) NOT NULL,              -- bKash / Nagad / Rocket / Upay / Bank / Card
  amount          DECIMAL(10,2) NOT NULL,
  transaction_id  VARCHAR(80) NOT NULL,              -- TrxID entered by user
  sender_number   VARCHAR(30) NULL,                  -- number user paid from
  status          ENUM('Pending Verification','Approved','Rejected')
                  DEFAULT 'Pending Verification',
  verified_by     BIGINT UNSIGNED NULL,              -- admin user id
  verified_at     TIMESTAMP NULL,
  admin_note      VARCHAR(255) NULL,
  created_at      TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at      TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  CONSTRAINT fk_payments_booking FOREIGN KEY (booking_id)
    REFERENCES bookings(id) ON DELETE SET NULL,
  CONSTRAINT fk_payments_order FOREIGN KEY (order_id)
    REFERENCES orders(id) ON DELETE SET NULL,
  CONSTRAINT fk_payments_method FOREIGN KEY (method_id)
    REFERENCES payment_methods(id) ON DELETE SET NULL,
  UNIQUE KEY uq_payment_trx (method_name, transaction_id),
  INDEX idx_payments_status (status)
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- 7. STAFF, INVENTORY, FINANCE, BILLS
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS staff (
  id         BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  user_id    BIGINT UNSIGNED NULL,
  name       VARCHAR(120) NOT NULL,
  role       VARCHAR(60)  NOT NULL,                  -- Manager, Receptionist, Chef, Waiter
  shift      ENUM('Morning','Evening','Night') DEFAULT 'Morning',
  salary     DECIMAL(10,2) NOT NULL DEFAULT 0,
  phone      VARCHAR(30) NULL,
  status     ENUM('Active','On Leave','Inactive') DEFAULT 'Active',
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_staff_user FOREIGN KEY (user_id)
    REFERENCES users(id) ON DELETE SET NULL
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS suppliers (
  id      BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  name    VARCHAR(160) NOT NULL,
  phone   VARCHAR(30) NULL,
  address VARCHAR(255) NULL
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS inventory (
  id            BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  name          VARCHAR(160) NOT NULL,
  unit          VARCHAR(20) NOT NULL DEFAULT 'kg',   -- kg, L, pcs, g
  stock         DECIMAL(10,2) NOT NULL DEFAULT 0,
  reorder_level DECIMAL(10,2) NOT NULL DEFAULT 0,
  supplier_id   BIGINT UNSIGNED NULL,
  updated_at    TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  CONSTRAINT fk_inventory_supplier FOREIGN KEY (supplier_id)
    REFERENCES suppliers(id) ON DELETE SET NULL
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS expenses (
  id         BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  title      VARCHAR(200) NOT NULL,
  category   VARCHAR(60) NOT NULL,                   -- Salary, Inventory, Utilities, Rent
  amount     DECIMAL(10,2) NOT NULL,
  expense_date DATE NOT NULL,
  created_by BIGINT UNSIGNED NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  INDEX idx_expenses_date (expense_date)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS bills (
  id            BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  bill_code     VARCHAR(30) NOT NULL UNIQUE,
  customer_id   BIGINT UNSIGNED NULL,
  customer_name VARCHAR(120) NOT NULL,
  details       VARCHAR(500) NULL,
  amount        DECIMAL(10,2) NOT NULL,
  status        ENUM('Pending','Paid') DEFAULT 'Pending',
  created_at    TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_bills_customer FOREIGN KEY (customer_id)
    REFERENCES customers(id) ON DELETE SET NULL
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS audit_logs (
  id         BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  user_id    BIGINT UNSIGNED NULL,
  action     VARCHAR(120) NOT NULL,                  -- payment.approved, booking.confirmed...
  entity     VARCHAR(60) NULL,
  entity_id  BIGINT UNSIGNED NULL,
  details    TEXT NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  INDEX idx_audit_created (created_at)
) ENGINE=InnoDB;

SET FOREIGN_KEY_CHECKS = 1;

-- ---------------------------------------------------------------------
-- 8. SEED DATA
-- ---------------------------------------------------------------------
INSERT IGNORE INTO roles (name, description) VALUES
  ('admin','Full system access'),
  ('receptionist','Bookings and front desk'),
  ('waiter','Orders and tables'),
  ('customer','Public booking user');

-- Demo users (passwords: admin123 / recep123 / waiter123, SHA-256)
INSERT IGNORE INTO users (role_id, name, username, password_hash) VALUES
  (1,'Ali Ishraq Patoary','admin',
   '240be518fabd2724ddb6f04eeb1da5967448d7e831c08c8fa822809f74c720a9'),
  (2,'Nusrat Jahan','receptionist',
   '5d37ed314cf2b5c8462b52b12cd512e2ac4a180e75598da4f12bfb0dea6d0a67'),
  (3,'Sakib Rahman','waiter',
   '1a303e87599632e4a19d3603ca36a6762dea330dccb8017796d6a3b9f82154ac');

INSERT IGNORE INTO payment_methods (name, account_number) VALUES
  ('bKash','01XXXXXXXXX'), ('Nagad','01XXXXXXXXX'),
  ('Rocket','01XXXXXXXXX'), ('Upay','01XXXXXXXXX'),
  ('Bank Transfer',NULL), ('Card',NULL), ('Cash',NULL);

INSERT IGNORE INTO restaurants (id, name, cuisine, location, rating) VALUES
  (1,'DineResort Main Restaurant','Bengali & Continental','DineResort Resort, Cox''s Bazar',4.9),
  (2,'Sea View Grill House','Seafood & BBQ','Beach Road, Cox''s Bazar',4.8),
  (3,'Spice Route Kitchen','Indian & Chinese','Marine Drive, Cox''s Bazar',4.7);

INSERT IGNORE INTO resorts (id, name, location, description, rating) VALUES
  (1,'DineResort Sea Palace','Cox''s Bazar Beach','Luxury beach resort with pool, restaurant and sea-view rooms.',4.9),
  (2,'DineResort Hill Retreat','Sajek Valley','Mountain-view cottages, cloud-touching mornings.',4.8),
  (3,'DineResort Lake View','Rangamati','Lake-side family resort with boat rides.',4.7);

-- =====================================================================
-- END OF SCHEMA — DineResort OS · By Mahatab
-- =====================================================================
