# Superadmin Guide

## Create Admin Page
- UI: Frontend/playindia-website/create_admin.html collects role, email, phone, admin_username, and password.
- API: POST /create-admin on the superadmin service receives the form data.
- Role handling: role is required and must be either superadmin or operational_admin. The selected role becomes user.user_type.
- User storage: inserts into user table with public_id (UUID), email, phone, bcrypt-hashed password, user_type, is_active, created_at.
- Superadmin public_id: reads user_id_sequence for superadmin, increments last_number, formats public_id as SA###, stores it in user, then updates user_id_sequence.
- Admin profile: inserts admin_username into admin_profile with is_active and timestamps.
- Validation: required fields, password length >= 8, phone digits only, unique admin_username check.
- Response: returns success, user_id, admin_username, and user_type on creation; errors return 4xx/5xx with a message.

## Super Admin Login Page
- UI: Frontend/playindia-website/super_admin_login.html collects email and password.
- API: POST /admin-login on the superadmin service receives the form data.
- Authentication: looks up a user by email with user_type = superadmin and is_active = 1.
- Password check: bcrypt verifies the entered password against user.password_hash.
- Admin profile: fetches admin_username from admin_profile by user_id for display/session use.
- Response: returns user_id, admin_username, email, phone, user_type, created_at on success; errors return 4xx/5xx.
