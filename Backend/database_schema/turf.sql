CREATE TABLE `user`(
    `user_id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
    `public_id` VARCHAR(255) NOT NULL UNIQUE,
    `email` VARCHAR(255) NULL,
    `phone` BIGINT NOT NULL,
    `password_hash` VARCHAR(255) NOT NULL,
    `user_type` ENUM('superadmin', 'operational_admin', 'operator', 'customer') NOT NULL,
    `is_active` BOOLEAN NOT NULL,
    `created_at` TIMESTAMP NOT NULL
);
CREATE TABLE `turf`(
    `user_id` BIGINT UNSIGNED NOT NULL,
    `turf_id` BIGINT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    `turf_name` VARCHAR(255) NOT NULL,
    `turf_description` VARCHAR(255) NOT NULL,
    `turf_phone` BIGINT NOT NULL,
    `turf_email` VARCHAR(255) NOT NULL,
    `turf_address` VARCHAR(255) NOT NULL,
    `turf_city` VARCHAR(255) NOT NULL,
    `turf_state` VARCHAR(255) NOT NULL,
    `turf_pincode` BIGINT NOT NULL,
    `turf_latitude` DECIMAL(8, 2) NOT NULL,
    `turf_longitude` DECIMAL(8, 2) NOT NULL,
    `verification_status` ENUM('pending', 'approved', 'rejected') NOT NULL DEFAULT 'pending',
    `is_active` BOOLEAN NOT NULL,
    `created_at` TIMESTAMP NOT NULL,
    `updated_at` TIMESTAMP NOT NULL
);
CREATE TABLE `user_id_sequence`(
    `user_type` ENUM('superadmin', 'operational_admin', 'operator', 'customer') NOT NULL,
    `last_number` INT NOT NULL,
    PRIMARY KEY(`user_type`)
);
CREATE TABLE `operator_profile`(
    `user_id` BIGINT UNSIGNED NOT NULL PRIMARY KEY,
    `operator_username` VARCHAR(255) NOT NULL,
    `is_phone_verified` ENUM('pending', 'approved', 'rejected') NOT NULL DEFAULT 'pending',
    `is_email_verified` ENUM('pending', 'approved', 'rejected') NOT NULL DEFAULT 'pending',
    `verification_status` ENUM('pending', 'approved', 'rejected') NOT NULL DEFAULT 'pending',
    `settlement_cycle` ENUM('weekly', 'monthly', 'quaterly') NOT NULL DEFAULT 'monthly',
    `settlement_day` VARCHAR(255) NOT NULL,
    `last_settlement_day` TIMESTAMP NOT NULL,
    `created_at` TIMESTAMP NOT NULL,
    `updated_at` TIMESTAMP NOT NULL
);
CREATE TABLE `user_phone_verfication`(
    `user_id` BIGINT UNSIGNED NOT NULL PRIMARY KEY,
    `otp_id` BIGINT NOT NULL,
    `phone_number` BIGINT NOT NULL,
    `otp_hash` VARCHAR(255) NOT NULL,
    `expires_at` TIMESTAMP NOT NULL,
    `is_used` BOOLEAN NOT NULL DEFAULT 0,
    `created_at` TIMESTAMP NOT NULL
);
CREATE TABLE `user_email_verification`(
    `user_id` BIGINT UNSIGNED NOT NULL PRIMARY KEY,
    `email_verification_id` BIGINT NOT NULL,
    `email` VARCHAR(255) NOT NULL,
    `code_hash` VARCHAR(255) NOT NULL,
    `expires_at` TIMESTAMP NOT NULL,
    `is_used` BOOLEAN NOT NULL DEFAULT 0,
    `created_at` TIMESTAMP NOT NULL
);
CREATE TABLE `customer_profile`(
    `user_id` BIGINT UNSIGNED NOT NULL PRIMARY KEY,
    `first_name` VARCHAR(255) NOT NULL,
    `last_name` VARCHAR(255) NOT NULL,
    `gender` VARCHAR(255) NOT NULL,
    `is_phone_verfied` BOOLEAN NOT NULL,
    `is_email_verfied` BOOLEAN NULL,
    `photo_url` VARCHAR(255) NULL,
    `address` VARCHAR(255) NULL,
    `created_at` TIMESTAMP NOT NULL
);
CREATE TABLE `customer_location`(
    `user_id` BIGINT UNSIGNED NOT NULL PRIMARY KEY,
    `latitude` DECIMAL(8, 2) NULL,
    `longitude` DECIMAL(8, 2) NULL,
    `source` ENUM('gps', 'manual') NULL,
    `city` VARCHAR(255) NULL,
    `updated_at` TIMESTAMP NOT NULL
);
CREATE TABLE `turf_booking`(
    `user_id` BIGINT UNSIGNED NOT NULL,
    `booking_id` BIGINT NOT NULL,
    `booking_code` BIGINT NOT NULL,
    `turf_id` BIGINT NOT NULL,
    `sport_id` BIGINT NOT NULL,
    `booking_date` DATE NOT NULL,
    `start_time` TIME NOT NULL,
    `end_time` TIME NOT NULL,
    `price_per_hour` DECIMAL(8, 2) NOT NULL,
    `turf_amount` DECIMAL(8, 2) NOT NULL,
    `booking_status` ENUM(
        'pending',
        'confirmed',
        'cancelled',
        'completed',
        'expired'
    ) NOT NULL DEFAULT 'pending',
    `expires_at` TIMESTAMP NOT NULL,
    `checked_in_status` BOOLEAN NOT NULL,
    `checked_in_by_operator` BOOLEAN NOT NULL,
    `cancelled_at` TIMESTAMP NULL,
    `cancellation_reason` VARCHAR(255) NULL,
    `deduction_amount` DECIMAL(8, 2) NULL,
    `reschedule_count` INT NULL,
    `created_at` TIMESTAMP NOT NULL,
    `updated_at` TIMESTAMP NOT NULL,
    PRIMARY KEY(`booking_id`)
);
ALTER TABLE
    `turf_booking` ADD UNIQUE `turf_booking_booking_code_unique`(`booking_code`);
CREATE TABLE `turf_sport`(
    `turf_sport_id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
    `turf_id` BIGINT NOT NULL,
    `sport_id` BIGINT NOT NULL,
    `is_active` BOOLEAN NOT NULL,
    `created_at` TIMESTAMP NOT NULL
);
CREATE TABLE `sport_category`(
    `sport_id` INT NOT NULL,
    `sport_name` VARCHAR(255) NOT NULL,
    `sport_icon_url` VARCHAR(255) NOT NULL,
    `is_active` BOOLEAN NOT NULL,
    `created_at` TIMESTAMP NOT NULL,
    PRIMARY KEY(`sport_id`)
);
CREATE TABLE `turf_pricing`(
    `pricing_id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
    `turf_id` BIGINT NOT NULL,
    `day_of_week` ENUM(
        'monday',
        'tuesday',
        'wednesday',
        'thursday',
        'firday',
        'saturday',
        'sunday'
    ) NOT NULL DEFAULT 'saturday',
    `start_time` TIME NOT NULL,
    `end_time` TIME NOT NULL,
    `price_per_hour` DECIMAL(8, 2) NOT NULL,
    `is_peak` BOOLEAN NOT NULL DEFAULT 0,
    `is_active` BOOLEAN NOT NULL,
    `created_at` TIMESTAMP NOT NULL,
    `updated_at` TIMESTAMP NOT NULL
);
CREATE TABLE `booking_modification_policy`(
    `policy_id` INT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
    `scope_type` ENUM('global', 'operator', 'turf') NOT NULL,
    `user_id` BIGINT NOT NULL,
    `turf_id` BIGINT NULL,
    `allow_reschedule` BOOLEAN NOT NULL,
    `hours_before_start_time` INT NOT NULL,
    `max_reschedules` INT NOT NULL,
    `reschedule_fee` DECIMAL(8, 2) NOT NULL,
    `is_active` BOOLEAN NOT NULL,
    `created_at` TIMESTAMP NOT NULL
);
CREATE TABLE `refund_policy`(
    `policy_id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
    `max_refund_attempts` INT NOT NULL,
    `retry_interval_minutes` BIGINT NOT NULL,
    `is_active` BOOLEAN NOT NULL,
    `created_at` TIMESTAMP NOT NULL
);
ALTER TABLE
    `sport_category` ADD CONSTRAINT `sport_category_sport_id_foreign` FOREIGN KEY(`sport_id`) REFERENCES `turf_sport`(`sport_id`);
