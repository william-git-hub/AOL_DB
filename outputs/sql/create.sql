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
