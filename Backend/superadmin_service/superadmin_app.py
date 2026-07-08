import logging
import os
import uuid
from pathlib import Path

from flask import Flask, jsonify, redirect, request, send_from_directory
from flask_cors import CORS
import bcrypt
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
    handlers=[logging.FileHandler('superadmin_service.log'), logging.StreamHandler()],
)
logger = logging.getLogger(__name__)

from db import db_connection, init_db_connection

ROOT_DIR = BACKEND_DIR.parent
ADMIN_FRONTEND_PATH = ROOT_DIR / 'Frontend' / 'playindia-website'

app = Flask(__name__, static_folder=str(ADMIN_FRONTEND_PATH), static_url_path='/admin-static')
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


@app.route('/health', methods=['GET'])
def health_check():
    return jsonify({'status': 'healthy'}), 200


@app.route('/dashboard-stats', methods=['GET'])
def dashboard_stats():
    connection = _get_db_connection()
    if connection is None:
        return jsonify({'error': 'Database connection unavailable'}), 503

    cursor = None
    try:
        cursor = connection.cursor(dictionary=True)
        cursor.execute(
            '''
            SELECT
                (SELECT COALESCE(SUM(gross_amount), 0) FROM turf_payment) AS total_revenue,
                (SELECT COALESCE(SUM(platform_fee), 0) FROM turf_payment) AS platform_earnings,
                (SELECT COALESCE(SUM(total_operator_amount), 0) FROM turf_settlement) AS total_payouts,
                (SELECT COUNT(1) FROM user WHERE is_active = 1 AND public_id LIKE 'OP%') AS active_operators
            '''
        )
        row = cursor.fetchone() or {}

        return jsonify({
            'total_revenue': float(row.get('total_revenue') or 0),
            'platform_earnings': float(row.get('platform_earnings') or 0),
            'total_payouts': float(row.get('total_payouts') or 0),
            'active_operators': int(row.get('active_operators') or 0),
        }), 200
    except Error as exc:
        logger.error(f'Dashboard stats failed: {exc}')
        return jsonify({'error': 'Failed to load dashboard stats'}), 500
    finally:
        if cursor is not None:
            cursor.close()


# Create Admin page
@app.route('/create-admin', methods=['POST'])
def create_admin():
    payload = request.get_json(silent=True) or {}
    role = (payload.get('role') or payload.get('user_type') or '').strip()
    email = (payload.get('email') or '').strip()
    phone = (payload.get('phone') or '').strip()
    admin_username = (payload.get('admin_username') or '').strip()
    password = payload.get('password') or ''

    if not role or not email or not phone or not admin_username or not password:
        return jsonify({'error': 'role, email, phone, admin_username, and password are required'}), 400

    if len(password) < 8:
        return jsonify({'error': 'Password must be at least 8 characters long'}), 400

    if role not in {'superadmin', 'operational_admin'}:
        return jsonify({'error': 'Invalid role'}), 400

    if not phone.isdigit():
        return jsonify({'error': 'Phone must contain digits only'}), 400

    connection = _get_db_connection()
    if connection is None:
        return jsonify({'error': 'Database connection unavailable'}), 503

    cursor = None
    try:
        cursor = connection.cursor(dictionary=True)

        cursor.execute(
            'SELECT 1 FROM admin_profile WHERE admin_username = %s',
            (admin_username,)
        )
        if cursor.fetchone():
            return jsonify({'error': 'Admin username already exists'}), 409

        if role != 'superadmin':
            public_id = str(uuid.uuid4())
        else:
            cursor.execute(
                'SELECT last_number FROM user_id_sequence WHERE user_type = %s FOR UPDATE',
                ('superadmin',)
            )
            seq_row = cursor.fetchone()
            if not seq_row:
                return jsonify({'error': 'User sequence not configured for superadmin'}), 500

            next_number = int(seq_row['last_number']) + 1
            public_id = f"SA{next_number:03d}"

        password_hash = _hash_password(password)

        cursor.execute(
            '''
            INSERT INTO user (public_id, email, phone, password_hash, user_type, is_active, created_at)
            VALUES (%s, %s, %s, %s, %s, %s, NOW())
            ''',
            (public_id, email, int(phone), password_hash, role, 1)
        )
        user_id = cursor.lastrowid

        if role == 'superadmin':
            cursor.execute(
                'UPDATE user_id_sequence SET last_number = %s WHERE user_type = %s',
                (next_number, 'superadmin')
            )

        cursor.execute(
            '''
            INSERT INTO admin_profile (user_id, admin_username, is_active, updated_at, created_at)
            VALUES (%s, %s, %s, NOW(), NOW())
            ''',
            (user_id, admin_username, 1)
        )

        connection.commit()
        return jsonify({
            'success': True,
            'user_id': user_id,
            'admin_username': admin_username,
            'user_type': role,
        }), 201
    except Error as exc:
        if connection is not None:
            connection.rollback()
        logger.error(f'Create admin failed: {exc}')
        return jsonify({'error': 'Failed to create admin'}), 500
    finally:
        if cursor is not None:
            cursor.close()


