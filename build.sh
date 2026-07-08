#!/bin/bash
# PlayIndia - Build & Deploy Script for Unix/Linux/Mac
# This script builds the React app and prepares for production

set -e  # Exit on any error

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo ""
echo "===================================="
echo "PlayIndia - Production Build Script"
echo "===================================="
echo ""

# Set paths
BACKEND_DIR="$(pwd)/Backend"
FRONTEND_DIR="$(pwd)/Frontend/Turf/turf-website"

echo -e "[${BLUE}1${NC}] Checking directories..."
if [ ! -d "$FRONTEND_DIR" ]; then
    echo -e "${RED}ERROR: Frontend directory not found${NC}: $FRONTEND_DIR"
    exit 1
fi

if [ ! -d "$BACKEND_DIR" ]; then
    echo -e "${RED}ERROR: Backend directory not found${NC}: $BACKEND_DIR"
    exit 1
fi
echo -e "[${GREEN}OK${NC}] Directories found"

echo ""
echo -e "[${BLUE}2${NC}] Checking Node.js installation..."
if ! command -v node &> /dev/null; then
    echo -e "${RED}ERROR: Node.js is not installed${NC}"
    echo "Please install Node.js from https://nodejs.org/"
    exit 1
fi
echo -e "[${GREEN}OK${NC}] Node.js found:"
node --version

echo ""
echo -e "[${BLUE}3${NC}] Navigate to Frontend..."
cd "$FRONTEND_DIR"

echo ""
echo -e "[${BLUE}4${NC}] Installing dependencies (this may take a few minutes)..."
npm install
echo -e "[${GREEN}OK${NC}] Dependencies installed"

echo ""
echo -e "[${BLUE}5${NC}] Building React app for production..."
npm run build
echo -e "[${GREEN}OK${NC}] Build completed"

echo ""
echo -e "[${BLUE}6${NC}] Verifying build output..."
if [ ! -f "$FRONTEND_DIR/build/index.html" ]; then
    echo -e "${RED}ERROR: Build output not found${NC}"
    exit 1
fi
echo -e "[${GREEN}OK${NC}] Build verified"

echo ""
echo "===================================="
echo -e "${GREEN}Build Successful!${NC}"
echo "===================================="
echo ""
echo "Next Steps:"
echo "1. Update .env files in Backend/customer_service and Backend/superadmin_service if needed"
echo "2. Start the servers:"
echo "   cd Backend/customer_service"
echo "   python customer_app.py"
echo "   cd ../superadmin_service"
echo "   python superadmin_app.py"
echo ""
echo "3. Access the app:"
echo "   Customer:  http://localhost:5001"
echo "   Admin:     http://localhost:5002/admin/"
echo ""
