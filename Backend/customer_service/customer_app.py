import logging
import os
import uuid
from datetime import datetime, timedelta
from pathlib import Path

import urllib.error
import urllib.request

from flask import Flask, Response, jsonify, request, send_from_directory
from flask_cors import CORS
import bcrypt
import jwt
from mysql.connector import Error

from dotenv import load_dotenv

SERVICE_DIR = Path(__file__).resolve().parent
BACKEND_DIR = SERVICE_DIR.parent

for env_path in [SERVICE_DIR / '.env', BACKEND_DIR / '.env']:
    if env_path.exists():
        load_dotenv(env_path)

logging.basicConfig(
    level=logging.INFO,
    format='%(asctime)s - %(name)s - %(levelname)s - %(message)s',
    handlers=[logging.FileHandler('customer_service.log'), logging.StreamHandler()],
)
logger = logging.getLogger(__name__)

from db import db_connection, init_db_connection

ALLOWED_GENDERS = {'MALE', 'FEMALE', 'OTHER'}

ROOT_DIR = BACKEND_DIR.parent
CUSTOMER_FRONTEND_PATH = ROOT_DIR / 'Frontend' / 'Turf' / 'turf-website' / 'build'
CUSTOMER_STATIC_PATH = CUSTOMER_FRONTEND_PATH / 'static'
DEV_SERVER_URL = os.getenv('REACT_DEV_SERVER_URL', 'http://localhost:3000').rstrip('/')

app = Flask(__name__, static_folder=str(CUSTOMER_STATIC_PATH), static_url_path='/static')
allowed_origins = os.getenv('ALLOWED_ORIGINS', '*').split(',')
CORS(app, resources={r'/*': {'origins': allowed_origins, 'methods': ['GET', 'POST', 'PUT', 'DELETE', 'OPTIONS'], 'allow_headers': ['Content-Type', 'Authorization']}})


def _get_db_connection():
    global db_connection
    if db_connection is None or not db_connection.is_connected():
        db_connection = init_db_connection()
    return db_connection


def _hash_password(password):
    hashed = bcrypt.hashpw(password.encode('utf-8'), bcrypt.gensalt())
    return hashed.decode('utf-8')


def _use_dev_server():
    return os.getenv('USE_REACT_DEV_SERVER', 'false').lower() == 'true'


def _get_proxy_path():
    if request.query_string:
        return f"{request.path}?{request.query_string.decode()}"
    return request.path


def _proxy_to_dev_server(path):
    if not _use_dev_server():
        return None

    if request.method not in {'GET', 'HEAD'}:
        return jsonify({'error': 'Method not allowed'}), 405

    target_url = f"{DEV_SERVER_URL}{path}"
    req = urllib.request.Request(target_url, method=request.method)

    accept = request.headers.get('Accept')
    if accept:
        req.add_header('Accept', accept)

    user_agent = request.headers.get('User-Agent')
    if user_agent:
        req.add_header('User-Agent', user_agent)

    accept_lang = request.headers.get('Accept-Language')
    if accept_lang:
        req.add_header('Accept-Language', accept_lang)

    try:
        with urllib.request.urlopen(req) as resp:
            data = resp.read()
            content_type = resp.headers.get('Content-Type', 'text/html')
            return Response(data, status=resp.status, content_type=content_type)
    except urllib.error.HTTPError as exc:
        data = exc.read()
        content_type = exc.headers.get('Content-Type', 'text/plain')
        return Response(data, status=exc.code, content_type=content_type)
    except urllib.error.URLError as exc:
        logger.error(f'Dev server proxy failed: {exc}')
        return jsonify({'error': 'Dev server unavailable'}), 502


