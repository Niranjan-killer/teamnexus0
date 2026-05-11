CREATE DATABASE IF NOT EXISTS hrms_db;
USE hrms_db;

CREATE TABLE IF NOT EXISTS users (
    id INT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    email VARCHAR(100) NOT NULL UNIQUE,
    password VARCHAR(255) NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Default user: admin@nexus.com / password123
INSERT INTO users (name, email, password) 
VALUES ('Admin User', 'admin@nexus.com', 'password123')
ON DUPLICATE KEY UPDATE email=email;
