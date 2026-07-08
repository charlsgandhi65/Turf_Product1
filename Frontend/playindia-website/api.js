/**
 * PlayIndia API Connection Module
 * Single file to handle all backend API calls
 */

// API Configuration
const getAdminApiBaseUrl = () => {
    if (window.ADMIN_API_BASE_URL) {
        return window.ADMIN_API_BASE_URL;
    }

    if (window.APP_CONFIG && window.APP_CONFIG.ADMIN_API_BASE_URL) {
        return window.APP_CONFIG.ADMIN_API_BASE_URL;
    }

    return window.location.origin;
};

const API_CONFIG = {
    BASE_URL: getAdminApiBaseUrl(),
    ENDPOINTS: {
        REGISTER: '/register',
        LOGIN: '/login',
        ADMIN_LOGIN: '/admin-login',
        PROFILE: '/profile',
        HEALTH: '/health',
        CREATE_ADMIN: '/create-admin'
    }
};

// Token Management
const TokenManager = {
    set: (token) => {
        sessionStorage.setItem('authToken', token);
    },
    get: () => {
        return sessionStorage.getItem('authToken');
    },
    remove: () => {
        sessionStorage.removeItem('authToken');
    }
};

// User Session Management
const SessionManager = {
    setUser: (userData) => {
        sessionStorage.setItem('user', JSON.stringify(userData));
    },
    getUser: () => {
        const user = sessionStorage.getItem('user');
        return user ? JSON.parse(user) : null;
    },
    clear: () => {
        sessionStorage.removeItem('user');
        TokenManager.remove();
        sessionStorage.removeItem('isLoggedIn');
        sessionStorage.removeItem('adminUsername');
    },
    isLoggedIn: () => {
        return !!TokenManager.get() || sessionStorage.getItem('isLoggedIn') === 'true';
    }
};

/**
 * Register a new user
 * @param {Object} userData - User registration data
 * @param {string} userData.phone - Phone number (required)
 * @param {string} userData.email - Email address (required for operator/admin, optional for customer)
 * @param {string} userData.password - Password (required, min 8 chars)
 * @param {string} userData.user_type - User type: customer, operator, operator_admin, super_admin
 * @returns {Promise<Object>} Response data
 */
async function register(userData) {
    try {
        const response = await fetch(`${API_CONFIG.BASE_URL}${API_CONFIG.ENDPOINTS.REGISTER}`, {
            method: 'POST',
            headers: {
                'Content-Type': 'application/json'
            },
            body: JSON.stringify(userData)
        });

        const data = await response.json();

        if (!response.ok) {
            throw new Error(data.error || `HTTP error! status: ${response.status}`);
        }

        return {
            success: true,
            data: data
        };
    } catch (error) {
        console.error('Registration error:', error);
        return {
            success: false,
            error: error.message
        };
    }
}

/**
 * Create Operations Admin
 * This endpoint will insert into: user, admin_profile, admin_role_mapping tables
 * The role_id will be set to 0 (OPERATIONS_ADMIN) on the backend
 * @param {Object} adminData - Admin data
 * @param {string} adminData.role - Role (superadmin, operational_admin)
 * @param {string} adminData.email - Email address (required)
 * @param {string} adminData.phone - Phone number (required)
 * @param {string} adminData.password - Password (required, min 8 chars)
 * @param {string} adminData.admin_username - Admin username (required)
 * @returns {Promise<Object>} Response data
 */
async function createAdmin(adminData) {
    try {
        const response = await fetch(`${API_CONFIG.BASE_URL}${API_CONFIG.ENDPOINTS.CREATE_ADMIN}`, {
            method: 'POST',
            headers: {
                'Content-Type': 'application/json'
            },
            body: JSON.stringify(adminData)
        });

        const data = await response.json();

        if (!response.ok) {
            throw new Error(data.error || `HTTP error! status: ${response.status}`);
        }

        return {
            success: true,
            data: data
        };
    } catch (error) {
        console.error('Create admin error:', error);
        return {
            success: false,
            error: error.message
        };
    }
}

/**
 * Login Super Admin
 * @param {string} email - Admin email
 * @param {string} password - Password
 * @returns {Promise<Object>} Response with token and user data
 */
