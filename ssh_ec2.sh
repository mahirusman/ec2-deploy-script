#!/bin/bash

# ============================================
# Generic Deploy Script (Develop / Staging)
# --------------------------------------------
# ✅ Uses env vars / placeholders for server + key
#
# Usage:
#   ./deploy.sh develop
#   ./deploy.sh staging
#
# Required environment variables (set locally):
#   SSH_KEY_PATH   -> path to your .pem/.key file
#   SSH_USER       -> SSH username (e.g., ubuntu)
#   SSH_HOST       -> server hostname or IP (e.g., ec2-x-x-x-x.region.compute.amazonaws.com)
#
# Example:
#   export SSH_KEY_PATH="~/.ssh/my_server_key.pem"
#   export SSH_USER="ubuntu"
#   export SSH_HOST="ec2-xx-xx-xx-xx.region.compute.amazonaws.com"
#   ./deploy.sh staging
# ============================================

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Get mode from argument, default to develop
MODE=${1:-develop}

# Validate mode
if [[ "$MODE" != "develop" && "$MODE" != "staging" ]]; then
  echo -e "${RED}❌ Invalid mode: $MODE${NC}"
  echo -e "${YELLOW}Usage: $0 [develop|staging]${NC}"
  exit 1
fi

# Ensure required env vars are set (prevents hardcoding secrets)
if [[ -z "${SSH_KEY_PATH}" || -z "${SSH_USER}" || -z "${SSH_HOST}" ]]; then
  echo -e "${RED}❌ Missing required environment variables.${NC}"
  echo -e "${YELLOW}Please set: SSH_KEY_PATH, SSH_USER, SSH_HOST${NC}"
  echo -e "${YELLOW}Example:${NC}"
  echo -e "${YELLOW}  export SSH_KEY_PATH=\"~/.ssh/my_server_key.pem\"${NC}"
  echo -e "${YELLOW}  export SSH_USER=\"ubuntu\"${NC}"
  echo -e "${YELLOW}  export SSH_HOST=\"ec2-xx-xx-xx-xx.region.compute.amazonaws.com\"${NC}"
  exit 1
fi

# Set variables based on mode
if [[ "$MODE" == "develop" ]]; then
  # Folder on the server where your app lives
  FOLDER="your-app-api-dev"          # <-- change this
  BUILD_CMD="npm run build-dev"      # <-- change if needed
  PM2_APP="your-app-api-dev"         # <-- change this (pm2 process name)
else
  FOLDER="your-app-api-staging"      # <-- change this
  BUILD_CMD="npm run build-staging"  # <-- change if needed
  PM2_APP="your-app-api-staging"     # <-- change this (pm2 process name)
fi

echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "${GREEN}🚀 Deploying to ${MODE} environment${NC}"
echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo ""

# SSH into server and execute deployment commands
# NOTE: -i uses your SSH key from env var. No hardcoded key path in repo.
ssh -i "${SSH_KEY_PATH}" "${SSH_USER}@${SSH_HOST}" << EOF
set -e  # Exit on any error

echo -e "${BLUE}📂 Navigating to $FOLDER...${NC}"
cd "$FOLDER" || { echo -e "${RED}❌ Failed to navigate to $FOLDER${NC}"; exit 1; }
echo -e "${GREEN}✓ Successfully navigated to $FOLDER${NC}"
echo ""

echo -e "${BLUE}📥 Pulling latest code from git...${NC}"
git pull || { echo -e "${RED}❌ Git pull failed${NC}"; exit 1; }
echo -e "${GREEN}✓ Git pull successful${NC}"
echo ""

# Detect if package.json changed in the last pull:
# - We compare previous HEAD to current HEAD and check if package.json was modified.
echo -e "${BLUE}🔍 Checking for package.json changes...${NC}"
if git diff HEAD@{1} HEAD --name-only | grep -q "package.json"; then
  echo -e "${YELLOW}⚠ package.json has changed${NC}"
  echo -e "${BLUE}📦 Installing dependencies...${NC}"
  npm i -f || { echo -e "${RED}❌ npm install failed${NC}"; exit 1; }
  echo -e "${GREEN}✓ Dependencies installed successfully${NC}"
else
  echo -e "${GREEN}✓ No changes in package.json${NC}"
fi
echo ""

echo -e "${BLUE}🔨 Building application...${NC}"
$BUILD_CMD || { echo -e "${RED}❌ Build failed${NC}"; exit 1; }
echo -e "${GREEN}✓ Build completed successfully${NC}"
echo ""

echo -e "${BLUE}📋 Listing PM2 processes...${NC}"
pm2 list
echo ""

echo -e "${BLUE}🔄 Reloading PM2 application: $PM2_APP...${NC}"
pm2 reload "$PM2_APP" || { echo -e "${RED}❌ PM2 reload failed${NC}"; exit 1; }
echo -e "${GREEN}✓ PM2 reload successful${NC}"
echo ""

echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "${GREEN}✅ Deployment to ${MODE} completed successfully!${NC}"
echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
EOF