ALTER TABLE
    `turf` ADD CONSTRAINT `turf_turf_id_foreign` FOREIGN KEY(`turf_id`) REFERENCES `booking_modification_policy`(`turf_id`);
ALTER TABLE
    `sport_category` ADD CONSTRAINT `sport_category_sport_id_foreign` FOREIGN KEY(`sport_id`) REFERENCES `turf_booking`(`sport_id`);
ALTER TABLE
    `turf` ADD CONSTRAINT `turf_turf_id_foreign` FOREIGN KEY(`turf_id`) REFERENCES `turf_booking`(`turf_id`);
ALTER TABLE
    `user` ADD CONSTRAINT `user_user_id_foreign` FOREIGN KEY(`user_id`) REFERENCES `user_phone_verfication`(`user_id`);
ALTER TABLE
    `user` ADD CONSTRAINT `user_user_id_foreign` FOREIGN KEY(`user_id`) REFERENCES `customer_profile`(`user_id`);
ALTER TABLE
    `user` ADD CONSTRAINT `user_user_id_foreign` FOREIGN KEY(`user_id`) REFERENCES `user_email_verification`(`user_id`);
ALTER TABLE
    `user` ADD CONSTRAINT `user_user_id_foreign` FOREIGN KEY(`user_id`) REFERENCES `booking_modification_policy`(`user_id`);
