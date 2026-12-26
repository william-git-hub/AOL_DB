-- MySQL / MariaDB: skema asli aplikasi VENGERS Logistics.
-- Jalankan pada database baru/kosong, lalu jalankan insert.sql.
-- Tidak menghapus/mengubah tabel existing; IF NOT EXISTS bukan mekanisme migrasi.
-- DDL MySQL melakukan implicit commit. Tidak ada transaksi DDL semu di sini.
CREATE DATABASE IF NOT EXISTS `vengers`;
USE `vengers`;

CREATE TABLE IF NOT EXISTS `region` (
  `id` INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
  `name` VARCHAR(255) NOT NULL
);

CREATE TABLE IF NOT EXISTS `race` (
  `id` INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
  `name` VARCHAR(255) NOT NULL
);

CREATE TABLE IF NOT EXISTS `role` (
  `id` INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
  `name` VARCHAR(255) NOT NULL
);

CREATE TABLE IF NOT EXISTS `operator` (
  `id` INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
  `fullname` VARCHAR(255) NOT NULL,
  `codename` VARCHAR(255) NOT NULL,
  `age` INT NOT NULL,
  `gender` VARCHAR(10) NOT NULL,
  `place_of_birth` INT NOT NULL,
  `date_of_birth` DATE NOT NULL,
  `race_id` INT NOT NULL,
  `height` FLOAT NOT NULL,
  `role_id` INT NOT NULL,
  `region_specialty_id` INT DEFAULT NULL,
  `completed_job_count` INT NOT NULL DEFAULT 0 CHECK (`completed_job_count` >= 0),
  `x_position` FLOAT NOT NULL,
  `y_position` FLOAT NOT NULL,
  `availability` BOOLEAN NOT NULL,

  FOREIGN KEY (`role_id`) REFERENCES `role`(`id`),
  FOREIGN KEY (`race_id`) REFERENCES `race`(`id`),
  FOREIGN KEY (`place_of_birth`) REFERENCES `region`(`id`),
  FOREIGN KEY (`region_specialty_id`) REFERENCES `region`(`id`)
);

CREATE TABLE IF NOT EXISTS `medicine_type` (
  `id` INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
  `name` VARCHAR(255) NOT NULL
);

CREATE TABLE IF NOT EXISTS `manufacturer` (
  `id` INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
  `name` VARCHAR(255) NOT NULL,
  `region_id` INT NOT NULL,
  `x_position` FLOAT NOT NULL,
  `y_position` FLOAT NOT NULL,

  FOREIGN KEY (`region_id`) REFERENCES `region`(`id`)
);

CREATE TABLE IF NOT EXISTS `warehouse` (
  `id` INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
  `name` VARCHAR(255) NOT NULL,
  `region_id` INT NOT NULL,
  `capacity` INT NOT NULL DEFAULT 0,
  `x_position` FLOAT NOT NULL,
  `y_position` FLOAT NOT NULL,

  FOREIGN KEY (`region_id`) REFERENCES `region`(`id`)
);

CREATE TABLE IF NOT EXISTS `medicine` (
  `id` INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
  `name` VARCHAR(255) NOT NULL,
  `medicine_type_id` INT NOT NULL,
  `dosage_form` VARCHAR(255) NOT NULL,
  `manufacturer_id` INT NOT NULL,
  `description` TEXT,

  FOREIGN KEY (`medicine_type_id`) REFERENCES `medicine_type`(`id`),
  FOREIGN KEY (`manufacturer_id`) REFERENCES `manufacturer`(`id`)
);

CREATE TABLE IF NOT EXISTS `order` (
  `id` INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
  `warehouse_id` INT NOT NULL,

  FOREIGN KEY (`warehouse_id`) REFERENCES `warehouse`(`id`)
);

CREATE TABLE IF NOT EXISTS `order_status` (
  `id` INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
  `status` VARCHAR(255) NOT NULL
);

CREATE TABLE IF NOT EXISTS `order_item` (
  `id` INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
  `order_id` INT NOT NULL,
  `medicine_id` INT NOT NULL,
  `quantity` INT NOT NULL,
  `status` INT NOT NULL,
  `courier_id` INT DEFAULT NULL,
  `pickup_time` TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  `delivery_time` TIMESTAMP DEFAULT CURRENT_TIMESTAMP,

  FOREIGN KEY (`order_id`) REFERENCES `order`(`id`),
  FOREIGN KEY (`medicine_id`) REFERENCES `medicine`(`id`),
  FOREIGN KEY (`status`) REFERENCES `order_status`(`id`),
  FOREIGN KEY (`courier_id`) REFERENCES `operator`(`id`)
);