def _parse_jwt_expiry():
    raw_value = (os.getenv('JWT_EXPIRES') or '7d').strip().lower()
    if not raw_value:
        return 7 * 24 * 60 * 60

    unit = raw_value[-1]
    if unit in {'d', 'h', 'm'} and raw_value[:-1].isdigit():
        value = int(raw_value[:-1])
        if unit == 'd':
            return value * 24 * 60 * 60
        if unit == 'h':
            return value * 60 * 60
        return value * 60

    if raw_value.isdigit():
        return int(raw_value)


def _split_concat_list(value):
    if not value:
        return []
    return [item for item in value.split('||') if item]

    return 7 * 24 * 60 * 60


def _create_jwt(user_row):
    secret = os.getenv('JWT_SECRET') or os.getenv('JWT_SECRET_KEY')
    if not secret:
        raise ValueError('JWT_SECRET is not configured')

    now = datetime.utcnow()
    expires_in = _parse_jwt_expiry()
    payload = {
        'sub': user_row['user_id'],
        'public_id': user_row['public_id'],
        'phone': user_row['phone'],
        'user_type': user_row['user_type'],
        'iat': int(now.timestamp()),
        'exp': int((now + timedelta(seconds=expires_in)).timestamp()),
    }
    return jwt.encode(payload, secret, algorithm='HS256')


def _normalize_gender(raw_gender):
    if raw_gender is None:
        return None
    gender = str(raw_gender).strip().upper()
    return gender or None


@app.route('/health', methods=['GET'])
def health_check():
    return jsonify({'status': 'healthy'}), 200


@app.route('/auth/phone-check', methods=['POST'])
def auth_phone_check():
    payload = request.get_json(silent=True) or {}
    phone = (payload.get('phone') or '').strip()

    if not phone:
        return jsonify({'error': 'phone is required'}), 400

    if not phone.isdigit():
        return jsonify({'error': 'Phone must contain digits only'}), 400

    connection = _get_db_connection()
    if connection is None:
        return jsonify({'error': 'Database connection unavailable'}), 503

    cursor = None
    try:
        cursor = connection.cursor(dictionary=True)
        cursor.execute(
            'SELECT 1 FROM user WHERE phone = %s AND is_active = 1 LIMIT 1',
            (int(phone),)
        )
        exists_any = cursor.fetchone() is not None

        cursor.execute(
            'SELECT 1 FROM user WHERE phone = %s AND user_type = %s AND is_active = 1 LIMIT 1',
            (int(phone), 'customer')
        )
        exists_customer = cursor.fetchone() is not None

        return jsonify({
            'exists': exists_customer,
            'exists_customer': exists_customer,
            'exists_any': exists_any,
            'otp_allowed': exists_customer,
        }), 200
    except Error as exc:
        logger.error(f'Phone check failed: {exc}')
        return jsonify({'error': 'Phone check failed'}), 500
    finally:
        if cursor is not None:
            cursor.close()