ALTER TABLE
    `user` ADD CONSTRAINT `user_user_id_foreign` FOREIGN KEY(`user_id`) REFERENCES `operator_profile`(`user_id`);
ALTER TABLE
    `turf` ADD CONSTRAINT `turf_turf_id_foreign` FOREIGN KEY(`turf_id`) REFERENCES `turf_sport`(`turf_id`);
ALTER TABLE
    `user` ADD CONSTRAINT `user_user_id_foreign` FOREIGN KEY(`user_id`) REFERENCES `turf`(`user_id`);
ALTER TABLE
    `user` ADD CONSTRAINT `user_user_id_foreign` FOREIGN KEY(`user_id`) REFERENCES `customer_location`(`user_id`);
ALTER TABLE
    `turf` ADD CONSTRAINT `turf_turf_id_foreign` FOREIGN KEY(`turf_id`) REFERENCES `turf_pricing`(`turf_id`);
ALTER TABLE
    `user` ADD CONSTRAINT `user_user_id_foreign` FOREIGN KEY(`user_id`) REFERENCES `turf_booking`(`user_id`);








CREATE TABLE `admin_profile`(
    `user_id` BIGINT UNSIGNED NOT NULL PRIMARY KEY,
    `admin_username` VARCHAR(255) NOT NULL,
    `is_active` BOOLEAN NOT NULL,
    `updated_at` TIMESTAMP NOT NULL,
    `created_at` TIMESTAMP NOT NULL
);
ALTER TABLE
    `admin_profile` ADD UNIQUE `admin_profile_admin_username_unique`(`admin_username`);
