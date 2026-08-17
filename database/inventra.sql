-- ============================================================
-- INVENTRA — Intelligent Inventory Management System
-- Database : ibminventra  |  MySQL 8.0+
-- Complete schema matching all JPA entities exactly
-- ============================================================

DROP DATABASE IF EXISTS ibminventra;
CREATE DATABASE ibminventra
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

USE ibminventra;

-- ============================================================
-- 1. ROLES
-- ============================================================
CREATE TABLE roles (
  id        BIGINT      NOT NULL AUTO_INCREMENT,
  role_name VARCHAR(50) NOT NULL,
  PRIMARY KEY (id),
  UNIQUE KEY uq_role_name (role_name)
);

-- ============================================================
-- 2. USERS  — matches User.java exactly
-- ============================================================
CREATE TABLE users (
  id                  BIGINT       NOT NULL AUTO_INCREMENT,
  name                VARCHAR(100) NOT NULL,
  email               VARCHAR(150) NOT NULL,
  phone               VARCHAR(30),
  address             VARCHAR(255),
  department          VARCHAR(100),
  assigned_categories VARCHAR(500),
  password_hash       VARCHAR(255) NOT NULL,
  role_id             BIGINT       NOT NULL,
  is_active           TINYINT(1)   NOT NULL DEFAULT 1,
  approval_status     VARCHAR(20)  NOT NULL DEFAULT 'APPROVED',
  approved_by         VARCHAR(100),
  last_login_at       DATETIME,
  created_at          DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at          DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uq_user_email (email),
  CONSTRAINT fk_users_role FOREIGN KEY (role_id) REFERENCES roles(id)
);

-- ============================================================
-- 3. CATEGORIES  — self-referencing tree
-- ============================================================
CREATE TABLE categories (
  id          BIGINT       NOT NULL AUTO_INCREMENT,
  name        VARCHAR(100) NOT NULL,
  description TEXT,
  parent_id   BIGINT       DEFAULT NULL,
  created_at  DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  CONSTRAINT fk_category_parent FOREIGN KEY (parent_id) REFERENCES categories(id) ON DELETE RESTRICT
);

-- ============================================================
-- 4. SUPPLIERS
-- ============================================================
CREATE TABLE suppliers (
  id           BIGINT       NOT NULL AUTO_INCREMENT,
  name         VARCHAR(200) NOT NULL,
  email        VARCHAR(150),
  phone        VARCHAR(30),
  address      TEXT,
  contact_name VARCHAR(150),
  PRIMARY KEY (id),
  UNIQUE KEY uq_supplier_phone (phone)
);

-- ============================================================
-- 5. PRODUCTS  — matches Product.java exactly
-- ============================================================
CREATE TABLE products (
  id           BIGINT        NOT NULL AUTO_INCREMENT,
  name         VARCHAR(200)  NOT NULL,
  sku          VARCHAR(100)  NOT NULL,
  barcode      VARCHAR(80),
  description  TEXT,
  image_url    VARCHAR(500),
  expiry_date  DATE,
  category_id  BIGINT,
  supplier_id  BIGINT,
  price        DECIMAL(10,2) NOT NULL DEFAULT 0.00,
  cost_price   DECIMAL(10,2) NOT NULL DEFAULT 0.00,
  reorder_level INT          NOT NULL DEFAULT 0,
  created_at   DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at   DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uq_product_sku (sku),
  UNIQUE KEY uq_product_barcode (barcode),
  CONSTRAINT fk_product_category FOREIGN KEY (category_id) REFERENCES categories(id) ON DELETE SET NULL,
  CONSTRAINT fk_product_supplier FOREIGN KEY (supplier_id) REFERENCES suppliers(id)  ON DELETE SET NULL
);

-- ============================================================
-- 6. INVENTORY  — matches Inventory.java exactly
-- ============================================================
CREATE TABLE inventory (
  id            BIGINT   NOT NULL AUTO_INCREMENT,
  product_id    BIGINT   NOT NULL,
  current_stock INT      NOT NULL DEFAULT 0,
  last_updated  DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uq_inv_product (product_id),
  CONSTRAINT fk_inv_product FOREIGN KEY (product_id) REFERENCES products(id) ON DELETE CASCADE
);

