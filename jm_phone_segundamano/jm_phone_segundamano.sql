CREATE TABLE IF NOT EXISTS `jm_phone_segundamano_listings` (
  `id` INT NOT NULL AUTO_INCREMENT,
  `seller_identifier` VARCHAR(80) NOT NULL,
  `seller_name` VARCHAR(80) DEFAULT NULL,
  `plate` VARCHAR(16) NOT NULL,
  `model` VARCHAR(80) DEFAULT NULL,
  `vehicle_name` VARCHAR(80) DEFAULT NULL,
  `price` INT NOT NULL DEFAULT 0,
  `description` VARCHAR(255) DEFAULT NULL,
  `image` TEXT DEFAULT NULL,
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `seller_identifier` (`seller_identifier`),
  KEY `plate` (`plate`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
