#!/usr/bin/env bash
# Checks a running server: health, sign up, log in, /api/me.
# Usage: ./scripts/smoke-test.sh https://api.yourdomain.com
set -u
BASE="${1:-http://127.0.0.1:3000}"
EMAIL="smoke$(date +%s)@example.com"
say() { printf '\n== %s\n' "$1"; }

say "1. Health"
curl -sS -w '\nHTTP %{http_code}\n' "$BASE/api/health"

say "2. Sign up ($EMAIL)"
REG=$(curl -sS -w '\nHTTP %{http_code}' -X POST "$BASE/api/password/register" -H 'Content-Type: application/json' \
  -d "{\"email\":\"$EMAIL\",\"password\":\"secret123\",\"name\":\"Smoke Test\",\"mobile\":\"9876543210\",\"role\":\"user\"}")
echo "$REG"

say "3. Log in"
LOGIN=$(curl -sS -X POST "$BASE/api/password/login" -H 'Content-Type: application/json' \
  -d "{\"email\":\"$EMAIL\",\"password\":\"secret123\"}")
echo "$LOGIN"
TOKEN=$(echo "$LOGIN" | sed -n 's/.*"token":"\([0-9a-f]*\)".*/\1/p')

say "4. /api/me with the token"
curl -sS -w '\nHTTP %{http_code}\n' "$BASE/api/me" -H "Authorization: Bearer $TOKEN"

cat <<'TXT'

How to read this:
  step 1 not JSON / 404 / 502  -> Nginx proxy or Node project is not running (see README)
  step 2 403 password_login_off -> PASSWORD_LOGIN=off in .env; set on and restart
  step 2 or 3 500 server_error  -> database not reachable or tables missing: check DB_* in .env, run npm run db:init
  step 2 or 3 429               -> too many tries from one IP, wait a minute
  step 4 401 login_required     -> Nginx is not passing the Authorization header, or APP_SECRET changed
TXT