-- ============================================================
-- 7. STOCK MOVEMENTS  — matches StockMovement.java exactly
-- ============================================================
CREATE TABLE stock_movements (
  id             BIGINT       NOT NULL AUTO_INCREMENT,
  product_id     BIGINT       NOT NULL,
  movement_type  VARCHAR(10)  NOT NULL COMMENT 'IN | OUT',
  quantity       INT          NOT NULL,
  reference_type VARCHAR(20)  NOT NULL COMMENT 'SALE | PURCHASE | ADJUSTMENT',
  reference_id   BIGINT,
  notes          TEXT,
  created_by     BIGINT,
  created_at     DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  CONSTRAINT fk_mv_product    FOREIGN KEY (product_id)  REFERENCES products(id) ON DELETE CASCADE,
  CONSTRAINT fk_mv_created_by FOREIGN KEY (created_by)  REFERENCES users(id)    ON DELETE SET NULL
);

-- ============================================================
-- 8. ALERTS  — matches Alert.java exactly
-- ============================================================
CREATE TABLE alerts (
  id         BIGINT      NOT NULL AUTO_INCREMENT,
  product_id BIGINT,
  alert_type VARCHAR(30) NOT NULL COMMENT 'LOW_STOCK | OUT_OF_STOCK | REORDER_SOON',
  message    TEXT        NOT NULL,
  is_read    TINYINT(1)  NOT NULL DEFAULT 0,
  created_at DATETIME    NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  CONSTRAINT fk_alert_product FOREIGN KEY (product_id) REFERENCES products(id) ON DELETE CASCADE
);

-- ============================================================
-- 9. PURCHASE ORDERS  — matches PurchaseOrder.java exactly
-- ============================================================
CREATE TABLE purchase_orders (
  id             BIGINT        NOT NULL AUTO_INCREMENT,
  supplier_id    BIGINT        NOT NULL,
  order_date     DATE          NOT NULL,
  expected_date  DATE,
  status         VARCHAR(20)   NOT NULL DEFAULT 'PENDING'
                               COMMENT 'PENDING | APPROVED | SHIPPED | COMPLETED | CANCELLED',
  total_amount   DECIMAL(12,2) NOT NULL DEFAULT 0.00,
  payment_status VARCHAR(20)   NOT NULL DEFAULT 'PENDING'
                               COMMENT 'PENDING | PAID | PARTIAL',
  stock_received TINYINT(1)    NOT NULL DEFAULT 0
                               COMMENT '1 once items have actually been added to inventory (only when status=COMPLETED and payment_status=PAID)',
  notes          TEXT,
  created_by     BIGINT,
  created_at     DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  CONSTRAINT fk_po_supplier   FOREIGN KEY (supplier_id) REFERENCES suppliers(id) ON DELETE RESTRICT,
  CONSTRAINT fk_po_created_by FOREIGN KEY (created_by)  REFERENCES users(id)     ON DELETE SET NULL
);

-- ============================================================
-- 10. PURCHASE ORDER ITEMS  — matches PurchaseOrderItem.java
-- ============================================================
CREATE TABLE purchase_order_items (
  id                  BIGINT        NOT NULL AUTO_INCREMENT,
  purchase_order_id   BIGINT        NOT NULL,
  product_id          BIGINT        NOT NULL,
  quantity            INT           NOT NULL,
  unit_price          DECIMAL(10,2) NOT NULL,
  PRIMARY KEY (id),
  CONSTRAINT fk_poi_order   FOREIGN KEY (purchase_order_id) REFERENCES purchase_orders(id) ON DELETE CASCADE,
  CONSTRAINT fk_poi_product FOREIGN KEY (product_id)        REFERENCES products(id)        ON DELETE RESTRICT
);

-- ============================================================
-- 11. SALES  — matches Sale.java exactly
-- ============================================================
CREATE TABLE sales (
  id              BIGINT        NOT NULL AUTO_INCREMENT,
  customer_name   VARCHAR(200),
  customer_email  VARCHAR(150),
  customer_phone  VARCHAR(20),
  sale_date       DATE          NOT NULL,
  total_amount    DECIMAL(12,2) NOT NULL DEFAULT 0.00,
  payment_status  VARCHAR(20)   NOT NULL DEFAULT 'PENDING'
                                COMMENT 'PENDING | APPROVED | FAILED',
  created_by      BIGINT,
  created_at      DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  CONSTRAINT fk_sale_created_by FOREIGN KEY (created_by) REFERENCES users(id) ON DELETE SET NULL
);

-- ============================================================
-- 12. SALE ITEMS  — matches SaleItem.java exactly
-- ============================================================
CREATE TABLE sale_items (
  id         BIGINT        NOT NULL AUTO_INCREMENT,
  sale_id    BIGINT        NOT NULL,
  product_id BIGINT        NOT NULL,
  quantity   INT           NOT NULL,
  unit_price DECIMAL(10,2) NOT NULL,
  PRIMARY KEY (id),
  CONSTRAINT fk_si_sale    FOREIGN KEY (sale_id)    REFERENCES sales(id)    ON DELETE CASCADE,
  CONSTRAINT fk_si_product FOREIGN KEY (product_id) REFERENCES products(id) ON DELETE RESTRICT
);

