#!/bin/bash
# Quick start for development/testing (no systemd needed)
# Usage: bash run_dev.sh

cd "$(dirname "$0")/api"

if [ ! -d "venv" ]; then
  echo "Creating venv..."
  python3 -m venv venv
  source venv/bin/activate
  pip install -r requirements.txt
else
  source venv/bin/activate
fi

echo ""
echo "Starting Legal Chatbot API on http://0.0.0.0:8000"
echo "API Docs available at http://localhost:8000/docs"
echo "Press Ctrl+C to stop"
echo ""

uvicorn main:app --host 0.0.0.0 --port 8000 --reload
