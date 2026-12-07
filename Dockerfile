# One image serves the API and the built React app (see backend/app/spa_static_files.py).
FROM node:24-alpine AS frontend
WORKDIR /build
COPY frontend/package.json frontend/package-lock.json ./
RUN npm ci
COPY frontend/ ./
RUN npm run build

FROM python:3.13-slim
WORKDIR /app/backend
COPY backend/requirements.txt ./
RUN pip install --no-cache-dir -r requirements.txt
COPY backend/app ./app
COPY --from=frontend /build/dist /app/frontend/dist

# The SQLite file lives on a mounted disk so orders and accounts survive restarts and redeploys.
ENV DATABASE_PATH=/data/phones.db COOKIE_SECURE=1
EXPOSE 8100
# Hosts such as Render inject $PORT.
CMD ["sh", "-c", "uvicorn app.main:app --host 0.0.0.0 --port ${PORT:-8100}"]