@app.route('/auth/otp-login', methods=['POST'])
def auth_otp_login():
    payload = request.get_json(silent=True) or {}
    phone = (payload.get('phone') or '').strip()
    mode = (payload.get('mode') or 'login').strip().lower()
    first_name = (payload.get('first_name') or 'User').strip() or 'User'
    last_name = (payload.get('last_name') or 'Customer').strip() or 'Customer'
    email = (payload.get('email') or '').strip() or None
    gender = _normalize_gender(payload.get('gender'))

    if not phone:
        return jsonify({'error': 'phone is required'}), 400

    if mode not in {'login', 'register'}:
        return jsonify({'error': 'mode must be login or register'}), 400

    if not phone.isdigit():
        return jsonify({'error': 'Phone must contain digits only'}), 400

    if mode == 'register' and not gender:
        gender = 'OTHER'

    if gender and gender not in ALLOWED_GENDERS:
        return jsonify({'error': 'gender must be MALE, FEMALE, or OTHER'}), 400

    connection = _get_db_connection()
    if connection is None:
        return jsonify({'error': 'Database connection unavailable'}), 503

    cursor = None
    try:
        cursor = connection.cursor(dictionary=True)
        cursor.execute(
            '''
            SELECT user_id, public_id, email, phone, user_type, created_at
            FROM user
            WHERE phone = %s AND user_type = %s AND is_active = 1
            LIMIT 1
            ''',
            (int(phone), 'customer')
        )
        user_row = cursor.fetchone()

        created_new_user = False

        if not user_row:
            if mode != 'register':
                return jsonify({'error': 'Customer not found'}), 404

            cursor.execute(
                'SELECT user_id, user_type, is_active FROM user WHERE phone = %s LIMIT 1',
                (int(phone),)
            )
            existing_row = cursor.fetchone()
            if existing_row:
                return jsonify({'error': 'Phone number is already registered'}), 409

            cursor.execute(
                'SELECT last_number FROM user_id_sequence WHERE user_type = %s FOR UPDATE',
                ('customer',)
            )
            seq_row = cursor.fetchone()
            if not seq_row:
                return jsonify({'error': 'User sequence not configured for customer'}), 500

            next_id = int(seq_row['last_number']) + 1
            public_id = f"CU{next_id:03d}"
            password_hash = _hash_password(uuid.uuid4().hex)

            cursor.execute(
                '''
                INSERT INTO user (public_id, email, phone, password_hash, user_type, is_active, created_at)
                VALUES (%s, %s, %s, %s, %s, %s, NOW())
                ''',
                (public_id, email, int(phone), password_hash, 'customer', 1)
            )
            user_id = cursor.lastrowid

            cursor.execute(
                'UPDATE user_id_sequence SET last_number = %s WHERE user_type = %s',
                (next_id, 'customer')
            )

            cursor.execute(
                '''
                INSERT INTO customer_profile (user_id, first_name, last_name, gender, is_phone_verified, is_email_verified, created_at)
                VALUES (%s, %s, %s, %s, %s, %s, NOW())
                ''',
                (user_id, first_name, last_name, gender or 'OTHER', 1, 1 if email else 0)
            )
            created_new_user = True

            cursor.execute(
                '''
                SELECT user_id, public_id, email, phone, user_type, created_at
                FROM user
                WHERE user_id = %s
                LIMIT 1
                ''',
                (user_id,)
            )
            user_row = cursor.fetchone()

        if user_row and not created_new_user:
            cursor.execute(
                'UPDATE customer_profile SET is_phone_verified = 1 WHERE user_id = %s',
                (user_row['user_id'],)
            )

        if created_new_user:
            connection.commit()
        else:
            connection.commit()

        cursor.execute(
            'SELECT first_name, last_name FROM customer_profile WHERE user_id = %s',
            (user_row['user_id'],)
        )
        profile_row = cursor.fetchone() or {}

        token = _create_jwt(user_row)

        return jsonify({
            'token': token,
            'user': {
                'user_id': user_row['user_id'],
                'public_id': user_row['public_id'],
                'phone': user_row['phone'],
                'user_type': user_row['user_type'],
                'email': user_row.get('email'),
                'firstName': profile_row.get('first_name'),
                'lastName': profile_row.get('last_name'),
                'created_at': user_row['created_at'],
            }
        }), 200
    except (Error, ValueError) as exc:
        if connection is not None:
            connection.rollback()
        logger.error(f'OTP login failed: {exc}')
        return jsonify({'error': 'OTP login failed'}), 500
    finally:
        if cursor is not None:
            cursor.close()