-- ============================================================
-- 13. INVOICES  — matches Invoice.java exactly
-- ============================================================
CREATE TABLE invoices (
  id               BIGINT        NOT NULL AUTO_INCREMENT,
  invoice_number   VARCHAR(50)   NOT NULL,
  sale_id          BIGINT,
  customer_name    VARCHAR(200),
  customer_email   VARCHAR(150),
  customer_phone   VARCHAR(30),
  customer_address TEXT,
  subtotal         DECIMAL(12,2) NOT NULL DEFAULT 0.00,
  tax_rate         DECIMAL(5,2)  NOT NULL DEFAULT 18.00,
  tax_amount       DECIMAL(12,2) NOT NULL DEFAULT 0.00,
  total_amount     DECIMAL(12,2) NOT NULL DEFAULT 0.00,
  notes            TEXT,
  status           VARCHAR(20)   NOT NULL DEFAULT 'ISSUED'
                                 COMMENT 'DRAFT | ISSUED | PAID | OVERDUE | CANCELLED',
  created_by       BIGINT,
  created_at       DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uq_invoice_number (invoice_number),
  CONSTRAINT fk_invoice_sale       FOREIGN KEY (sale_id)    REFERENCES sales(id)  ON DELETE SET NULL,
  CONSTRAINT fk_invoice_created_by FOREIGN KEY (created_by) REFERENCES users(id)  ON DELETE SET NULL
);

-- ============================================================
-- 14. NOTIFICATIONS  — matches Notification.java exactly
-- ============================================================
CREATE TABLE notifications (
  id         BIGINT      NOT NULL AUTO_INCREMENT,
  user_id    BIGINT      NOT NULL,
  type       VARCHAR(40) NOT NULL COMMENT 'PO_CREATED | PO_APPROVED | PO_REJECTED | STOCK_ALERT | GENERAL',
  message    TEXT        NOT NULL,
  status     VARCHAR(20) NOT NULL DEFAULT 'PENDING',
  is_read    TINYINT(1)  NOT NULL DEFAULT 0,
  created_at DATETIME    NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  CONSTRAINT fk_notif_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
);

-- ============================================================
-- 15. AUDIT LOGS  — matches AuditLog.java exactly
-- ============================================================
CREATE TABLE audit_logs (
  id           BIGINT       NOT NULL AUTO_INCREMENT,
  module       VARCHAR(50)  NOT NULL,
  action       VARCHAR(60)  NOT NULL,
  description  VARCHAR(500) NOT NULL,
  performed_by VARCHAR(150),
  user_role    VARCHAR(50),
  entity_id    BIGINT,
  extra_info   VARCHAR(300),
  severity     VARCHAR(20)  NOT NULL DEFAULT 'INFO',
  ip_address   VARCHAR(60),
  created_at   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  INDEX idx_audit_module     (module),
  INDEX idx_audit_entity     (entity_id),
  INDEX idx_audit_created_at (created_at)
);

-- ============================================================
-- 16. DEMAND PREDICTIONS  — matches DemandPrediction.java
-- ============================================================
CREATE TABLE demand_predictions (
  id               BIGINT        NOT NULL AUTO_INCREMENT,
  product_id       BIGINT        NOT NULL,
  predicted_demand INT           NOT NULL,
  prediction_date  DATE          NOT NULL,
  confidence_score DECIMAL(5,2)  NOT NULL DEFAULT 0.00,
  created_at       DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  CONSTRAINT fk_pred_product FOREIGN KEY (product_id) REFERENCES products(id) ON DELETE CASCADE
);

-- ============================================================
-- 17. REORDER SUGGESTIONS  — matches ReorderSuggestion.java
-- ============================================================
CREATE TABLE reorder_suggestions (
  id                BIGINT   NOT NULL AUTO_INCREMENT,
  product_id        BIGINT   NOT NULL,
  suggested_quantity INT     NOT NULL,
  reason            TEXT,
  is_actioned       TINYINT(1) NOT NULL DEFAULT 0,
  created_at        DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  CONSTRAINT fk_rs_product FOREIGN KEY (product_id) REFERENCES products(id) ON DELETE CASCADE
);

