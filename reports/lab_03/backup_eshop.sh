#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p daily
name="daily/eshop_$(date +%Y%m%d_%H%M).dump"
docker exec dba-labs-pg18 pg_dump -U postgres -Fc eshop > "$name"
find daily -type f -name "eshop_*.dump" -mtime +14 -print
echo "Готово: $name"
