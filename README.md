# PlayIndia - Turf Booking Platform

A complete, production-ready turf booking platform with separate admin dashboard and customer application.

## 📋 Overview

**PlayIndia** is a multi-module platform for booking sports turfs (cricket, badminton, football, etc.) with:

- **Customer Module** (React SPA) - Browse and book turfs
- **Admin Module** (HTML/CSS/JS) - Financial management and operations
- **Servers** (Flask) - Separate customer and superadmin services

---

## 🚀 Quick Start

- Development and production steps are in [QUICK_START.md](QUICK_START.md) and [PRODUCTION_BUILD_GUIDE.md](PRODUCTION_BUILD_GUIDE.md).

---

## 📁 Project Structure

```
Product/
│
├── Backend/                           # Flask servers
│   ├── customer_service/             # Customer server
│   ├── superadmin_service/           # Superadmin server
│   ├── server.py                     # Deprecated entrypoint
│   ├── requirements.txt              # Python dependencies
│   ├── .env.example                  # Environment template
│
├── Frontend/
│   ├── playindia-website/            # Admin dashboard (existing)
│   │   ├── index.html
│   │   ├── super_admin_login.html
│   │   ├── dashboard.html
│   │   └── [other admin pages]
│   │
│   └── Turf/                         # Customer app (React - NEW)
│       └── turf-website/
│           ├── src/
│           │   ├── services/api.js       # API Service Layer
│           │   ├── components/
│           │   │   ├── AuthContext.js    # Auth state management
│           │   │   ├── Login.js
│           │   │   ├── Register.js
│           │   │   ├── BookTurf.js
│           │   │   ├── MyBookings.js
│           │   │   ├── PaymentGateway.js
│           │   │   └── [other components]
│           │   ├── App.js
│           │   └── index.js
│           ├── build/                    # Production build (generated)
│           ├── package.json
│           ├── .env                      # Frontend config
│           └── .env.example
│
├── build.sh                          # Build script (Linux/Mac)
├── build.bat                         # Build script (Windows)
├── INTEGRATION_GUIDE.md             # Integration documentation
├── PRODUCTION_BUILD_GUIDE.md        # Deployment guide
└── README.md                        # This file
```

---

## 🏗️ Architecture

```
┌─────────────────────────────────────────────┐
│         Web Browsers                        │
├─────────────────────────────────────────────┤
│ Customer App (React)  │  Admin Dashboard    │
│ :3000 (dev)          │  :5002/admin        │
├─────────────────────────────────────────────┤
│ Customer Server (port 5001)                 │
│ ├─ Static customer app                       │
│ └─ Health check                              │
├─────────────────────────────────────────────┤
│ Superadmin Server (port 5002)               │
│ ├─ Static admin dashboard                    │
│ └─ Health check                              │
└─────────────────────────────────────────────┘
```

---

## 📚 Documentation

- [QUICK_START.md](QUICK_START.md) - Development and local run steps
- [PRODUCTION_BUILD_GUIDE.md](PRODUCTION_BUILD_GUIDE.md) - Production build and deploy steps
- [INTEGRATION_GUIDE.md](INTEGRATION_GUIDE.md) - Integration notes
- [Backend/README.md](Backend/README.md) - Server details

---

## License

This project is private and for Navrachana University Minor Project.
