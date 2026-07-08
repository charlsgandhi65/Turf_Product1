# PlayIndia - Quick Start

## Development (Parallel Servers)

```bash
# Terminal 1 - Customer Server
cd Backend/customer_service
python customer_app.py
# Runs on http://localhost:5001

# Terminal 2 - Superadmin Server
cd Backend/superadmin_service
python superadmin_app.py
# Runs on http://localhost:5002

# Terminal 3 - Frontend  
cd Frontend/Turf/turf-website
npm start
# Runs on http://localhost:3000
```

Access:
- Customer App: `http://localhost:3000`
- Customer Server: `http://localhost:5001/`
- Admin Dashboard: `http://localhost:5002/admin/`

---

## Production (Two Servers)

```bash
# Build React app
cd Frontend/Turf/turf-website
npm install
npm run build

# Run customer server
cd Backend/customer_service
python customer_app.py
# Runs on http://localhost:5001

# Run superadmin server
cd Backend/superadmin_service
python superadmin_app.py
# Runs on http://localhost:5002
```

Access:
- Customer App: `http://localhost:3000/` (dev)
- Customer Server: `http://localhost:5001/`
- Admin Dashboard: `http://localhost:5002/admin/`

## Health Checks

```bash
curl http://localhost:5001/health
curl http://localhost:5002/health
```