CREATE TABLE `turf_payment`(
    `turf_payment_id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
    `booking_id` BIGINT NOT NULL,
    `turf_id` BIGINT NOT NULL,
    `customer_user_id` BIGINT NOT NULL,
    `operator_user_id` BIGINT NOT NULL,
    `payment_reference_id` VARCHAR(255) NOT NULL,
    `payment_method` ENUM('UPI', 'card', 'netbanking', 'wallet') NOT NULL,
    `operator_amount(copy)` DECIMAL(8, 2) NOT NULL,
    `platform_fee` DECIMAL(8, 2) NOT NULL,
    `gross_amount` DECIMAL(8, 2) NOT NULL,
    `payment_status` ENUM(
        'pending',
        'paid',
        'failed',
        'refunded'
    ) NOT NULL DEFAULT 'pending',
    `payment_time` TIMESTAMP NOT NULL,
    `is_settled` BOOLEAN NOT NULL DEFAULT 0,
    `settlement_id` BIGINT NULL,
    `settled_at` TIMESTAMP NULL,
    `refund_amount` DECIMAL(8, 2) NULL,
    `refund_amount_reference_id` VARCHAR(255) NULL,
    `refund_status` ENUM(
        'not initiated',
        'initiated',
        'success',
        'failed'
    ) NOT NULL DEFAULT 'not initiated',
    `refund_attempts` INT NULL,
    `refund_failure_reason` VARCHAR(255) NULL,
    `created_at` TIMESTAMP NOT NULL,
    `updated_at` TIMESTAMP NOT NULL
);
CREATE TABLE `turf_settlement`(
    `settlement_id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
    `operational_admin_id` BIGINT NOT NULL,
    `operator_id` BIGINT NOT NULL,
    `period_start_data` DATE NOT NULL,
    `period_end_date` DATE NOT NULL,
    `total_operator_amount` DECIMAL(8, 2) NOT NULL,
    `total_platform_fee` DECIMAL(8, 2) NOT NULL,
    `number_of_payments` INT NOT NULL,
    `approval_status` ENUM('pending', 'approved', 'rejected') NOT NULL DEFAULT 'pending',
    `settlement_status` ENUM('pending', 'paid', 'failed') NOT NULL DEFAULT 'pending',
    `settled_at` TIMESTAMP NULL,
    `payout_reference_id` VARCHAR(255) NOT NULL,
    `payout_method` ENUM('UPI', 'card', 'netbanking', 'wallet') NOT NULL,
    `created_at` TIMESTAMP NOT NULL,
    `updated_at` TIMESTAMP NOT NULL
);
CREATE TABLE `register_operator`(
    `register_operator_id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
    `name` VARCHAR(255) NOT NULL,
    `contact_number` BIGINT NOT NULL,
    `venue_name` VARCHAR(255) NOT NULL,
    `venue_city` VARCHAR(255) NOT NULL,
    `venue_address` VARCHAR(255) NOT NULL,
    `sports_available` VARCHAR(255) NOT NULL,
    `extra_information` VARCHAR(255) NOT NULL
);
CREATE TABLE `amenity`(
    `amenity_id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
    `amenity_name` BIGINT NOT NULL,
    `amenity_Icon_url` VARCHAR(255) NULL,
    `is_active` BOOLEAN NOT NULL,
    `created_at` TIMESTAMP NOT NULL
);
CREATE TABLE `turf_amenity`(
    `turf_amenity_id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
    `turf_id` BIGINT NOT NULL,
    `amenity_id` BIGINT NOT NULL,
    `is_active` BOOLEAN NOT NULL,
    `created_at` TIMESTAMP NOT NULL
);
CREATE TABLE `admin_role`(
    `role_id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
    `role_name` ENUM('super_admin', 'operational_admin') NOT NULL,
    `created_at` TIMESTAMP NOT NULL
);
CREATE TABLE `admin_role_mapping`(
    `user_id` BIGINT UNSIGNED NOT NULL PRIMARY KEY,
    `admin_username` VARCHAR(255) NOT NULL,
    `role_id` BIGINT NOT NULL,
    `created_at` TIMESTAMP NOT NULL
);
ALTER TABLE
    `admin_role_mapping` ADD CONSTRAINT `admin_role_mapping_admin_username_foreign` FOREIGN KEY(`admin_username`) REFERENCES `admin_profile`(`admin_username`);
ALTER TABLE
    `turf_payment` ADD CONSTRAINT `turf_payment_booking_id_foreign` FOREIGN KEY(`booking_id`) REFERENCES `turf_booking`(`booking_id`);
ALTER TABLE
    `turf_amenity` ADD CONSTRAINT `turf_amenity_amenity_id_foreign` FOREIGN KEY(`amenity_id`) REFERENCES `amenity`(`amenity_id`);
ALTER TABLE
    `admin_role_mapping` ADD CONSTRAINT `admin_role_mapping_role_id_foreign` FOREIGN KEY(`role_id`) REFERENCES `admin_role`(`role_id`);
ALTER TABLE
    `turf_payment` ADD CONSTRAINT `turf_payment_settlement_id_foreign` FOREIGN KEY(`settlement_id`) REFERENCES `turf_settlement`(`settlement_id`);