@app.route('/api/turfs', methods=['GET'])
def list_turfs():
    connection = _get_db_connection()
    if connection is None:
        return jsonify({'error': 'Database connection unavailable'}), 503

    cursor = None
    try:
        cursor = connection.cursor(dictionary=True)
        cursor.execute(
            '''
            SELECT
                t.turf_id,
                t.user_id,
                t.turf_name,
                t.turf_city,
                t.turf_state,
                t.turf_address,
                t.turf_pincode,
                t.turf_description,
                t.turf_phone,
                t.turf_email,
                t.turf_latitude,
                t.turf_longitude,
                t.is_active,
                t.verification_status,
                MIN(tp.price_per_hour) AS price_min,
                MAX(tp.price_per_hour) AS price_max,
                GROUP_CONCAT(DISTINCT ts.sport_id ORDER BY ts.sport_id SEPARATOR '||') AS sport_ids,
                GROUP_CONCAT(DISTINCT sc.sport_name ORDER BY sc.sport_name SEPARATOR '||') AS sports,
                GROUP_CONCAT(DISTINCT a.amenity_name ORDER BY a.amenity_name SEPARATOR '||') AS amenities
            FROM turf t
            LEFT JOIN turf_pricing tp
                ON tp.turf_id = t.turf_id AND tp.is_active = 1
            LEFT JOIN turf_sport ts
                ON ts.turf_id = t.turf_id AND ts.is_active = 1
            LEFT JOIN sport_category sc
                ON sc.sport_id = ts.sport_id AND sc.is_active = 1
            LEFT JOIN turf_amenity ta
                ON ta.turf_id = t.turf_id AND ta.is_active = 1
            LEFT JOIN amenity a
                ON a.amenity_id = ta.amenity_id AND a.is_active = 1
            WHERE t.is_active = 1
            GROUP BY t.turf_id
            ORDER BY t.turf_name
            '''
        )
        rows = cursor.fetchall() or []
        turfs = []
        for row in rows:
            turfs.append({
                'id': row['turf_id'],
                'name': row['turf_name'],
                'area': row['turf_city'],
                'city': row['turf_city'],
                'state': row['turf_state'],
                'location': row['turf_address'],
                'pincode': row['turf_pincode'],
                'description': row['turf_description'],
                'phone': row['turf_phone'],
                'email': row['turf_email'],
                'latitude': row['turf_latitude'],
                'longitude': row['turf_longitude'],
                'price_min': float(row['price_min']) if row['price_min'] is not None else None,
                'price_max': float(row['price_max']) if row['price_max'] is not None else None,
                'sports': _split_concat_list(row.get('sports')),
                'amenities': _split_concat_list(row.get('amenities')),
                'available': bool(row['is_active']),
                'verification_status': row['verification_status'],
            })

        return jsonify({'turfs': turfs}), 200
    except Error as exc:
        logger.error(f'Turf list failed: {exc}')
        return jsonify({'error': 'Failed to load turfs'}), 500
    finally:
        if cursor is not None:
            cursor.close()


