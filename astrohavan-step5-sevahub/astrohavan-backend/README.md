# AstroHavan API (Node.js + MySQL)

## aaPanel e boshanor niyom

1. App Store theke Nginx, MySQL ar Node.js (version 22) install korun.
2. Database banan: astrohavan (user ar password note korun).
3. Email account banan, jemon otp@yourdomain.com. (Mail server na thakle je kono SMTP service.)
4. Ei folder server e upload korun, jemon /www/wwwroot/astrohavan-api
5. Terminal e:

       npm install --omit=dev
       cp .env.example .env
       (.env file e database, SMTP, APP_SECRET, ADMIN_PASSWORD likhun)
       chmod 600 .env
       npm run db:init

6. Website > Node Project > Add: start command `npm start`, port 3000.
7. api.yourdomain.com domain jog korun ar SSL (Let's Encrypt) on korun.
   HTTPS chara chalaben na. Port 3000 firewall e khulben na.

Admin panel: https://api.yourdomain.com/admin
Ekhane consultant approve/reject ar fee edit korben.

## Test (developer)
Khali test database (naam _test diye shesh) set kore `npm install` ar `npm test`.
Test database er table muche jay.

Note: Nginx proxy te `proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;`
ache kina dekhun. Na thakle sob user er OTP limit ek sathe gona hobe.

## Nijer call server (coturn, free)

1. `apt install coturn`
2. `turnserver.conf.example` copy kore `/etc/turnserver.conf` banan. Secret ar realm bosan.
   Server AWS/Google Cloud e hole external-ip line o din.
3. `systemctl enable --now coturn` (kichu server e /etc/default/coturn e TURNSERVER_ENABLED=1 lage)
4. aaPanel firewall ebong cloud firewall e kholun: 3478 TCP+UDP, 49160-49660 UDP.
5. `.env` e TURN_HOST ar TURN_SECRET likhe Node project restart korun.
6. Nginx proxy te WebSocket er jonno ei line gulo thaka chai:

       proxy_http_version 1.1;
       proxy_set_header Upgrade $http_upgrade;
       proxy_set_header Connection "upgrade";
       proxy_read_timeout 3600s;

## Kundli
Nijer server-ei gonona hoy (astronomy-engine, MIT). Kono API key ba khoroch nei.
Ayanamsa: Lahiri. Rahu/Ketu: mean node. Ghor: whole sign.
Shohorer talika: GeoNames (CC BY 4.0). Update er por `npm install --omit=dev` chalan.

## Password login (no email code)
`.env` e `PASSWORD_LOGIN` default e on thake (off korle bondho) app e email + password diye sign up o log in kora jay,
email code lage na. Purono database hole `npm run db:init` ek bar chalan (password column jog hoy).
Real launch er age `PASSWORD_LOGIN` line muche din ba `off` korun.
