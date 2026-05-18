#!/bin/bash
# ============================================================
#  Legal Chatbot - Linux VM Setup Script
#  Run this once on a fresh Ubuntu 22.04 machine
#  Usage: bash setup.sh
# ============================================================

set -e
RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; NC='\033[0m'

# Capture the project root BEFORE any cd commands
PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo -e "${GREEN}╔══════════════════════════════════════════╗${NC}"
echo -e "${GREEN}║   Legal Chatbot API - Setup Script       ║${NC}"
echo -e "${GREEN}╚══════════════════════════════════════════╝${NC}"
echo -e "Project root: ${PROJECT_ROOT}"

# ── 1. System packages ──────────────────────────────────────
echo -e "\n${YELLOW}[1/5] Updating system packages...${NC}"
sudo apt-get update -qq
sudo apt-get install -y python3.11 python3.11-venv python3-pip nginx curl wget -qq
echo -e "${GREEN}✓ System packages ready${NC}"

# ── 2. Python virtual environment ──────────────────────────
echo -e "\n${YELLOW}[2/5] Creating Python virtual environment...${NC}"
INSTALL_DIR="$HOME/legal-chatbot-api"
mkdir -p "$INSTALL_DIR"

# Use absolute path from captured project root — safe regardless of where script is called from
cp -r "$PROJECT_ROOT/api/"* "$INSTALL_DIR/"

cd "$INSTALL_DIR"
python3.11 -m venv venv
source venv/bin/activate
echo -e "${GREEN}✓ Virtual environment created${NC}"

# ── 3. Install Python dependencies ─────────────────────────
echo -e "\n${YELLOW}[3/5] Installing Python dependencies (this may take a few minutes)...${NC}"
pip install --upgrade pip -q
pip install -r requirements.txt -q
echo -e "${GREEN}✓ Python dependencies installed${NC}"

# ── 4. Pre-download the embedding model ────────────────────
echo -e "\n${YELLOW}[4/5] Downloading embedding model (~500MB, one-time only)...${NC}"
python3 -c "
from sentence_transformers import SentenceTransformer
print('Downloading paraphrase-multilingual-MiniLM-L12-v2...')
model = SentenceTransformer('sentence-transformers/paraphrase-multilingual-MiniLM-L12-v2')
print('Model downloaded and cached.')
"
echo -e "${GREEN}✓ Embedding model ready${NC}"

# ── 5. Create systemd service ───────────────────────────────
echo -e "\n${YELLOW}[5/5] Creating systemd service for auto-start...${NC}"
sudo tee /etc/systemd/system/legal-chatbot.service > /dev/null <<EOF
[Unit]
Description=Legal Chatbot FastAPI Service
After=network.target

[Service]
Type=simple
User=$USER
WorkingDirectory=$INSTALL_DIR
ExecStart=$INSTALL_DIR/venv/bin/uvicorn main:app --host 0.0.0.0 --port 8000 --workers 2
Restart=on-failure
RestartSec=5
StandardOutput=journal
StandardError=journal

[Install]
WantedBy=multi-user.target
EOF

sudo systemctl daemon-reload
sudo systemctl enable legal-chatbot
sudo systemctl start legal-chatbot
echo -e "${GREEN}✓ Service created and started${NC}"

# ── Setup nginx as reverse proxy ────────────────────────────
echo -e "\n${YELLOW}Setting up Nginx reverse proxy...${NC}"
sudo tee /etc/nginx/sites-available/legal-chatbot > /dev/null <<EOF
server {
    listen 80;
    server_name _;

    # Serve the frontend HTML
    location / {
        root $HOME/legal-chatbot-frontend;
        index index.html;
        try_files \$uri \$uri/ /index.html;
    }

    # Proxy API calls
    location /api/ {
        rewrite ^/api/(.*)$ /\$1 break;
        proxy_pass http://127.0.0.1:8000;
        proxy_set_header Host \$host;
        proxy_set_header X-Real-IP \$remote_addr;
        proxy_read_timeout 120s;
    }
}
EOF

sudo ln -sf /etc/nginx/sites-available/legal-chatbot /etc/nginx/sites-enabled/
sudo rm -f /etc/nginx/sites-enabled/default
sudo nginx -t && sudo systemctl restart nginx

# Copy frontend using absolute project root path
mkdir -p "$HOME/legal-chatbot-frontend"
cp -r "$PROJECT_ROOT/frontend/"* "$HOME/legal-chatbot-frontend/"
echo -e "${GREEN}✓ Nginx configured${NC}"

# ── Final summary ───────────────────────────────────────────
echo ""
echo -e "${GREEN}╔══════════════════════════════════════════════════════╗${NC}"
echo -e "${GREEN}║              Setup Complete! 🎉                      ║${NC}"
echo -e "${GREEN}╠══════════════════════════════════════════════════════╣${NC}"
echo -e "${GREEN}║  API Base URL : http://$(hostname -I | awk '{print $1}'):8000          ║${NC}"
echo -e "${GREEN}║  Health Check : http://$(hostname -I | awk '{print $1}'):8000/health   ║${NC}"
echo -e "${GREEN}║  Frontend     : http://$(hostname -I | awk '{print $1}'):80            ║${NC}"
echo -e "${GREEN}║  API Docs     : http://$(hostname -I | awk '{print $1}'):8000/docs     ║${NC}"
echo -e "${GREEN}╠══════════════════════════════════════════════════════╣${NC}"
echo -e "${GREEN}║  Manage service:                                     ║${NC}"
echo -e "${GREEN}║  sudo systemctl status  legal-chatbot                ║${NC}"
echo -e "${GREEN}║  sudo systemctl restart legal-chatbot                ║${NC}"
echo -e "${GREEN}║  sudo journalctl -u legal-chatbot -f                 ║${NC}"
echo -e "${GREEN}╚══════════════════════════════════════════════════════╝${NC}"