CREATE TABLE IF NOT EXISTS `activity_log` (
  `id` INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
  `description` TEXT NOT NULL,
  `timestamp` TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS `warehouse_inventory` (
  `warehouse_id` INT NOT NULL,
  `medicine_id` INT NOT NULL,
  `quantity` INT NOT NULL DEFAULT 0 CHECK (`quantity` >= 0),
  `reorder_threshold` INT NOT NULL DEFAULT 0 CHECK (`reorder_threshold` >= 0),

  PRIMARY KEY (`warehouse_id`, `medicine_id`),
  FOREIGN KEY (`warehouse_id`) REFERENCES `warehouse`(`id`),
  FOREIGN KEY (`medicine_id`) REFERENCES `medicine`(`id`)
);

CREATE TABLE IF NOT EXISTS `event_type` (
  `id` INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
  `name` VARCHAR(255) NOT NULL,
  `risk_level` INT NOT NULL CHECK (`risk_level` BETWEEN 1 AND 5)
);

CREATE TABLE IF NOT EXISTS `event_log` (
  `id` INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
  `description` VARCHAR(255) NOT NULL,
  `event_type_id` INT NOT NULL,
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,

  FOREIGN KEY (`event_type_id`) REFERENCES `event_type`(`id`)
);

-- Activity logging only: these triggers do not update business state or inventory.
-- The INSERT script suppresses logging in its own session while loading sample rows.
DROP TRIGGER IF EXISTS `trg_order_activity_insert`;
DROP TRIGGER IF EXISTS `trg_order_item_activity_update`;
DELIMITER $$
CREATE TRIGGER `trg_order_activity_insert`
AFTER INSERT ON `order`
FOR EACH ROW
BEGIN
  DECLARE v_warehouse VARCHAR(255);
  IF COALESCE(@aol_skip_activity_logging, 0) = 0 THEN
    SELECT `name` INTO v_warehouse FROM `warehouse` WHERE `id` = NEW.`warehouse_id`;
    INSERT INTO `activity_log` (`description`)
    VALUES (CONCAT('Restock order #', NEW.`id`, ' created for ', v_warehouse));
  END IF;
END$$

CREATE TRIGGER `trg_order_item_activity_update`
AFTER UPDATE ON `order_item`
FOR EACH ROW
BEGIN
  DECLARE v_courier VARCHAR(255) DEFAULT 'Unassigned';
  DECLARE v_manufacturer VARCHAR(255);
  DECLARE v_warehouse VARCHAR(255);
  DECLARE v_message TEXT;
  IF COALESCE(@aol_skip_activity_logging, 0) = 0
     AND (NOT (OLD.`status` <=> NEW.`status`)
          OR NOT (OLD.`courier_id` <=> NEW.`courier_id`)) THEN
    IF NEW.`courier_id` IS NOT NULL THEN
      SELECT `codename` INTO v_courier FROM `operator` WHERE `id` = NEW.`courier_id`;
    END IF;
    SELECT mf.`name` INTO v_manufacturer
      FROM `medicine` m JOIN `manufacturer` mf ON mf.`id` = m.`manufacturer_id`
      WHERE m.`id` = NEW.`medicine_id`;
    SELECT w.`name` INTO v_warehouse
      FROM `order` o JOIN `warehouse` w ON w.`id` = o.`warehouse_id`
      WHERE o.`id` = NEW.`order_id`;
    IF OLD.`status` <=> NEW.`status` THEN
      SET v_message = CONCAT('Order item #', NEW.`id`, ' courier changed to ', v_courier);
    ELSE
      CASE NEW.`status`
        WHEN 1 THEN SET v_message = CONCAT('Order item #', NEW.`id`, ' queued for production');
        WHEN 2 THEN SET v_message = CONCAT('Production started for order item #', NEW.`id`);
        WHEN 3 THEN SET v_message = CONCAT('Order item #', NEW.`id`, ' is ready for pickup at ', v_manufacturer);
        WHEN 4 THEN SET v_message = CONCAT(v_courier, ' assigned to order item #', NEW.`id`);
        WHEN 5 THEN SET v_message = CONCAT(v_courier, ' picked up order item #', NEW.`id`, ' at ', v_manufacturer);
        WHEN 6 THEN SET v_message = CONCAT(v_courier, ' delivered order item #', NEW.`id`, ' to ', v_warehouse);
        ELSE SET v_message = CONCAT('Order item #', NEW.`id`, ' status changed from ', OLD.`status`, ' to ', NEW.`status`);
      END CASE;
    END IF;
    INSERT INTO `activity_log` (`description`) VALUES (v_message);
  END IF;
END$$
DELIMITER ;

-- Data sesuai Excel AOL_DB_NORMALISASI_15_TABEL.xlsx (snapshot 2026-12-16 15:00:00).
-- Jalankan setelah create.sql pada tabel kosong; bukan untuk dijalankan ulang pada data existing.
-- Semua ID eksplisit untuk mempertahankan referensi yang dipakai aplikasi.
-- Timestamp order belum selesai mengikuti nilai penyimpanan asli, bukan bukti kejadian.
USE `vengers`;
SET NAMES utf8mb4;
-- Preserve the five sample activity rows without generating duplicate seed logs.
SET @aol_skip_activity_logging = 1;
START TRANSACTION;

-- region: 6 baris
INSERT INTO `region` (`id`, `name`) VALUES
(3, 'Columbia'),
(7, 'Kazdel'),
(13, 'Rim Billiton'),
(18, 'Ursus'),
(19, 'Victoria'),
(20, 'Yan');

-- race: 3 baris
INSERT INTO `race` (`id`, `name`) VALUES
(10, 'Chimera'),
(15, 'Feline'),
(32, 'Sarkaz');

-- role: 2 baris
INSERT INTO `role` (`id`, `name`) VALUES
(1, 'Dispatcher'),
(2, 'Courier');

-- operator: 5 baris
INSERT INTO `operator` (`id`, `fullname`, `codename`, `age`, `gender`, `place_of_birth`, `date_of_birth`, `race_id`, `height`, `role_id`, `region_specialty_id`, `completed_job_count`, `x_position`, `y_position`, `availability`) VALUES
(1, 'DUM', 'DUM', 18, 'Female', 13, '2007-12-23', 10, 142, 1, 13, 0, 717.85, 268.44, TRUE),
(2, 'Batman', 'Batman', 28, 'Female', 19, '1998-06-15', 15, 172, 2, 19, 0, 464.08, 420.28, FALSE),
(3, 'Spodermon', 'Spodermon', 30, 'Male', 7, '1996-09-05', 32, 178, 2, 7, 0, 447.5, 590.0, FALSE),
(4, 'Joker', 'Joker', 17, 'Female', 3, '2009-07-06', 15, 142, 2, 3, 1, 710.0, 315.0, TRUE),
(5, 'Robin', 'Robin', 42, 'Female', 7, '1984-10-04', 32, 175, 2, 7, 1, 710.0, 315.0, TRUE);

-- medicine_type: 2 baris
INSERT INTO `medicine_type` (`id`, `name`) VALUES
(1, 'Oripathy Suppressant'),
(2, 'Analgesic');

-- manufacturer: 2 baris
INSERT INTO `manufacturer` (`id`, `name`, `region_id`, `x_position`, `y_position`) VALUES
(1, 'Columbia Relief Pharmaceuticals', 3, 245.0, 500.0),
(2, 'Victoria Emergency Medicines', 19, 475.0, 405.0);

-- warehouse: 5 baris
INSERT INTO `warehouse` (`id`, `name`, `region_id`, `capacity`, `x_position`, `y_position`) VALUES
(1, 'Columbia Central Medical Depot', 3, 24000, 235.0, 480.0),
(5, 'Rim Billiton Field Supply Depot', 13, 16000, 710.0, 315.0),
(4, 'Ursus Northern Medical Depot', 18, 18000, 650.0, 680.0),
(2, 'Victoria Regional Medical Depot', 19, 22000, 450.0, 410.0),
(3, 'Yan Eastern Medical Depot', 20, 24000, 890.0, 435.0);

-- medicine: 5 baris
INSERT INTO `medicine` (`id`, `name`, `medicine_type_id`, `dosage_form`, `manufacturer_id`, `description`) VALUES
(1, 'Oripathy Suppressant Tablets', 1, 'Tablet', 1, 'Oral suppressant formulation for routine Oripathy care requests.'),
(2, 'Oripathy Suppressant Injection', 1, 'Injection', 1, 'Injectable suppressant formulation for field-clinic Oripathy care requests.'),
(3, 'Pain Relief Tablets', 2, 'Tablet', 2, 'Tablet formulation for general pain-management supply requests.'),
(4, 'Pain Relief Oral Suspension', 2, 'Oral Suspension', 2, 'Liquid oral formulation for the pain-management catalogue.'),
(5, 'Emergency Pain Relief Injection', 2, 'Injection', 2, 'Injectable formulation stocked in the emergency pain-management catalogue.');

-- order: 5 baris
INSERT INTO `order` (`id`, `warehouse_id`) VALUES
(1, 1),
(2, 2),
(3, 3),
(4, 4),
(5, 5);

-- order_status: 6 baris
INSERT INTO `order_status` (`id`, `status`) VALUES
(1, 'PENDING'),
(2, 'IN_PRODUCTION'),
(3, 'READY_FOR_PICKUP'),
(4, 'ASSIGNED'),
(5, 'IN_TRANSIT'),
(6, 'DELIVERED');

-- order_item: 10 baris
INSERT INTO `order_item` (`id`, `order_id`, `medicine_id`, `quantity`, `status`, `courier_id`, `pickup_time`, `delivery_time`) VALUES
(1, 1, 1, 525, 1, NULL, '2026-12-16 07:00:00', '2026-12-16 07:00:00'),
(2, 1, 2, 265, 2, NULL, '2026-12-16 07:00:00', '2026-12-16 07:00:00'),
(3, 2, 3, 405, 3, NULL, '2026-12-16 07:00:00', '2026-12-16 07:00:00'),
(4, 2, 4, 215, 3, NULL, '2026-12-16 07:00:00', '2026-12-16 07:00:00'),
(5, 3, 5, 245, 4, 2, '2026-12-16 07:00:00', '2026-12-16 07:00:00'),
(6, 3, 1, 385, 3, NULL, '2026-12-16 07:00:00', '2026-12-16 07:00:00'),
(7, 4, 2, 155, 5, 3, '2026-12-16 08:00:00', '2026-12-16 07:00:00'),
(8, 4, 3, 395, 3, NULL, '2026-12-16 07:00:00', '2026-12-16 07:00:00'),
(9, 5, 4, 155, 6, 4, '2026-12-16 08:00:00', '2026-12-16 11:00:00'),
(10, 5, 5, 115, 6, 5, '2026-12-16 09:00:00', '2026-12-16 12:00:00');

-- activity_log: 5 baris
INSERT INTO `activity_log` (`id`, `description`, `timestamp`) VALUES
(1, 'Restock order #1 created for Columbia Central Medical Depot', '2026-12-16 13:00:00'),
(2, 'Order #2 is ready for pickup at Victoria Emergency Medicines', '2026-12-16 13:05:00'),
(3, 'Batman assigned to order item #5', '2026-12-16 13:10:00'),
(4, 'Spodermon is delivering order item #7', '2026-12-16 13:15:00'),
(5, 'Order #5 delivered to Rim Billiton Field Supply Depot', '2026-12-16 13:20:00');

-- warehouse_inventory: 25 baris
INSERT INTO `warehouse_inventory` (`warehouse_id`, `medicine_id`, `quantity`, `reorder_threshold`) VALUES
(1, 1, 255, 260),
(1, 2, 125, 130),
(1, 3, 760, 265),
(1, 4, 480, 170),
(1, 5, 360, 125),
(2, 1, 550, 190),
(2, 2, 255, 90),
(2, 3, 195, 200),
(2, 4, 100, 105),
(2, 5, 245, 85),
(3, 1, 185, 190),
(3, 2, 290, 100),
(3, 3, 790, 275),
(3, 4, 420, 145),
(3, 5, 115, 120),
(4, 1, 425, 150),
(4, 2, 70, 75),
(4, 3, 190, 195),
(4, 4, 305, 105),
(4, 5, 235, 80),
(5, 1, 310, 110),
(5, 2, 210, 75),
(5, 3, 485, 170),
(5, 4, 225, 75),
(5, 5, 165, 55);

-- event_type: 5 baris
INSERT INTO `event_type` (`id`, `name`, `risk_level`) VALUES
(1, 'Catastrophe', 5),
(2, 'Originium Exposure Incident', 4),
(3, 'Oripathy Case Surge', 4),
(5, 'Armed Conflict', 5),
(6, 'Civil Unrest', 2);

-- event_log: 5 baris
INSERT INTO `event_log` (`id`, `description`, `event_type_id`, `created_at`) VALUES
(1, 'Catastrophe happened in Columbia', 1, '2026-12-15 08:05:00'),
(2, 'Originium Exposure Incident happened in Victoria', 2, '2026-12-15 08:10:00'),
(3, 'Oripathy Case Surge happened in Ursus', 3, '2026-12-15 08:15:00'),
(4, 'Civil Unrest happened in Yan', 6, '2026-12-15 08:20:00'),
(5, 'Armed Conflict happened in Rim Billiton', 5, '2026-12-15 08:25:00');

COMMIT;
SET @aol_skip_activity_logging = 0;
