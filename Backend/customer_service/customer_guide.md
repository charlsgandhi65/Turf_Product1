# Customer Guide

## Customer Register
- UI: Frontend/Turf/turf-website register flow collects first name, last name, gender, phone, and password.
- API: POST /register on the customer service accepts first_name/last_name/gender/phone/password (email optional).
- User type: user_type is forced to customer regardless of any payload value.
- Validation: requires first_name, last_name, gender, phone, password; password length >= 8; phone digits only; gender must be MALE/FEMALE/OTHER.
- Storage: inserts into user with user_type = customer and bcrypt password_hash; inserts into customer_profile with provided gender; phone verification remains false until OTP verification.
- Response: returns success, user_id, user_type on creation; errors return 4xx/5xx with a message.

## Customer Login
- UI: Frontend/Turf/turf-website login flow collects phone and password.
- API: POST /login on the customer service receives phone and password.
- Authentication: looks up user by phone with user_type = customer and is_active = 1.
- Password check: bcrypt verifies the entered password against user.password_hash.
- Response: returns user_id, phone, user_type, created_at on success; errors return 4xx/5xx.

## Customer Phone Check
- UI: Login/Register checks whether a phone number already exists before sending OTP.
- API: POST /auth/phone-check on the customer service receives phone.
- Logic/steps: validates digits-only phone, checks user table for customer + active, returns exists and otp_allowed.
- Response: returns exists and otp_allowed; errors return 4xx/5xx.

## Customer OTP Login
- UI: OTP flow verifies with Firebase, then sends phone + mode to backend for session creation.
- API: POST /auth/otp-login on the customer service receives phone, mode, first_name, last_name, gender, email.
- Logic/steps: for login, requires existing customer and marks phone verified; for register, creates user + customer_profile if missing with gender and sets phone verified; generates JWT; returns user details.
- Response: returns token and user object on success; errors return 4xx/5xx.

## Customer Turf Listing
- UI: Frontend/Turf/turf-website book page loads venues for discovery.
- API: GET /api/turfs on the customer service returns active turfs with pricing, sports, and amenities.
- Logic/steps: reads turf table, joins pricing/sports/amenities (when available), and returns only active turfs.
- Response: returns turfs array with name, location, price, sports, amenities, and availability; errors return 4xx/5xx.

## Customer Turf Details
- UI: Frontend/Turf/turf-website turf details page loads a single venue.
- API: GET /api/turfs/:turf_id on the customer service returns one active turf.
- Logic/steps: queries turf by id, joins pricing/sports/amenities, returns a single record when active.
- Response: returns turf object with location, pricing, sports, and amenities; errors return 4xx/5xx.
