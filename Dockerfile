# --- Build the frontend (vite) ---
ARG DC_TAG=main
FROM node:18-alpine AS fe
RUN apk add --no-cache git
WORKDIR /src
RUN git clone --depth 1 --branch ${DC_TAG} https://github.com/deepchecks/monitoring.git .
WORKDIR /src/frontend
RUN npm ci && npm run build

# --- Build the backend & run ---
FROM python:3.11-slim
ARG DEBIAN_FRONTEND=noninteractive
RUN apt-get update && apt-get install -y --no-install-recommends git build-essential \
 && rm -rf /var/lib/apt/lists/*
WORKDIR /opt/monitoring
# bring the whole source (including backend) from the first stage
COPY --from=fe /src /opt/monitoring
WORKDIR /opt/monitoring/backend
RUN pip install --upgrade pip \
 && pip install -r requirements.txt \
 && pip install "uvicorn[standard]" asyncpg psycopg2-binary

# Tell backend where the built SPA is
ENV ASSETS_FOLDER=/opt/monitoring/frontend/dist
EXPOSE 8080
# Railway provides $PORT; bind to 0.0.0.0
CMD bash -lc 'uvicorn deepchecks_monitoring.app:app --host 0.0.0.0 --port ${PORT:-8080}'