async function adminLogin(email, password) {
    try {
        const response = await fetch(`${API_CONFIG.BASE_URL}${API_CONFIG.ENDPOINTS.ADMIN_LOGIN}`, {
            method: 'POST',
            headers: {
                'Content-Type': 'application/json'
            },
            body: JSON.stringify({ email, password })
        });

        const data = await response.json();

        if (!response.ok) {
            throw new Error(data.error || 'Invalid credentials');
        }

        // Store token and user data
        if (data.token) {
            TokenManager.set(data.token);
        }
        
        SessionManager.setUser({
            user_id: data.user_id,
            admin_username: data.admin_username || data.email,
            phone: data.phone,
            email: data.email,
            user_type: data.user_type,
            role_id: data.role_id || 1  // Default to 1 for super_admin
        });
        
        // Compatibility with existing sessionStorage usage
        sessionStorage.setItem('isLoggedIn', 'true');
        sessionStorage.setItem('adminUsername', data.admin_username || data.email);
        
        // Store adminData for profile page
        sessionStorage.setItem('adminData', JSON.stringify({
            user_id: data.user_id,
            admin_username: data.admin_username,
            email: data.email || '',
            user_type: data.user_type,
            role_id: data.role_id || 1,  // Default to 1 for super_admin
            phone: data.phone,
            created_at: data.created_at || null
        }));

        return {
            success: true,
            data: data
        };
    } catch (error) {
        console.error('Admin login error:', error);
        return {
            success: false,
            error: error.message
        };
    }
}

/**
 * Login user
 * @param {string} phone - Phone number
 * @param {string} password - Password
 * @returns {Promise<Object>} Response with token and user data
 */
async function login(phone, password) {
    try {
        const response = await fetch(`${API_CONFIG.BASE_URL}${API_CONFIG.ENDPOINTS.LOGIN}`, {
            method: 'POST',
            headers: {
                'Content-Type': 'application/json'
            },
            body: JSON.stringify({ phone, password })
        });

        const data = await response.json();

        if (!response.ok) {
            throw new Error(data.error || 'Invalid credentials');
        }

        // Store token and user data
        if (data.token) {
            TokenManager.set(data.token);
        }
        
        SessionManager.setUser({
            user_id: data.user_id,
            user_type: data.user_type,
            phone: phone
        });
        
        // Compatibility with existing sessionStorage usage
        sessionStorage.setItem('isLoggedIn', 'true');
        sessionStorage.setItem('adminUsername', phone);

        return {
            success: true,
            data: data
        };
    } catch (error) {
        console.error('Login error:', error);
        return {
            success: false,
            error: error.message
        };
    }
}

/**
 * Get user profile (requires authentication)
 * @returns {Promise<Object>} User profile data
 */
async function getProfile() {
    try {
        const token = TokenManager.get();
        
        if (!token) {
            throw new Error('No authentication token found');
        }

        const response = await fetch(`${API_CONFIG.BASE_URL}${API_CONFIG.ENDPOINTS.PROFILE}`, {
            method: 'GET',
            headers: {
                'Authorization': `Bearer ${token}`,
                'Content-Type': 'application/json'
            }
        });

        const data = await response.json();

        if (!response.ok) {
            if (response.status === 401) {
                // Token expired or invalid
                SessionManager.clear();
                throw new Error('Session expired. Please login again.');
            }
            throw new Error(data.error || 'Failed to fetch profile');
        }

        return {
            success: true,
            data: data
        };
    } catch (error) {
        console.error('Profile fetch error:', error);
        return {
            success: false,
            error: error.message
        };
    }
}

/**
 * Logout user
 */
function logout() {
    SessionManager.clear();
    window.location.href = 'super_admin_login.html';
}

/**
 * Check server health
 * @returns {Promise<Object>} Server health status
 */
async function checkHealth() {
    try {
        const response = await fetch(`${API_CONFIG.BASE_URL}${API_CONFIG.ENDPOINTS.HEALTH}`);
        const data = await response.json();
        
        return {
            success: response.ok,
            data: data
        };
    } catch (error) {
        return {
            success: false,
            error: 'Server is not reachable'
        };
    }
}

/**
 * Helper function to handle API errors and show user-friendly messages
 * @param {string} error - Error message
 * @returns {string} User-friendly error message
 */
function getUserFriendlyError(error) {
    const errorMap = {
        'Failed to fetch': 'Unable to connect to server. Please check if the server is running.',
        'Token has expired': 'Your session has expired. Please login again.',
        'Invalid token': 'Invalid session. Please login again.',
        'Token is missing': 'Please login to continue.',
        'Invalid credentials': 'Incorrect phone number or password.',
        'User with this phone number or email already exists': 'An account with this phone number or email already exists.'
    };

    return errorMap[error] || error;
}

// Export for use in HTML files
// Functions are already globally available when this script is loaded
