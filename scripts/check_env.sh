#!/usr/bin/env bash
# Checks this computer is ready for the course stack (macOS / Linux / Git Bash on Windows).
cd "$(dirname "$0")/.."
ok=0
pass() { echo "  OK    $1"; }
fail() { echo "  FIX   $1"; ok=1; }

echo "ITCET-706 lab: environment check"
command -v git >/dev/null && pass "Git $(git --version | awk '{print $3}')" || fail "Git is not installed"
if command -v docker >/dev/null; then
  pass "Docker $(docker --version | awk '{print $3}' | tr -d ,)"
  docker info >/dev/null 2>&1 && pass "Docker is running" || fail "Docker is installed but not running: start Docker Desktop"
  docker compose version >/dev/null 2>&1 && pass "Docker Compose available" || fail "Docker Compose v2 missing: update Docker Desktop"
else
  fail "Docker is not installed (see SETUP.md)"
fi

free_gb=$(df -Pk . | awk 'NR==2 {printf "%d", $4/1048576}')
[ "${free_gb:-0}" -ge 10 ] && pass "Disk: ${free_gb} GB free" || fail "Disk: only ${free_gb} GB free (need about 10 GB)"

if [ -r /proc/meminfo ]; then mem_gb=$(awk '/MemTotal/ {printf "%d", $2/1048576}' /proc/meminfo)
elif command -v sysctl >/dev/null; then mem_gb=$(( $(sysctl -n hw.memsize 2>/dev/null || echo 0) / 1073741824 )); fi
if [ -n "$mem_gb" ]; then [ "$mem_gb" -ge 8 ] && pass "Memory: ${mem_gb} GB" || fail "Memory: ${mem_gb} GB (8 GB or more recommended; consider Codespaces)"; fi
if docker info >/dev/null 2>&1; then
  dmem=$(docker info --format '{{.MemTotal}}' 2>/dev/null | awk '{printf "%.1f", $1/1073741824}')
  awk -v m="$dmem" 'BEGIN{exit !(m>=3.5)}' && pass "Docker memory: ${dmem} GB" || fail "Docker memory: only ${dmem} GB (4 GB or more recommended; see SETUP.md, 'Memory')"
fi

for p in 8888 5432 4040 8088; do
  if (exec 3<>/dev/tcp/127.0.0.1/$p) 2>/dev/null; then
    docker ps --format '{{.Ports}}' 2>/dev/null | grep -q "127.0.0.1:$p->" && pass "Port $p used by the course stack" \
      || fail "Port $p is already used by another program (for 5432, a local PostgreSQL: set PG_PORT in .env)"
  else pass "Port $p free"; fi
done

n=$(ls data/olist/*.csv 2>/dev/null | wc -l | tr -d ' ')
[ "$n" -eq 9 ] && pass "Olist data: 9 CSV files" || fail "Olist data: found $n of 9 CSV files in data/olist (run scripts/get_olist.sh)"

[ $ok -eq 0 ] && echo "All good: run 'docker compose up -d'." || echo "Fix the items marked FIX, then run this again."
exit $ok