-- ============================================================
-- 18. SUPPLIER WAREHOUSE STOCK  — matches SupplierWarehouseStock.java
-- ============================================================
CREATE TABLE supplier_warehouse_stock (
  id                 BIGINT        NOT NULL AUTO_INCREMENT,
  supplier_id        BIGINT        NOT NULL,
  product_id         BIGINT        NOT NULL,
  available_quantity INT           NOT NULL DEFAULT 0,
  cost_price         DECIMAL(10,2),
  supplier_sku       VARCHAR(100),
  PRIMARY KEY (id),
  UNIQUE KEY uq_sws_supplier_product (supplier_id, product_id),
  CONSTRAINT fk_sws_supplier FOREIGN KEY (supplier_id) REFERENCES suppliers(id) ON DELETE CASCADE,
  CONSTRAINT fk_sws_product  FOREIGN KEY (product_id)  REFERENCES products(id)  ON DELETE CASCADE
);

-- ============================================================
-- SEED DATA
-- ============================================================

-- Roles
INSERT INTO roles (role_name) VALUES ('ADMIN'), ('MANAGER'), ('STAFF'), ('SUPPLIER');

-- Admin user (password: Admin@123)
INSERT INTO users (name, email, phone, address, department, password_hash, role_id,
                   is_active, approval_status, approved_by)
VALUES (
  'System Admin',
  'admin@inventra.com',
  '+91 9999000001',
  'Inventra HQ, Mumbai',
  'Administration',
  '$2a$12$N9qo8uLOickgx2ZMRZoMyeIjZAgcfl7p92ldGxad68LJZdL17lhWy',
  (SELECT id FROM roles WHERE role_name='ADMIN'),
  1, 'APPROVED', 'System'
);

-- Manager user (password: Manager@123)
INSERT INTO users (name, email, phone, department, password_hash, role_id,
                   is_active, approval_status, approved_by)
VALUES (
  'Priya Sharma',
  'manager@inventra.com',
  '+91 9870543210',
  'Operations',
  '$2a$12$8K1p/a0dclxSb0/8.9jWouvTkOd1Fux8J1z3DimgxBiA6a0IhfvFa',
  (SELECT id FROM roles WHERE role_name='MANAGER'),
  1, 'APPROVED', 'System Admin'
);

-- Staff user (password: Staff@123)
INSERT INTO users (name, email, phone, department, password_hash, role_id,
                   is_active, approval_status, approved_by)
VALUES (
  'Rahul Verma',
  'staff@inventra.com',
  '+91 9987654321',
  'Sales',
  '$2a$12$8K1p/a0dclxSb0/8.9jWouvTkOd1Fux8J1z3DimgxBiA6a0IhfvFa',
  (SELECT id FROM roles WHERE role_name='STAFF'),
  1, 'APPROVED', 'System Admin'
);

-- Supplier users
INSERT INTO users (name, email, phone, department, password_hash, role_id,
                   is_active, approval_status, approved_by)
VALUES
  ('Dell Technologies India', 'orders@dell.in',   '+91-80-4015-2400', 'Laptops & Accessories',
   '$2a$12$8K1p/a0dclxSb0/8.9jWouvTkOd1Fux8J1z3DimgxBiA6a0IhfvFa',
   (SELECT id FROM roles WHERE role_name='SUPPLIER'), 1, 'APPROVED', 'System Admin'),
  ('HP India Pvt Ltd',        'sales@hp.in',       '+91-80-2559-7000', 'Printers & Accessories',
   '$2a$12$8K1p/a0dclxSb0/8.9jWouvTkOd1Fux8J1z3DimgxBiA6a0IhfvFa',
   (SELECT id FROM roles WHERE role_name='SUPPLIER'), 1, 'APPROVED', 'System Admin'),
  ('Lenovo India',             'supply@lenovo.in',  '+91-80-4124-5000', 'Laptops & Desktops',
   '$2a$12$8K1p/a0dclxSb0/8.9jWouvTkOd1Fux8J1z3DimgxBiA6a0IhfvFa',
   (SELECT id FROM roles WHERE role_name='SUPPLIER'), 1, 'APPROVED', 'System Admin'),
  ('Logitech India',           'orders@logitech.in','+91-22-6734-5000', 'Peripherals',
   '$2a$12$8K1p/a0dclxSb0/8.9jWouvTkOd1Fux8J1z3DimgxBiA6a0IhfvFa',
   (SELECT id FROM roles WHERE role_name='SUPPLIER'), 1, 'APPROVED', 'System Admin'),
  ('Cisco Systems India',      'procurement@cisco.in','+91-80-4103-3000','Networking',
   '$2a$12$8K1p/a0dclxSb0/8.9jWouvTkOd1Fux8J1z3DimgxBiA6a0IhfvFa',
   (SELECT id FROM roles WHERE role_name='SUPPLIER'), 1, 'APPROVED', 'System Admin'),
  ('Samsung India Electronics','sales@samsung.in',  '+91-124-488-8888', 'Storage & Devices',
   '$2a$12$8K1p/a0dclxSb0/8.9jWouvTkOd1Fux8J1z3DimgxBiA6a0IhfvFa',
   (SELECT id FROM roles WHERE role_name='SUPPLIER'), 1, 'APPROVED', 'System Admin'),
  ('TP-Link India',            'orders@tplink.in',  '+91-80-4490-3000', 'Networking Devices',
   '$2a$12$8K1p/a0dclxSb0/8.9jWouvTkOd1Fux8J1z3DimgxBiA6a0IhfvFa',
   (SELECT id FROM roles WHERE role_name='SUPPLIER'), 1, 'APPROVED', 'System Admin');

