#!/usr/bin/env bash
# Task 1 - Local 3-tier application in Docker Desktop
# Runs the PostgreSQL container and the Flask app container on a shared Docker network.
set -e

NETWORK=pizza-net
DB_CONTAINER=postgres-pizzeria
APP_CONTAINER=pizzawsb-app
IMAGE=pizzawsb-app:v1

# 1. Network so the app container can reach the DB container by its name
docker network create "$NETWORK" 2>/dev/null || true

# 2. Database tier - PostgreSQL container
docker run -d --name "$DB_CONTAINER" --network "$NETWORK" \
  -p 5432:5432 \
  -e POSTGRES_USER=postgres \
  -e POSTGRES_PASSWORD=mysecretpassword \
  -e POSTGRES_DB=pizzeriadb \
  postgres:16

# 3. Build the application image
docker build -t "$IMAGE" .

# 4. Application tier - Flask container connected to the database (host name = DB container name)
docker run -d --name "$APP_CONTAINER" --network "$NETWORK" \
  -p 5000:5000 \
  -e DATABASE_URL=postgresql+psycopg2://postgres:mysecretpassword@$DB_CONTAINER:5432/pizzeriadb \
  -e APP_VERSION=1.0 \
  "$IMAGE"

echo "Waiting for the app to start..."
sleep 5
docker ps --filter "name=pizza"
curl -s http://localhost:5000/health && echo
echo "Open http://localhost:5000 in your browser."