# Super Admin Login page
@app.route('/admin-login', methods=['POST'])
def admin_login():
    payload = request.get_json(silent=True) or {}
    email = (payload.get('email') or '').strip()
    password = payload.get('password') or ''

    if not email or not password:
        return jsonify({'error': 'email and password are required'}), 400

    connection = _get_db_connection()
    if connection is None:
        return jsonify({'error': 'Database connection unavailable'}), 503

    cursor = None
    try:
        cursor = connection.cursor(dictionary=True)
        cursor.execute(
            '''
            SELECT user_id, email, phone, password_hash, user_type, created_at
            FROM user
            WHERE email = %s AND user_type = %s AND is_active = 1
            LIMIT 1
            ''',
            (email, 'superadmin')
        )
        user_row = cursor.fetchone()
        if not user_row:
            return jsonify({'error': 'Invalid credentials'}), 401

        stored_hash = user_row.get('password_hash') or ''
        is_bcrypt = stored_hash.startswith('$2a$') or stored_hash.startswith('$2b$') or stored_hash.startswith('$2y$')

        if not stored_hash:
            return jsonify({'error': 'Invalid credentials'}), 401

        if is_bcrypt:
            if not bcrypt.checkpw(password.encode('utf-8'), stored_hash.encode('utf-8')):
                return jsonify({'error': 'Invalid credentials'}), 401
        else:
            # Legacy/plaintext fallback: allow login if it matches, then upgrade to bcrypt.
            if stored_hash != password:
                return jsonify({'error': 'Invalid credentials'}), 401

            new_hash = _hash_password(password)
            cursor.execute(
                'UPDATE user SET password_hash = %s WHERE user_id = %s',
                (new_hash, user_row['user_id'])
            )

        cursor.execute(
            'SELECT admin_username FROM admin_profile WHERE user_id = %s',
            (user_row['user_id'],)
        )
        admin_profile = cursor.fetchone() or {}

        return jsonify({
            'user_id': user_row['user_id'],
            'admin_username': admin_profile.get('admin_username'),
            'email': user_row['email'],
            'phone': user_row['phone'],
            'user_type': user_row['user_type'],
            'created_at': user_row['created_at'],
        }), 200
    except Error as exc:
        logger.error(f'Admin login failed: {exc}')
        return jsonify({'error': 'Login failed'}), 500
    finally:
        if cursor is not None:
            cursor.close()


@app.route('/')
def serve_admin_root():
    return redirect('/admin/')


@app.route('/admin')
def serve_admin():
    return redirect('/admin/')


@app.route('/admin/')
def serve_admin_index():
    return send_from_directory(str(ADMIN_FRONTEND_PATH), 'super_admin_login.html')


@app.route('/admin/<path:path>')
def serve_admin_file(path):
    try:
        return send_from_directory(str(ADMIN_FRONTEND_PATH), path)
    except Exception:
        return send_from_directory(str(ADMIN_FRONTEND_PATH), 'super_admin_login.html')


@app.route('/<path:path>')
def serve_static(path):
    if path.startswith('api/') or path.startswith('health'):
        return {'error': 'Not found'}, 404

    return send_from_directory(str(ADMIN_FRONTEND_PATH), 'super_admin_login.html')


@app.errorhandler(404)
def not_found(error):
    if request.path.startswith('/api/') or request.path.startswith('/health'):
        return jsonify({'error': 'Endpoint not found'}), 404
    return send_from_directory(str(ADMIN_FRONTEND_PATH), 'super_admin_login.html'), 200


@app.errorhandler(405)
def method_not_allowed(error):
    return jsonify({'error': 'Method not allowed'}), 405


@app.errorhandler(500)
def internal_error(error):
    logger.error(f'Internal server error: {str(error)}')
    return jsonify({'error': 'Internal server error'}), 500


if __name__ == '__main__':
    port = int(os.getenv('SUPERADMIN_PORT', 5002))
    debug = os.getenv('DEBUG', 'True').lower() == 'true'
    logger.info(f'Starting superadmin_service on port {port} (debug={debug})')
    app.run(host='0.0.0.0', port=port, debug=debug)