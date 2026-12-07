-- =====================================================
-- Database : db_mie_nusantara
-- Aplikasi : Pemesanan Mie Nusantara
-- =====================================================

CREATE DATABASE IF NOT EXISTS db_mie_nusantara;
USE db_mie_nusantara;

-- 1. USERS
CREATE TABLE users (
    id INT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    email VARCHAR(100) NOT NULL UNIQUE,
    password VARCHAR(255) NOT NULL,
    role ENUM('admin', 'customer') NOT NULL DEFAULT 'customer',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- 2. CATEGORIES
CREATE TABLE categories (
    id INT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(100) NOT NULL
);

-- 3. PRODUCTS (menu)
CREATE TABLE products (
    id INT AUTO_INCREMENT PRIMARY KEY,
    category_id INT NOT NULL,
    name VARCHAR(150) NOT NULL,
    description TEXT,
    price DECIMAL(12,2) NOT NULL,
    image VARCHAR(255),
    is_available TINYINT NOT NULL DEFAULT 1,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (category_id) REFERENCES categories(id)
);

-- 4. TRANSACTIONS (pesanan)
CREATE TABLE transactions (
    id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT NOT NULL,
    table_number INT NOT NULL,
    total_price DECIMAL(12,2) NOT NULL,
    notes VARCHAR(255),
    status ENUM('pending', 'diproses', 'siap', 'selesai', 'dibatalkan')
        NOT NULL DEFAULT 'pending',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id) REFERENCES users(id)
);

-- 5. TRANSACTION_DETAILS (isi pesanan)
CREATE TABLE transaction_details (
    id INT AUTO_INCREMENT PRIMARY KEY,
    transaction_id INT NOT NULL,
    product_id INT NOT NULL,
    quantity INT NOT NULL,
    price DECIMAL(12,2) NOT NULL,
    spice_level TINYINT NOT NULL DEFAULT 0,
    FOREIGN KEY (transaction_id) REFERENCES transactions(id) ON DELETE CASCADE,
    FOREIGN KEY (product_id) REFERENCES products(id)
);

-- DATA AWAL: KATEGORI
INSERT INTO categories (name) VALUES
('Mie'),
('Minuman'),
('Camilan');

-- DATA AWAL: MENU MIE (foto diisi lewat fitur upload)
INSERT INTO products (category_id, name, price, is_available) VALUES
(1, 'Mie Aceh', 20000, 1),
(1, 'Mie Jawa', 18000, 1),
(1, 'Mie Koclok', 18000, 1),
(1, 'Mie Celor', 22000, 1),
(1, 'Mie Ongklok', 18000, 1),
(1, 'Mie Lethek', 17000, 1),
(1, 'Mie Gomak', 20000, 1),
(1, 'Mie Titi', 17000, 1),
(1, 'Mie Koba', 21000, 1),
(1, 'Mie Yamin', 16000, 1);

-- DATA AWAL: MINUMAN DAN CAMILAN
INSERT INTO products (category_id, name, price, is_available) VALUES
(2, 'Es Teh Manis', 5000, 1),
(2, 'Es Jeruk', 7000, 1),
(3, 'Pangsit Goreng', 10000, 1),
(3, 'Siomay Ayam', 12000, 1);