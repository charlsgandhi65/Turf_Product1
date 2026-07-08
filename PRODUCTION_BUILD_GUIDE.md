# PlayIndia - Production Build & Deployment Guide

## Build React App
```bash
cd Frontend/Turf/turf-website
npm install
npm run build
```

## Run Servers
```bash
cd Backend/customer_service
python customer_app.py

cd ../superadmin_service
python superadmin_app.py
```

## Environment Notes
- Configure `Backend/customer_service/.env` and `Backend/superadmin_service/.env`.
- Set `ALLOWED_ORIGINS` to your frontend URLs.

## Access
- Customer server: `http://localhost:5001/`
- Admin dashboard: `http://localhost:5002/admin/`

