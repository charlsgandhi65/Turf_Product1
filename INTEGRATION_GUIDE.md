# PlayIndia Turf - Integration & Deployment Guide

## Project Structure

```
Product/
├── Backend/                    # Flask servers
│   ├── customer_service/      # Customer server
│   ├── superadmin_service/    # Superadmin server
│   ├── requirements.txt
│   └── server.py              # Deprecated entrypoint
│
└── Frontend/
    ├── playindia-website/     # Admin Dashboard
    │
    └── Turf/
        └── turf-website/      # Customer App (React)
            ├── src/
            ├── public/
            ├── build/         # Production build (generated after npm run build)
            ├── .env
            └── .env.example
```

## Setup Instructions

### 1. Backend Setup

```bash
cd Backend
pip install -r requirements.txt

# Configure .env files
cp .env.example customer_service/.env
cp .env.example superadmin_service/.env

# Run the servers
python customer_service/customer_app.py
python superadmin_service/superadmin_app.py
```

Servers run on:
- Customer server: `http://localhost:5001`
- Superadmin server: `http://localhost:5002`

### 2. Frontend - Development

```bash
cd Frontend/Turf/turf-website

# Install dependencies
npm install

# Create .env from template
cp .env.example .env

# Start development server (runs on port 3000)
npm start
```

### 3. Frontend - Production Build

```bash
cd Frontend/Turf/turf-website

# Build for production
npm run build
```

## Integration Notes

- Database-backed APIs have been removed.
- Servers only expose `/health` and static assets.

## Running in Production

```bash
python customer_service/customer_app.py
python superadmin_service/superadmin_app.py
```

Access:
- Customer app: `http://localhost:3000/` (dev)
- Customer server: `http://localhost:5001/`
- Admin dashboard: `http://localhost:5002/admin/`

## Troubleshooting

### CORS Issues
- Check Flask CORS configuration
- Verify `ALLOWED_ORIGINS` in .env

### 404 in Production
- Ensure React build folder exists
- Check static folder path in the customer server