@app.route('/api/turfs/<int:turf_id>', methods=['GET'])
def get_turf_details(turf_id):
    connection = _get_db_connection()
    if connection is None:
        return jsonify({'error': 'Database connection unavailable'}), 503

    cursor = None
    try:
        cursor = connection.cursor(dictionary=True)
        cursor.execute(
            '''
            SELECT
                t.turf_id,
                t.user_id,
                t.turf_name,
                t.turf_city,
                t.turf_state,
                t.turf_address,
                t.turf_pincode,
                t.turf_description,
                t.turf_phone,
                t.turf_email,
                t.turf_latitude,
                t.turf_longitude,
                t.is_active,
                t.verification_status,
                MIN(tp.price_per_hour) AS price_min,
                MAX(tp.price_per_hour) AS price_max,
                GROUP_CONCAT(DISTINCT ts.sport_id ORDER BY ts.sport_id SEPARATOR '||') AS sport_ids,
                GROUP_CONCAT(DISTINCT sc.sport_name ORDER BY sc.sport_name SEPARATOR '||') AS sports,
                GROUP_CONCAT(DISTINCT a.amenity_name ORDER BY a.amenity_name SEPARATOR '||') AS amenities
            FROM turf t
            LEFT JOIN turf_pricing tp
                ON tp.turf_id = t.turf_id AND tp.is_active = 1
            LEFT JOIN turf_sport ts
                ON ts.turf_id = t.turf_id AND ts.is_active = 1
            LEFT JOIN sport_category sc
                ON sc.sport_id = ts.sport_id AND sc.is_active = 1
            LEFT JOIN turf_amenity ta
                ON ta.turf_id = t.turf_id AND ta.is_active = 1
            LEFT JOIN amenity a
                ON a.amenity_id = ta.amenity_id AND a.is_active = 1
            WHERE t.turf_id = %s AND t.is_active = 1
            GROUP BY t.turf_id
            LIMIT 1
            ''',
            (turf_id,)
        )
        row = cursor.fetchone()
        if row is None:
            return jsonify({'error': 'Turf not found'}), 404

        turf = {
            'id': row['turf_id'],
            'operator_user_id': row.get('user_id'),
            'name': row['turf_name'],
            'area': row['turf_city'],
            'city': row['turf_city'],
            'state': row['turf_state'],
            'location': row['turf_address'],
            'pincode': row['turf_pincode'],
            'description': row['turf_description'],
            'phone': row['turf_phone'],
            'email': row['turf_email'],
            'latitude': row['turf_latitude'],
            'longitude': row['turf_longitude'],
            'price_min': float(row['price_min']) if row['price_min'] is not None else None,
            'price_max': float(row['price_max']) if row['price_max'] is not None else None,
            'sport_ids': _split_concat_list(row.get('sport_ids')),
            'sports': _split_concat_list(row.get('sports')),
            'amenities': _split_concat_list(row.get('amenities')),
            'available': bool(row['is_active']),
            'verification_status': row['verification_status'],
        }

        cursor.execute(
            '''
            SELECT day_of_week, start_time, end_time, price_per_hour, is_peak
            FROM turf_pricing
            WHERE turf_id = %s AND is_active = 1
            ORDER BY FIELD(day_of_week,
                'monday','tuesday','wednesday','thursday','friday','saturday','sunday'
            ), start_time
            ''',
            (turf_id,)
        )
        pricing_rows = cursor.fetchall() or []
        turf['pricing'] = [
            {
                'day_of_week': pr['day_of_week'],
                'start_time': str(pr['start_time']),
                'end_time': str(pr['end_time']),
                'price_per_hour': float(pr['price_per_hour']),
                'is_peak': bool(pr['is_peak']),
            }
            for pr in pricing_rows
        ]

        return jsonify({'turf': turf}), 200
    except Error as exc:
        logger.error(f'Turf details failed: {exc}')
        return jsonify({'error': 'Failed to load turf details'}), 500
    finally:
        if cursor is not None:
            cursor.close()


@app.route('/api/turfs/<int:turf_id>/availability', methods=['GET'])
def get_turf_availability(turf_id):
    date_str = (request.args.get('date') or '').strip()
    if not date_str:
        return jsonify({'error': 'date is required'}), 400

    connection = _get_db_connection()
    if connection is None:
        return jsonify({'error': 'Database connection unavailable'}), 503

    cursor = None
    try:
        cursor = connection.cursor(dictionary=True)
        cursor.execute(
            '''
            SELECT start_time, end_time, booking_status
            FROM turf_booking
            WHERE turf_id = %s
              AND booking_date = %s
              AND booking_status IN ('confirmed', 'completed')
            ORDER BY start_time
            ''',
            (turf_id, date_str)
        )
        rows = cursor.fetchall() or []
        booked = [
            {
                'start_time': str(row['start_time']),
                'end_time': str(row['end_time']),
                'status': row['booking_status'],
            }
            for row in rows
        ]
        return jsonify({'booked': booked}), 200
    except Error as exc:
        logger.error(f'Turf availability failed: {exc}')
        return jsonify({'error': 'Failed to load availability'}), 500
    finally:
        if cursor is not None:
            cursor.close()