-- Categories (parent + sub)
INSERT INTO categories (id, name, description, parent_id) VALUES
  (1,  'Computers',           'Desktop and laptop computers',                NULL),
  (2,  'Electronics',         'Consumer electronics and devices',            NULL),
  (3,  'Networking',          'Network equipment and accessories',           NULL),
  (4,  'Printing',            'Printers and print supplies',                 NULL),
  (5,  'Mobile & Tablets',    'Smartphones, tablets and accessories',        NULL),
  (6,  'Storage',             'Hard drives, SSDs and storage media',         NULL),
  (7,  'Audio & Video',       'Speakers, headphones and webcams',            NULL),
  (8,  'Office Supplies',     'Stationery and office consumables',           NULL),
  (9,  'Laptops & Ultrabooks','Business and consumer laptops',               1),
  (10, 'Desktops & Workstations','Tower PCs and all-in-ones',               1),
  (11, 'Monitors & Displays', 'LCD, LED and curved monitors',                2),
  (12, 'Keyboards & Mice',    'Input devices and combos',                    2),
  (13, 'Routers & Switches',  'Wireless routers and managed switches',       3),
  (14, 'Laser Printers',      'Mono and colour laser printers',              4),
  (15, 'Inkjet Printers',     'Photo and document inkjet printers',          4),
  (16, 'Smartphones',         'Android and iOS smartphones',                 5),
  (17, 'SSD Drives',          'Solid-state drives',                          6),
  (18, 'Hard Disk Drives',    'Mechanical hard drives',                      6);

-- Suppliers
INSERT INTO suppliers (name, email, phone, address, contact_name) VALUES
  ('Dell Technologies India', 'orders@dell.in',    '+91-80-4015-2400', 'Dell India, Bengaluru, Karnataka', 'Arvind Menon'),
  ('HP India Pvt Ltd',        'sales@hp.in',        '+91-80-2559-7000', 'HP India, Bengaluru, Karnataka',   'Sneha Iyer'),
  ('Lenovo India',            'supply@lenovo.in',   '+91-80-4124-5000', 'Lenovo India, Bengaluru',          'Karthik Rao'),
  ('Logitech India',          'orders@logitech.in', '+91-22-6734-5000', 'Logitech India, Mumbai',           'Divya Nair'),
  ('Cisco Systems India',     'procurement@cisco.in','+91-80-4103-3000','Cisco India, Bengaluru',           'Manish Gupta'),
  ('Samsung India Electronics','sales@samsung.in',  '+91-124-488-8888','Samsung India, Gurugram',           'Pooja Sharma'),
  ('TP-Link India',           'orders@tplink.in',   '+91-80-4490-3000', 'TP-Link India, Mumbai',            'Rohit Kumar');

