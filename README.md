# AstroHavan

Astrology consultation app. `astrohavan-step5-sevahub/astrohavan-backend` is the API (Node.js + MySQL).
`astrohavan-step5-sevahub/astrohavan` is the Flutter Android app. GitHub Actions builds the APK.

## 1. Server setup (aaPanel)

1. App Store: install Nginx, MySQL, Node.js 22.
2. Database > Add: name `astrohavan`, note the user and password.
3. Upload the `astrohavan-backend` folder to `/www/wwwroot/astrohavan-api`, then in its terminal:

       npm install --omit=dev
       cp .env.example .env
       chmod 600 .env

4. Edit `.env`: set `DB_USER`, `DB_PASSWORD`, `DB_NAME`, `APP_SECRET` (32+ random characters) and
   `ADMIN_PASSWORD` (12+). Leave the SMTP lines empty if you only use password login.
   Make random values with: `openssl rand -hex 24`
5. Create the tables: `npm run db:init`
6. Website > Node Project > Add: start command `npm start`, port 3000.
7. Add the domain (for example `sevahub.shotsofcity.com`) and turn on SSL (Let's Encrypt).
   In the site's Nginx config, the proxy must contain:

       proxy_set_header Host $host;
       proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
       proxy_set_header Authorization $http_authorization;
       proxy_http_version 1.1;
       proxy_set_header Upgrade $http_upgrade;
       proxy_set_header Connection "upgrade";
       proxy_read_timeout 3600s;

8. Check it works. Open `https://your-domain/api/health`. You should see `{"ok":true,"passwordLogin":true}`.
   Then run the full check: `./astrohavan-step5-sevahub/scripts/smoke-test.sh https://your-domain`

Admin panel (approve consultants, edit fees): `https://your-domain/admin`

## 2. Build the app

Push to GitHub. Actions > Build APK > download `astrohavan-apk`.
The app talks to `https://sevahub.shotsofcity.com` by default. To use another server, set a repository
variable `API_URL` (Settings > Secrets and variables > Actions > Variables) and run the workflow again.
Local run: `flutter run --dart-define=API_URL=https://your-domain`

## 3. If you get an error

| What you see | Cause | Fix |
|---|---|---|
| "Wrong email or password" (401 `wrong_login`) | wrong email or password | check both; password is 6 to 100 characters |
| "This account has no password" (401 `no_password`) | account was made with the email code | use the email-code login, or sign up with a new email |
| "Please verify your email again" (401 `verify_email_again`) | email-code sign up took over 30 minutes, or `APP_SECRET` changed in between | request a new code and finish sign up quickly |
| "Please log in again" (401 `login_required`) | old saved session; database was reset or `APP_SECRET` changed; or Nginx drops the `Authorization` header | tap Log in; add the `Authorization` line from step 7 |
| "Password login is switched off" (403) | `PASSWORD_LOGIN=off` in `.env` | set `on`, restart the Node project |
| "Server problem (500)" | database not reachable or tables missing | check `DB_*` in `.env`, run `npm run db:init`, read the Node project log |
| "Server problem (502/404)" | Node project not running or wrong port in Nginx | start the project, port must be 3000 |
| "Cannot reach the server" | wrong `API_URL`, no HTTPS, or server down | open `/api/health` in a phone browser |
| Email code never arrives (502 `mail_failed`) | SMTP settings empty or wrong | fill the `SMTP_*` and `MAIL_FROM` lines, restart |

## 4. Tests (developer)

Use an empty database whose name ends in `_test` (its tables are dropped):

    cd astrohavan-step5-sevahub/astrohavan-backend
    DB_USER=... DB_PASSWORD=... DB_NAME=astrohavan_test npm test

## Before launch
Set `PASSWORD_LOGIN=off` if you want email-code login only. Keep `.env` private (it is in `.gitignore`).
Kundli city list: GeoNames (CC BY 4.0). Calculations: astronomy-engine (MIT).