@app.route('/register', methods=['GET', 'POST'])
def register_customer():
    if request.method == 'GET':
        return serve_customer_index()

    payload = request.get_json(silent=True) or {}
    first_name = (payload.get('first_name') or payload.get('firstName') or '').strip()
    last_name = (payload.get('last_name') or payload.get('lastName') or '').strip()
    phone = (payload.get('phone') or '').strip()
    email = (payload.get('email') or '').strip() or None
    password = payload.get('password') or ''
    gender = _normalize_gender(payload.get('gender'))

    if not first_name or not last_name or not phone or not password:
        return jsonify({'error': 'first_name, last_name, phone, and password are required'}), 400

    if len(password) < 8:
        return jsonify({'error': 'Password must be at least 8 characters long'}), 400

    if not phone.isdigit():
        return jsonify({'error': 'Phone must contain digits only'}), 400

    if not gender or gender not in ALLOWED_GENDERS:
        return jsonify({'error': 'gender must be MALE, FEMALE, or OTHER'}), 400

    connection = _get_db_connection()
    if connection is None:
        return jsonify({'error': 'Database connection unavailable'}), 503

    cursor = None
    try:
        cursor = connection.cursor(dictionary=True)
        cursor.execute(
            'SELECT 1 FROM user WHERE phone = %s AND user_type = %s LIMIT 1',
            (int(phone), 'customer')
        )
        if cursor.fetchone():
            return jsonify({'error': 'Customer already registered with this phone'}), 409

        if email:
            cursor.execute(
                'SELECT 1 FROM user WHERE email = %s AND user_type = %s LIMIT 1',
                (email, 'customer')
            )
            if cursor.fetchone():
                return jsonify({'error': 'Customer already registered with this email'}), 409

        cursor.execute(
            'SELECT last_number FROM user_id_sequence WHERE user_type = %s FOR UPDATE',
            ('customer',)
        )
        seq_row = cursor.fetchone()
        if not seq_row:
            return jsonify({'error': 'User sequence not configured for customer'}), 500

        next_id = int(seq_row['last_number']) + 1
        public_id = f"CU{next_id:03d}"
        password_hash = _hash_password(password)

        cursor.execute(
            '''
            INSERT INTO user (public_id, email, phone, password_hash, user_type, is_active, created_at)
            VALUES (%s, %s, %s, %s, %s, %s, NOW())
            ''',
            (public_id, email, int(phone), password_hash, 'customer', 1)
        )
        user_id = cursor.lastrowid

        cursor.execute(
            'UPDATE user_id_sequence SET last_number = %s WHERE user_type = %s',
            (next_id, 'customer')
        )

        cursor.execute(
            '''
            INSERT INTO customer_profile (user_id, first_name, last_name, gender, is_phone_verified, is_email_verified, created_at)
            VALUES (%s, %s, %s, %s, %s, %s, NOW())
            ''',
            (user_id, first_name, last_name, gender, 0, 1 if email else 0)
        )

        connection.commit()
        return jsonify({
            'success': True,
            'user_id': user_id,
            'user_type': 'customer',
        }), 201
    except Error as exc:
        if connection is not None:
            connection.rollback()
        logger.error(f'Customer registration failed: {exc}')
        return jsonify({'error': 'Failed to register customer'}), 500
    finally:
        if cursor is not None:
            cursor.close()


