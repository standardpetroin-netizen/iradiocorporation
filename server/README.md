# iRadio Corporation API

Node + Express API and static host for the iRadio Corporation website and admin panel.

```bash
npm install
npm run seed      # admin user + starter channels (see .env.example for credentials)
npm start         # http://localhost:4000  (serves ../web as well)
npm run dev       # same, with node --watch
```

Environment (optional, all have development defaults):

| Variable | Default | Meaning |
| --- | --- | --- |
| `PORT` | `4000` | HTTP port |
| `AUTH_SECRET` | dev fallback | HMAC secret for admin session tokens — set this in production |
| `ADMIN_EMAIL` | `admin@iradiocorporation.com` | admin created by `npm run seed` |
| `ADMIN_PASSWORD` | `iRadio@2026` | password for that admin |
| `DATA_DIR` | `server/data` | where `db.json` lives |

Endpoints are documented in the repository root `README.md`.
