import logging
import os

import mysql.connector
from mysql.connector import Error

logger = logging.getLogger(__name__)


def _build_db_config():
    return {
        'host': os.getenv('DB_HOST', 'localhost'),
        'port': int(os.getenv('DB_PORT', '3306')),
        'database': os.getenv('DB_NAME', 'turf2'),
        'user': os.getenv('DB_USER', 'root'),
        'password': os.getenv('DB_PASSWORD', ''),
    }


def init_db_connection():
    try:
        connection = mysql.connector.connect(**_build_db_config())
        if connection.is_connected():
            logger.info('Superadmin DB connection established')
        return connection
    except Error as exc:
        logger.error(f'Superadmin DB connection failed: {exc}')
        return None


db_connection = init_db_connection()
