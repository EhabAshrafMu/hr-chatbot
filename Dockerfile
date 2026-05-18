# ============================================================
#  Legal Chatbot - Single Container
#  Nginx (port 80) → serves frontend + proxies /api to FastAPI
#  FastAPI (port 8000, internal only)
#  Model cache stored in Docker volume (downloaded on first run)
# ============================================================

FROM python:3.11-slim

# ── System dependencies ──────────────────────────────────────
RUN apt-get update && apt-get install -y --no-install-recommends \
    nginx \
    supervisor \
    curl \
    && rm -rf /var/lib/apt/lists/*

# ── Python dependencies ──────────────────────────────────────
WORKDIR /app
COPY api/requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

# ── Copy application files ───────────────────────────────────
COPY api/main.py .
COPY api/qa_data.json .
COPY frontend/index.html /usr/share/nginx/html/index.html

# ── Nginx configuration ──────────────────────────────────────
COPY docker/nginx.conf /etc/nginx/sites-available/default

# ── Supervisor configuration ─────────────────────────────────
# Supervisor manages both nginx and uvicorn inside one container
COPY docker/supervisord.conf /etc/supervisor/conf.d/supervisord.conf

# ── Model cache directory ────────────────────────────────────
# This is where HuggingFace will cache the downloaded model.
# We declare it as a mount point — Docker will keep it as a
# named volume so the model survives container restarts/updates.
ENV HF_HOME=/model-cache
RUN mkdir -p /model-cache

VOLUME ["/model-cache"]

# ── Expose only port 80 (Nginx) to the outside ──────────────
EXPOSE 80

# ── Health check ─────────────────────────────────────────────
HEALTHCHECK --interval=30s --timeout=10s --start-period=60s --retries=3 \
  CMD curl -f http://localhost:8000/health || exit 1

# ── Start supervisor (manages nginx + uvicorn) ───────────────
CMD ["/usr/bin/supervisord", "-c", "/etc/supervisor/conf.d/supervisord.conf"]
