-- 1. Base Core Enumeration / Sequences
CREATE TABLE `user_id_sequence`(
    `user_type` ENUM('superadmin', 'operational_admin', 'operator', 'customer') NOT NULL,
    `last_number` INT NOT NULL,
    PRIMARY KEY(`user_type`)
);

CREATE TABLE `sport_category`(
    `sport_id` INT NOT NULL AUTO_INCREMENT,
    `sport_name` VARCHAR(255) NOT NULL,
    `sport_icon_url` VARCHAR(255) NOT NULL,
    `is_active` BOOLEAN NOT NULL DEFAULT 1,
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY(`sport_id`)
);

CREATE TABLE `amenity`(
    `amenity_id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
    `amenity_name` VARCHAR(255) NOT NULL, -- Fixed: Was BIGINT
    `amenity_icon_url` VARCHAR(255) NULL, -- Fixed: Case typo
    `is_active` BOOLEAN NOT NULL DEFAULT 1,
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE `refund_policy`(
    `policy_id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
    `max_refund_attempts` INT NOT NULL,
    `retry_interval_minutes` BIGINT NOT NULL,
    `is_active` BOOLEAN NOT NULL DEFAULT 1,
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- 2. User Architecture
CREATE TABLE `user`(
    `user_id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
    `public_id` BIGINT NOT NULL UNIQUE,
    `email` VARCHAR(255) NULL UNIQUE,
    `phone` BIGINT NOT NULL UNIQUE,
    `password_hash` VARCHAR(255) NOT NULL,
    `user_type` ENUM('superadmin', 'operational_admin', 'operator', 'customer') NOT NULL,
    `is_active` BOOLEAN NOT NULL DEFAULT 1,
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Profiles & Verification (Inherit PK from User, No Auto-Increment here)
CREATE TABLE `customer_profile`(
    `user_id` BIGINT UNSIGNED NOT NULL PRIMARY KEY,
    `first_name` VARCHAR(255) NOT NULL,
    `last_name` VARCHAR(255) NOT NULL,
    `gender` VARCHAR(50) NOT NULL,
    `is_phone_verified` BOOLEAN NOT NULL DEFAULT 0, -- Fixed: Typo
    `is_email_verified` BOOLEAN NOT NULL DEFAULT 0,  -- Fixed: Typo
    `photo_url` VARCHAR(255) NULL,
    `address` VARCHAR(255) NULL,
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (`user_id`) REFERENCES `user`(`user_id`) ON DELETE CASCADE
);

CREATE TABLE `customer_location`(
    `user_id` BIGINT UNSIGNED NOT NULL PRIMARY KEY,
    `latitude` DECIMAL(10, 7) NULL, -- Optimized precision for GPS
    `longitude` DECIMAL(10, 7) NULL,
    `source` ENUM('gps', 'manual') NULL,
    `city` VARCHAR(255) NULL,
    `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    FOREIGN KEY (`user_id`) REFERENCES `user`(`user_id`) ON DELETE CASCADE
);

CREATE TABLE `operator_profile`(
    `user_id` BIGINT UNSIGNED NOT NULL PRIMARY KEY,
    `operator_username` VARCHAR(255) NOT NULL UNIQUE,
    `is_phone_verified` ENUM('pending', 'approved', 'rejected') NOT NULL DEFAULT 'pending',
    `is_email_verified` ENUM('pending', 'approved', 'rejected') NOT NULL DEFAULT 'pending',
    `verification_status` ENUM('pending', 'approved', 'rejected') NOT NULL DEFAULT 'pending',
    `settlement_cycle` ENUM('weekly', 'monthly', 'quarterly') NOT NULL DEFAULT 'monthly', -- Fixed: Typo
    `settlement_day` VARCHAR(255) NOT NULL,
    `last_settlement_day` TIMESTAMP NOT NULL,
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    FOREIGN KEY (`user_id`) REFERENCES `user`(`user_id`) ON DELETE CASCADE
);

CREATE TABLE `admin_profile`(
    `user_id` BIGINT UNSIGNED NOT NULL PRIMARY KEY,
    `admin_username` VARCHAR(255) NOT NULL UNIQUE,
    `is_active` BOOLEAN NOT NULL DEFAULT 1,
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    FOREIGN KEY (`user_id`) REFERENCES `user`(`user_id`) ON DELETE CASCADE
);

-- 3. Configuration & Multi-Level Policy Setup
CREATE TABLE `booking_modification_policy`(
    `policy_id` INT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
    `scope_type` ENUM('global', 'operator', 'turf') NOT NULL,
    `user_id` BIGINT UNSIGNED NOT NULL, 
    `turf_id` BIGINT UNSIGNED NULL, -- Will resolve forward reference link dynamically or post-create
    `allow_reschedule` BOOLEAN NOT NULL,
    `hours_before_start_time` INT NOT NULL,
    `max_reschedules` INT NOT NULL,
    `reschedule_fee` DECIMAL(8, 2) NOT NULL,
    `is_active` BOOLEAN NOT NULL DEFAULT 1,
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (`user_id`) REFERENCES `user`(`user_id`)
);

-- 4. Turf Core Data System
CREATE TABLE `turf`(
    `turf_id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
    `user_id` BIGINT UNSIGNED NOT NULL, -- Owner/Operator link
    `turf_name` VARCHAR(255) NOT NULL,
    `turf_description` TEXT NOT NULL,
    `turf_phone` BIGINT NOT NULL,
    `turf_email` VARCHAR(255) NOT NULL,
    `turf_address` VARCHAR(255) NOT NULL,
    `turf_city` VARCHAR(255) NOT NULL,
    `turf_state` VARCHAR(255) NOT NULL,
    `turf_pincode` BIGINT NOT NULL,
    `turf_latitude` DECIMAL(10, 7) NOT NULL,
    `turf_longitude` DECIMAL(10, 7) NOT NULL,
    `verification_status` ENUM('pending', 'approved', 'rejected') NOT NULL DEFAULT 'pending',
    `is_active` BOOLEAN NOT NULL DEFAULT 1,
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    FOREIGN KEY (`user_id`) REFERENCES `operator_profile`(`user_id`)
);

-- 5. Intersecting Relations & Sub-inventories
CREATE TABLE `turf_sport`(
    `turf_sport_id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
    `turf_id` BIGINT UNSIGNED NOT NULL,
    `sport_id` INT NOT NULL,
    `is_active` BOOLEAN NOT NULL DEFAULT 1,
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (`turf_id`) REFERENCES `turf`(`turf_id`) ON DELETE CASCADE,
    FOREIGN KEY (`sport_id`) REFERENCES `sport_category`(`sport_id`)
);

CREATE TABLE `turf_amenity`(
    `turf_amenity_id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
    `turf_id` BIGINT UNSIGNED NOT NULL,
    `amenity_id` BIGINT UNSIGNED NOT NULL,
    `is_active` BOOLEAN NOT NULL DEFAULT 1,
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (`turf_id`) REFERENCES `turf`(`turf_id`) ON DELETE CASCADE,
    FOREIGN KEY (`amenity_id`) REFERENCES `amenity`(`amenity_id`) ON DELETE CASCADE
);

CREATE TABLE `turf_pricing`(
    `pricing_id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
    `turf_id` BIGINT UNSIGNED NOT NULL,
    `day_of_week` ENUM('monday', 'tuesday', 'wednesday', 'thursday', 'friday', 'saturday', 'sunday') NOT NULL, -- Fixed: "firday"
    `start_time` TIME NOT NULL,
    `end_time` TIME NOT NULL,
    `price_per_hour` DECIMAL(8, 2) NOT NULL,
    `is_peak` BOOLEAN NOT NULL DEFAULT 0,
    `is_active` BOOLEAN NOT NULL DEFAULT 1,
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    FOREIGN KEY (`turf_id`) REFERENCES `turf`(`turf_id`) ON DELETE CASCADE
);

-- 6. Booking System
CREATE TABLE `turf_booking`(
    `booking_id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
    `user_id` BIGINT UNSIGNED NOT NULL, -- Customer
    `booking_code` VARCHAR(100) NOT NULL UNIQUE, 
    `turf_id` BIGINT UNSIGNED NOT NULL,
    `sport_id` INT NOT NULL,
    `booking_date` DATE NOT NULL,
    `start_time` TIME NOT NULL,
    `end_time` TIME NOT NULL,
    `price_per_hour` DECIMAL(8, 2) NOT NULL,
    `turf_amount` DECIMAL(8, 2) NOT NULL,
    `booking_status` ENUM('pending', 'confirmed', 'cancelled', 'completed', 'expired') NOT NULL DEFAULT 'pending',
    `expires_at` TIMESTAMP NOT NULL,
    `checked_in_status` BOOLEAN NOT NULL DEFAULT 0,
    `checked_in_by_operator` BOOLEAN NOT NULL DEFAULT 0,
    `cancelled_at` TIMESTAMP NULL,
    `cancellation_reason` VARCHAR(255) NULL,
    `deduction_amount` DECIMAL(8, 2) NULL,
    `reschedule_count` INT DEFAULT 0,
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    FOREIGN KEY (`user_id`) REFERENCES `user`(`user_id`),
    FOREIGN KEY (`turf_id`) REFERENCES `turf`(`turf_id`),
    FOREIGN KEY (`sport_id`) REFERENCES `sport_category`(`sport_id`)
);

-- 7. Settlement & Financial Ledger Trackers
CREATE TABLE `turf_settlement`(
    `settlement_id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
    `operational_admin_id` BIGINT UNSIGNED NOT NULL,
    `operator_id` BIGINT UNSIGNED NOT NULL,
    `period_start_date` DATE NOT NULL,
    `period_end_date` DATE NOT NULL,
    `total_operator_amount` DECIMAL(8, 2) NOT NULL,
    `total_platform_fee` DECIMAL(8, 2) NOT NULL,
    `number_of_payments` INT NOT NULL,
    `approval_status` ENUM('pending', 'approved', 'rejected') NOT NULL DEFAULT 'pending',
    `settlement_status` ENUM('pending', 'paid', 'failed') NOT NULL DEFAULT 'pending',
    `settled_at` TIMESTAMP NULL,
    `payout_reference_id` VARCHAR(255) NOT NULL,
    `payout_method` ENUM('UPI', 'card', 'netbanking', 'wallet') NOT NULL,
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    FOREIGN KEY (`operator_id`) REFERENCES `operator_profile`(`user_id`)
);

CREATE TABLE `turf_payment`(
    `turf_payment_id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
    `booking_id` BIGINT UNSIGNED NOT NULL,
    `turf_id` BIGINT UNSIGNED NOT NULL,
    `customer_user_id` BIGINT UNSIGNED NOT NULL,
    `operator_user_id` BIGINT UNSIGNED NOT NULL,
    `payment_reference_id` VARCHAR(255) NOT NULL,
    `payment_method` ENUM('UPI', 'card', 'netbanking', 'wallet') NOT NULL,
    `operator_amount` DECIMAL(8, 2) NOT NULL, -- Fixed column name syntax
    `platform_fee` DECIMAL(8, 2) NOT NULL,
    `gross_amount` DECIMAL(8, 2) NOT NULL,
    `payment_status` ENUM('pending', 'paid', 'failed', 'refunded') NOT NULL DEFAULT 'pending',
    `payment_time` TIMESTAMP NOT NULL,
    `is_settled` BOOLEAN NOT NULL DEFAULT 0,
    `settlement_id` BIGINT UNSIGNED NULL,
    `settled_at` TIMESTAMP NULL,
    `refund_amount` DECIMAL(8, 2) NULL,
    `refund_amount_reference_id` VARCHAR(255) NULL,
    `refund_status` ENUM('not initiated', 'initiated', 'success', 'failed') NOT NULL DEFAULT 'not initiated',
    `refund_attempts` INT DEFAULT 0,
    `refund_failure_reason` VARCHAR(255) NULL,
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    FOREIGN KEY (`booking_id`) REFERENCES `turf_booking`(`booking_id`),
    FOREIGN KEY (`turf_id`) REFERENCES `turf`(`turf_id`),
    FOREIGN KEY (`settlement_id`) REFERENCES `turf_settlement`(`settlement_id`)
);

-- 8. Independent Verification & Lead Tables
CREATE TABLE `user_phone_verification`(
    `user_id` BIGINT UNSIGNED NOT NULL PRIMARY KEY,
    `otp_id` BIGINT NOT NULL,
    `phone_number` BIGINT NOT NULL,
    `otp_hash` VARCHAR(255) NOT NULL,
    `expires_at` TIMESTAMP NOT NULL,
    `is_used` BOOLEAN NOT NULL DEFAULT 0,
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (`user_id`) REFERENCES `user`(`user_id`) ON DELETE CASCADE
);

CREATE TABLE `user_email_verification`(
    `user_id` BIGINT UNSIGNED NOT NULL PRIMARY KEY,
    `email_verification_id` BIGINT NOT NULL,
    `email` VARCHAR(255) NOT NULL,
    `code_hash` VARCHAR(255) NOT NULL,
    `expires_at` TIMESTAMP NOT NULL,
    `is_used` BOOLEAN NOT NULL DEFAULT 0,
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (`user_id`) REFERENCES `user`(`user_id`) ON DELETE CASCADE
);

CREATE TABLE `register_operator`(
    `register_operator_id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
    `name` VARCHAR(255) NOT NULL,
    `contact_number` BIGINT NOT NULL,
    `venue_name` VARCHAR(255) NOT NULL,
    `venue_city` VARCHAR(255) NOT NULL,
    `venue_address` VARCHAR(255) NOT NULL,
    `sports_available` VARCHAR(255) NOT NULL,
    `extra_information` TEXT NOT NULL
);