-- Products
INSERT INTO products (name, sku, description, category_id, supplier_id, price, cost_price, reorder_level) VALUES
  -- Laptops (cat 9, suppliers 1,2,3)
  ('Dell Latitude 5540 Laptop',     'DELL-LAT5540',  'Intel Core i7, 16GB RAM, 512GB SSD, 15.6" FHD',  9,  1,  78500.00, 62000.00, 5),
  ('HP EliteBook 840 G10',          'HP-EB840G10',   'Intel Core i5, 8GB RAM, 256GB SSD, 14" FHD',     9,  2,  95000.00, 76000.00, 5),
  ('Lenovo ThinkPad E14 Gen 5',     'LNV-TPE14G5',   'AMD Ryzen 5, 8GB RAM, 512GB SSD, 14" FHD',       9,  3,  68000.00, 54000.00, 5),
  -- Desktops (cat 10)
  ('Dell OptiPlex 7010 Desktop',    'DELL-OPX7010',  'Intel Core i5, 16GB RAM, 512GB SSD, Win 11 Pro', 10, 1,  52000.00, 41000.00, 4),
  ('HP ProDesk 400 G9 MT',          'HP-PD400G9',    'Intel Core i7, 16GB RAM, 1TB HDD + 256GB SSD',   10, 2,  38000.00, 30000.00, 4),
  -- Monitors (cat 11)
  ('Dell 24" P2422H Monitor',       'DELL-P2422H',   '23.8" FHD IPS, 60Hz, HDMI, DisplayPort',        11, 1,  18500.00, 14800.00, 8),
  ('HP 27" V27i FHD Monitor',       'HP-V27IFH',     '27" FHD IPS, 75Hz, Anti-glare',                  11, 2,  21000.00, 16800.00, 6),
  -- Printers (cat 14)
  ('HP LaserJet Pro M404dn',        'HP-LJM404DN',   'Mono laser, 38ppm, Duplex, Gigabit Ethernet',    14, 2,  22500.00, 18000.00, 3),
  ('HP Color LaserJet Pro M454dw',  'HP-CLJM454DW',  'Colour laser, 27ppm, Wi-Fi, Duplex',             14, 2,  38000.00, 30400.00, 3),
  -- Networking (cat 13)
  ('TP-Link Archer AX73 Router',    'TPL-AX73',      'AX5400 Wi-Fi 6, 6-Antenna, Gigabit, MU-MIMO',   13, 7,   8500.00,  6800.00, 4),
  ('Cisco SG350-28 Switch',         'CSC-SG35028',   '28-port Gigabit Managed Switch, PoE',            13, 5,  32000.00, 25600.00, 3),
  -- Keyboards & Mice (cat 12)
  ('Logitech MX Master 3S Mouse',   'LGT-MXM3S',     'Advanced wireless mouse, 8K DPI, Quiet clicks',  12, 4,   8800.00,  7040.00, 6),
  ('Logitech MX Keys Advanced KB',  'LGT-MXKEYS',    'Wireless illuminated keyboard, Bluetooth',       12, 4,   9500.00,  7600.00, 6),
  -- Storage (cat 17)
  ('Samsung 870 EVO 1TB SSD',       'SAM-870EVO1T',  'SATA 6Gb/s, 560/530 MB/s, 5-year warranty',     17, 6,   7200.00,  5760.00, 8),
  -- Smartphones (cat 16)
  ('Samsung Galaxy S24',            'SAM-GALS24',    '6.2" AMOLED, 256GB, 50MP, Android 14',          16, 6,  79999.00, 64000.00, 5),
  -- Inkjet (cat 15)
  ('Canon PIXMA G3010',             'CAN-PIXG3010',  'Refillable ink tank MFP, Wi-Fi, Borderless A4', 15, 1,  12000.00,  9600.00, 5);

-- Inventory (one row per product with realistic stock)
INSERT INTO inventory (product_id, current_stock) VALUES
  (1,  12), (2,  8),  (3,  15), (4,  4),  (5,  6),
  (6,  25), (7,  18), (8,  2),  (9,  3),  (10, 4),
  (11, 7),  (12, 38), (13, 42), (14, 5),  (15, 80),
  (16, 2);

-- Supplier warehouse stock
INSERT INTO supplier_warehouse_stock (supplier_id, product_id, available_quantity, cost_price, supplier_sku) VALUES
  (1, 1,  57, 62000.00, 'DELL-LAT5540'),
  (2, 2,  45, 76000.00, 'HP-EB840-STD'),
  (3, 3,  80, 54000.00, 'LNV-E14G5'),
  (4, 12, 120, 7040.00, 'LGT-MXM3S'),
  (5, 11, 30,  25600.00,'CSC-SG28'),
  (7, 10, 60,  6800.00, 'TPL-AX73-IN');

-- Alerts
INSERT INTO alerts (product_id, alert_type, message, is_read) VALUES
  (8,  'LOW_STOCK',   'HP LaserJet Pro M404dn stock is low (2 units). Reorder soon.',   0),
  (14, 'LOW_STOCK',   'Samsung 870 EVO 1TB SSD stock is low (5 units).',               0),
  (4,  'LOW_STOCK',   'Dell OptiPlex 7010 Desktop stock is low (4 units).',             0),
  (9,  'LOW_STOCK',   'HP Color LaserJet Pro M454dw stock is low (3 units).',           0),
  (10, 'LOW_STOCK',   'TP-Link Archer AX73 Router stock is low (4 units).',             0),
  (16, 'LOW_STOCK',   'Canon PIXMA G3010 stock is low (2 units).',                      0),
  (11, 'LOW_STOCK',   'Cisco SG350-28 Switch stock is low (7 units).',                  0);

