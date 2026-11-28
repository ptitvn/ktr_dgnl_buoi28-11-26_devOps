#!/bin/sh
# Mục 4.1.3 – chạy PostgreSQL bằng image có sẵn. Viết lệnh bên dưới.
# Script phải chạy được nhiều lần liên tiếp mà không lỗi.

docker rm -f db-thu >/dev/null 2>&1 || true
docker run -d \
  --name db-thu \
  --restart unless-stopped \
  -p 5433:5432 \
  -e POSTGRES_DB=shoplite \
  -e POSTGRES_USER=shoplite \
  -e POSTGRES_PASSWORD=thu123 \
  -v pgdata-thu:/var/lib/postgresql/data \
  postgres:16-alpine