@app.route('/login', methods=['GET', 'POST'])
def login_customer():
    if request.method == 'GET':
        return serve_customer_index()

    payload = request.get_json(silent=True) or {}
    phone = (payload.get('phone') or '').strip()
    password = payload.get('password') or ''

    if not phone or not password:
        return jsonify({'error': 'phone and password are required'}), 400

    if not phone.isdigit():
        return jsonify({'error': 'Phone must contain digits only'}), 400

    connection = _get_db_connection()
    if connection is None:
        return jsonify({'error': 'Database connection unavailable'}), 503

    cursor = None
    try:
        cursor = connection.cursor(dictionary=True)
        cursor.execute(
            '''
            SELECT user_id, phone, password_hash, user_type, created_at
            FROM user
            WHERE phone = %s AND user_type = %s AND is_active = 1
            LIMIT 1
            ''',
            (int(phone), 'customer')
        )
        user_row = cursor.fetchone()
        if not user_row:
            return jsonify({'error': 'Invalid credentials'}), 401

        stored_hash = user_row.get('password_hash') or ''
        if not stored_hash or not bcrypt.checkpw(password.encode('utf-8'), stored_hash.encode('utf-8')):
            return jsonify({'error': 'Invalid credentials'}), 401

        return jsonify({
            'user_id': user_row['user_id'],
            'phone': user_row['phone'],
            'user_type': user_row['user_type'],
            'created_at': user_row['created_at'],
        }), 200
    except Error as exc:
        logger.error(f'Customer login failed: {exc}')
        return jsonify({'error': 'Login failed'}), 500
    finally:
        if cursor is not None:
            cursor.close()


@app.route('/')
def serve_customer_index():
    proxy_response = _proxy_to_dev_server(_get_proxy_path())
    if proxy_response is not None:
        return proxy_response

    customer_build_index = CUSTOMER_FRONTEND_PATH / 'index.html'
    if customer_build_index.exists():
        return send_from_directory(str(CUSTOMER_FRONTEND_PATH), 'index.html')

    logger.warning("Customer app build not found. Run 'npm run build' in Frontend/Turf/turf-website/")
    return jsonify({'message': 'PlayIndia Customer App', 'status': 'development_mode', 'build_needed': True}), 200


@app.route('/<path:filename>')
def serve_customer_public_file(filename):
    proxy_response = _proxy_to_dev_server(_get_proxy_path())
    if proxy_response is not None:
        return proxy_response

    public_files = {
        'manifest.json',
        'favicon.ico',
        'logo192.png',
        'logo512.png',
        'robots.txt',
    }
    if filename in public_files:
        return send_from_directory(str(CUSTOMER_FRONTEND_PATH), filename)

    if filename.startswith('api/') or filename.startswith('health'):
        return {'error': 'Not found'}, 404

    customer_build_index = CUSTOMER_FRONTEND_PATH / 'index.html'
    if customer_build_index.exists():
        return send_from_directory(str(CUSTOMER_FRONTEND_PATH), 'index.html')

    return jsonify({'message': 'PlayIndia Customer App', 'status': 'development_mode', 'build_needed': True}), 200


@app.route('/<path:path>')
def serve_static(path):
    return serve_customer_public_file(path)


@app.errorhandler(404)
def not_found(error):
    if request.path.startswith('/api/') or request.path.startswith('/health'):
        return jsonify({'error': 'Endpoint not found'}), 404

    proxy_response = _proxy_to_dev_server(_get_proxy_path())
    if proxy_response is not None:
        return proxy_response

    customer_build_index = CUSTOMER_FRONTEND_PATH / 'index.html'
    if customer_build_index.exists():
        return send_from_directory(str(CUSTOMER_FRONTEND_PATH), 'index.html'), 200

    return jsonify({'message': 'PlayIndia Customer App', 'status': 'development_mode', 'build_needed': True}), 200


@app.errorhandler(405)
def method_not_allowed(error):
    return jsonify({'error': 'Method not allowed'}), 405


@app.errorhandler(500)
def internal_error(error):
    logger.error(f'Internal server error: {str(error)}')
    return jsonify({'error': 'Internal server error'}), 500


if __name__ == '__main__':
    port = int(os.getenv('CUSTOMER_PORT', 5001))
    debug = os.getenv('DEBUG', 'True').lower() == 'true'
    logger.info(f'Starting customer_service on port {port} (debug={debug})')
    app.run(host='0.0.0.0', port=port, debug=debug)