-- Notifications for supplier users
INSERT INTO notifications (user_id, type, message, is_read) VALUES
  (4, 'PO_CREATED', 'New Purchase Order PO-2026-001 created for Dell Latitude 5540 × 10 units.',     0),
  (5, 'PO_CREATED', 'New Purchase Order PO-2026-002 created for HP EliteBook 840 G10 × 5 units.',    0),
  (7, 'STOCK_ALERT','Your warehouse stock for Cisco SG350-28 Switch is running low.',                 1);

-- Sample Sales
INSERT INTO sales (customer_name, customer_email, customer_phone, sale_date, total_amount, payment_status, created_by)
VALUES
  ('TCS Bangalore',    'procurement@tcs.com',    '+91-80-6749-0000', CURDATE() - INTERVAL 30 DAY, 157000.00, 'APPROVED', 2),
  ('Infosys Ltd',      'purchasing@infosys.com', '+91-80-2852-0261', CURDATE() - INTERVAL 22 DAY, 319500.00, 'APPROVED', 2),
  ('Wipro Technologies','wipro@wipro.com',        '+91-80-2844-0011', CURDATE() - INTERVAL 15 DAY, 190000.00, 'APPROVED', 3),
  ('Accenture India',  'accenture@accenture.in', '+91-80-4628-0000', CURDATE() - INTERVAL 10 DAY,  75500.00, 'PENDING',  3),
  ('IBM India',        'ibmindia@ibm.com',        '+91-80-4904-4000', CURDATE() - INTERVAL 5 DAY,   68000.00, 'APPROVED', 2),
  ('Walk-in Customer', NULL,                      NULL,               CURDATE(),                     17000.00, 'APPROVED', 3);

-- Sale items
INSERT INTO sale_items (sale_id, product_id, quantity, unit_price) VALUES
  (1, 1, 2, 78500.00),  -- TCS: 2× Dell Laptop
  (2, 2, 2, 95000.00), (2, 6, 3, 18500.00), (2, 7, 1, 21000.00), -- Infosys: HP Laptop + Monitors
  (3, 3, 2, 68000.00), (3, 12, 5, 8800.00),  -- Wipro: Lenovo + Logitech mice
  (4, 8, 2, 22500.00), (4, 9, 1, 38000.00),  -- Accenture: Printers
  (5, 2, 1, 95000.00), -- IBM: HP Laptop
  (6, 7, 1, 17000.00); -- Walk-in: Monitor

-- Purchase Orders
INSERT INTO purchase_orders (supplier_id, order_date, expected_date, status, total_amount, payment_status, notes, created_by)
VALUES
  (1, CURDATE() - INTERVAL 14 DAY, CURDATE() - INTERVAL 7 DAY,  'COMPLETED', 620000.00, 'PAID',    'Urgent laptop restock', 2),
  (2, CURDATE() - INTERVAL 10 DAY, CURDATE() - INTERVAL 3 DAY,  'COMPLETED', 760000.00, 'PAID',    'HP laptops + printers',  2),
  (3, CURDATE() - INTERVAL 7 DAY,  CURDATE() + INTERVAL 3 DAY,  'APPROVED',  270000.00, 'PENDING', 'Lenovo Q3 stock',        2),
  (5, CURDATE() - INTERVAL 3 DAY,  CURDATE() + INTERVAL 7 DAY,  'PENDING',   128000.00, 'PENDING', 'Cisco switches batch',   2),
  (7, CURDATE() - INTERVAL 2 DAY,  CURDATE() + INTERVAL 5 DAY,  'PENDING',    42500.00, 'PENDING', 'TP-Link routers × 5',    2),
  (6, CURDATE() - INTERVAL 1 DAY,  CURDATE() + INTERVAL 10 DAY, 'PENDING',    36000.00, 'PENDING', 'Samsung SSD restock',    3);

-- Purchase Order Items
INSERT INTO purchase_order_items (purchase_order_id, product_id, quantity, unit_price) VALUES
  (1, 1, 10, 62000.00),                  -- Dell laptops × 10
  (2, 2,  8, 76000.00), (2, 8, 5, 18000.00), -- HP laptops + printers
  (3, 3,  5, 54000.00),                  -- Lenovo laptops × 5
  (4, 11, 4, 25600.00), (4, 12, 2, 7040.00),  -- Cisco switches + Logitech
  (5, 10, 5,  6800.00),                  -- TP-Link routers × 5
  (6, 14, 5,  5760.00);                  -- Samsung SSD × 5

-- Demand predictions (AI-generated)
INSERT INTO demand_predictions (product_id, predicted_demand, prediction_date, confidence_score) VALUES
  (1,  18, CURDATE() + INTERVAL 30 DAY, 72.00),
  (2,  16, CURDATE() + INTERVAL 30 DAY, 78.00),
  (3,  15, CURDATE() + INTERVAL 30 DAY, 70.00),
  (6,  30, CURDATE() + INTERVAL 30 DAY, 85.00),
  (7,  25, CURDATE() + INTERVAL 30 DAY, 80.00),
  (8,  10, CURDATE() + INTERVAL 30 DAY, 68.00),
  (9,   8, CURDATE() + INTERVAL 30 DAY, 65.00),
  (10,  8, CURDATE() + INTERVAL 30 DAY, 71.00),
  (12, 45, CURDATE() + INTERVAL 30 DAY, 88.00),
  (14, 20, CURDATE() + INTERVAL 30 DAY, 82.00);

-- Reorder suggestions
INSERT INTO reorder_suggestions (product_id, suggested_quantity, reason, is_actioned) VALUES
  (8,  15, 'HP LaserJet Pro M404dn at critical level (2 units). Order 15 to cover 30-day demand.', 0),
  (9,  12, 'HP Color LaserJet Pro M454dw is near reorder point. Suggest 12 units.',               0),
  (4,  10, 'Dell OptiPlex 7010 below reorder level. Suggest 10 units from Dell.',                 0),
  (16,  8, 'Canon PIXMA G3010 stock critically low. Order 8 units.',                              0),
  (11, 15, 'Cisco SG350-28 Switch below threshold. Suggest 15 units.',                            0);

-- Stock movements (history)
INSERT INTO stock_movements (product_id, movement_type, quantity, reference_type, reference_id, notes, created_by) VALUES
  (1, 'IN',  10, 'PURCHASE', 1, 'Stock received from PO #1 — Dell Technologies India', 2),
  (2, 'IN',   8, 'PURCHASE', 2, 'Stock received from PO #2 — HP India Pvt Ltd',        2),
  (1, 'OUT',  2, 'SALE',     1, 'Stock deducted for Sale #1 — TCS Bangalore',           2),
  (2, 'OUT',  2, 'SALE',     2, 'Stock deducted for Sale #2 — Infosys Ltd',             2),
  (6, 'OUT',  3, 'SALE',     2, 'Monitor sold to Infosys Ltd',                          2),
  (3, 'OUT',  2, 'SALE',     3, 'Lenovo ThinkPads sold to Wipro',                       3),
  (8, 'OUT',  2, 'SALE',     4, 'HP LaserJet sold to Accenture',                        3),
  (2, 'OUT',  1, 'SALE',     5, 'HP EliteBook sold to IBM India',                       2),
  (7, 'OUT',  1, 'SALE',     6, 'Monitor sold to walk-in customer',                     3),
  (6, 'IN',  25, 'ADJUSTMENT', NULL, 'Opening stock adjustment', 2),
  (7, 'IN',  20, 'ADJUSTMENT', NULL, 'Opening stock adjustment', 2);

-- Audit log entries
INSERT INTO audit_logs (module, action, description, performed_by, user_role, entity_id, extra_info, severity) VALUES
  ('AUTH',    'LOGIN',   'User logged in: admin@inventra.com',          'admin@inventra.com',   'ADMIN',   1, NULL,          'INFO'),
  ('SALE',    'CREATED', 'Sale #1 created for TCS Bangalore',           'manager@inventra.com', 'MANAGER', 1, '₹157,000',   'SUCCESS'),
  ('SALE',    'CREATED', 'Sale #2 created for Infosys Ltd',             'manager@inventra.com', 'MANAGER', 2, '₹319,500',   'SUCCESS'),
  ('PURCHASE','CREATED', 'PO #1 created for Dell Technologies India',   'manager@inventra.com', 'MANAGER', 1, '₹620,000',   'SUCCESS'),
  ('PURCHASE','UPDATED', 'PO #1 status changed to COMPLETED',          'admin@inventra.com',   'ADMIN',   1, 'COMPLETED',  'INFO'),
  ('AUTH',    'LOGIN',   'User logged in: manager@inventra.com',        'manager@inventra.com', 'MANAGER', 2, NULL,          'INFO');

