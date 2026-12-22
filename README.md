# iRadio Corporation

Website, admin panel and Flutter app for **iRadio Corporation** — a community radio
platform that streams live stations to listeners anywhere.

Built to match the live site at [iradiocorporation.com](https://iradiocorporation.com):
same pages, same features, same brand (broadcast orange → magenta gradients) and the
attached radio logo.

```
iradio-corporation/
├── server/        Node + Express API, admin auth, JSON storage, serves the website
├── web/           Static website + admin panel (no build step, plain HTML/CSS/JS)
└── flutter_app/   Flutter client (Android / iOS / web) with the same design
```

## Features

**Public website** (`web/`)

- Home: branded hero, animated counters, "Live Right Now" featured stations,
  rotating society slogans (🌱 Save Tree / ⚡ Save Energy / 🇮🇳 Save Power of Nation),
  Who We Are, What We Offer, stats, testimonial, call to action.
- Catalog: every station with live playback, search, genre filters, sorting,
  sticky audio player with volume, expandable video panel.
- Live TV (`live.html`): the **i Radio 99.9** YouTube channel
  ([youtube.com/@iradio99.9](https://www.youtube.com/@iradio99.9)) embedded with a
  live-stream tab and a latest-uploads tab. The same channel video runs behind every
  station in the player and in the home page video section, so video is never empty.
- About: founder story (Narhari Patil), values, stats, programming pillars.
- Contact: validated message form that writes to the admin inbox, plus email,
  phone and postal address.
- Fully responsive, works on phones, tablets and desktop.

**Admin panel** (`web/admin.html`)

- Email + password sign in with a signed session token (12 hour expiry).
- Dashboard counters: channels, active, featured, unread messages.
- Channel CRUD: add, edit, delete, toggle active / featured, logo URL,
  optional video stream URL, genre.
- Contact inbox: read / unread, delete, mailto link to reply.

**Flutter app** (`flutter_app/`)

- Same brand, same pages: home, catalog, Live TV, about, contact, admin.
- Live TV screen plays the i Radio 99.9 channel in a WebView (live + latest uploads),
  with a video button on the player bar so audio and video run together.
- Live playback with `just_audio` and a sticky mini player.
- Admin sign in, channel management (create / edit / delete) and inbox.

## Quick start (website + API)

```bash
cd server
npm install
npm run seed      # creates the admin user + a starter channel catalog
npm start         # http://localhost:4000
```

Then open <http://localhost:4000>. The API serves the `web/` folder, so the site
and the API share one origin — no CORS setup needed.

**Admin login** (change it after first sign in):

```
admin@iradiocorporation.com
iRadio@2026
```

Set your own values with environment variables before seeding:

```bash
ADMIN_EMAIL=you@example.com ADMIN_PASSWORD='a-strong-password' AUTH_SECRET='long-random-string' npm run seed
```

`AUTH_SECRET` signs admin session tokens. Always set it in production; the
fallback value is only meant for local development.

## API

| Method | Path | Auth | Purpose |
| --- | --- | --- | --- |
| `POST` | `/api/auth/login` | – | sign in, returns `{ token, user }` |
| `GET` | `/api/auth/me` | admin | current admin |
| `GET` | `/api/radio/channels` | – | active channels (`?genre=`, `?q=`) |
| `GET` | `/api/radio/featured` | – | featured channels |
| `GET` | `/api/radio/genres` | – | supported genres |
| `POST` | `/api/contact` | – | contact form submission |
| `GET` | `/api/admin/channels` | admin | all channels |
| `POST` | `/api/admin/channels` | admin | create channel |
| `PUT` | `/api/admin/channels/:id` | admin | update channel |
| `DELETE` | `/api/admin/channels/:id` | admin | delete channel |
| `GET` | `/api/admin/messages` | admin | contact inbox |
| `PATCH` | `/api/admin/messages/:id` | admin | mark read / unread |
| `DELETE` | `/api/admin/messages/:id` | admin | delete message |
| `GET` | `/api/admin/stats` | admin | dashboard counters |

### Live video

The video channel is configured in one place, `web/assets/js/app.js`:

```js
const YT = { channelId: 'UCKkEbFWz52FVJZuJpU1l2OQ', handle: '@iradio99.9', channelUrl: '...' };
```

`ytEmbedSrc()` turns any video reference into an embed URL and defaults to
`https://www.youtube.com/embed/live_stream?channel=<channelId>`, so the site always
plays whatever i Radio 99.9 is broadcasting. When the channel is offline YouTube
shows the offline player; the latest-uploads tab plays the newest videos instead.
The Flutter app uses the same channel id in `flutter_app/lib/screens/live_tv_screen.dart`.

Data lives in `server/data/db.json` — plain JSON, easy to back up, no database
server to run. Passwords are stored as scrypt hashes with a per-user salt.

## Deploying

Any Node host works (Render, Railway, Fly.io, a VPS). Example for a VPS:

```bash
git clone https://github.com/standardpetroin-netizen/iradiocorporation.git
cd iradiocorporation/server
npm install --omit=dev
ADMIN_EMAIL=... ADMIN_PASSWORD=... AUTH_SECRET=... npm run seed
PORT=4000 node server.js        # put Nginx or Caddy in front for TLS
```

Point `iradiocorporation.com` at the server, or host `web/` on any static host and
set `window.IRADIO_API` (see `web/assets/js/app.js`) to the API origin.

### Environment variables on the host

The server seeds itself on first boot: if the database is empty it creates the
admin account from `ADMIN_EMAIL` / `ADMIN_PASSWORD` and loads the starter catalog.
So a fresh deploy only needs these values, no shell command:

| Variable | What to enter |
| --- | --- |
| `PORT` | leave empty — the host injects it (Render, Railway, Fly all do) |
| `AUTH_SECRET` | a long random string (32+ bytes). Signs admin session tokens; changing it logs everyone out |
| `ADMIN_EMAIL` | your own email — this is the admin panel login |
| `ADMIN_PASSWORD` | a strong password, 12+ characters |

Do not commit real values. `server/.env.example` lists them for local use.

### Deploying on Render / Railway (one service)

Deploy the **repository root**, not the `server/` folder:

| Setting | Value |
| --- | --- |
| Root Directory | *leave empty* |
| Build Command | `npm install` |
| Start Command | `npm start` |
| Health check path | `/api` |

The root `package.json` installs the API dependencies and starts `server/server.js`,
which serves the website, the admin panel and `/api/*` from the same URL. A
`render.yaml` blueprint is included, so Render can create the service and the
`AUTH_SECRET` automatically.


### Video from the YouTube channel

The player embeds the channel's **uploads playlist** (`videoseries?list=UU...`), so
every video the channel publishes appears and plays automatically, newest first -
nothing to update after an upload. `/api/youtube/live` checks whether the channel is
broadcasting right now (cached 2 minutes); when it is, the Live TV page offers the
live stream instead.

### Site settings (admin)

`Admin -> Site settings` edits the texts, contact details, social links, stats and the
YouTube channel used by the site **and** the Flutter app. Values live in `db.settings`
and are served publicly at `GET /api/site`; `PUT /api/admin/settings` saves them.
The website applies them through `data-site`, `data-site-href` and `data-stat`
attributes; the app reads the same endpoint.

### Only the `server/` folder is deployed?

That works too. `server/public/` holds a copy of the website, and the server looks
for the site in this order: `WEB_DIR` env → `../web` → `server/public`.

After editing anything in `web/`, refresh the copy and redeploy:

```bash
npm run sync-web        # web/ -> server/public/
```

(`npm install` in the repository root also runs it.)

### "Not found" in the browser

If the page shows `{"message":"Not found"}` or a bare 404:

1. Open `/api` on the same domain. `{"status":"ok","website":true}` means all good;
   `"website":false` means only the API was uploaded - clear the Root Directory
   setting and redeploy the whole repository.
2. `/api/radio/channels` should return the station list. If it 404s, the deployed
   build is stale - redeploy from the `main` branch.
3. If the page loads but no stations appear, the browser is calling a different
   API host. Set `window.IRADIO_API = 'https://your-server/api'` before
   `assets/js/app.js` loads (see `web/assets/js/app.js`).

On hosts with an ephemeral filesystem (e.g. Render free), `data/db.json` is reset
on each deploy and the admin is recreated from these variables. Attach a persistent
disk and set `DATA_DIR` to it if channel edits and messages must survive deploys.

## Installing the app (APK / AAB / IPA)

The mobile builds are produced by GitHub Actions, so no Android Studio or Mac is
needed:

1. Open the repository on GitHub -> **Actions** -> **Build Android & iOS apps**
   -> **Run workflow** (it also runs on every push that touches `flutter_app/`).
2. When the run finishes, download the artifacts from that run page:
   - **iradio-android** -> `app-release.apk` (install directly on a phone) and
     `app-release.aab` (upload to Google Play).
   - **iradio-ios** -> `iRadio-unsigned.ipa` (unsigned: sign it with your Apple
     Developer certificate before an iPhone will install it).

The API address is baked in at build time. To point the app at another server,
set the repository variable `API_BASE_URL` (Settings -> Secrets and variables ->
Actions -> Variables), for example `https://iradiocorporation.com/api`.

Building locally instead:

```bash
cd flutter_app
flutter create . --platforms=android,ios,web --project-name iradio_corporation
flutter pub get
flutter build apk --release --dart-define=API_BASE_URL=https://iradiocorporation.com/api
flutter build appbundle --release --dart-define=API_BASE_URL=https://iradiocorporation.com/api
flutter build ios --release --no-codesign      # macOS only
```

## Flutter app

```bash
cd flutter_app
flutter create .                 # generates android/ ios/ platform folders once
flutter pub get
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:4000/api     # Android emulator
```

Use `--dart-define=API_BASE_URL=https://your-server/api` for a real device or a
release build. Android release builds need the internet permission in
`android/app/src/main/AndroidManifest.xml`:

```xml
<uses-permission android:name="android.permission.INTERNET"/>
```

App icon: `flutter_app/assets/images/app_icon.png` (square crop of the logo).

## Brand assets

| File | Use |
| --- | --- |
| `web/assets/img/logo.jpg` | original logo artwork |
| `web/assets/img/logo-icon.png` | square crop for the hero / app icon |
| `web/assets/img/icon-192.png`, `icon-512.png`, `icon-32.png` | favicons, PWA icons |
| `flutter_app/assets/images/logo.jpg` | logo inside the app |

Brand colours: orange `#F97316`, magenta `#EC4899`, violet `#7C3AED`, ink `#0F172A`.

## Notes

- Seed channels point at public streams (All India Radio, BBC World Service,
  NPR, Radio Paradise). Some broadcasters geo-block or rotate URLs; swap any
  station from the admin panel if a stream stops.
- The contact form stores messages in `db.json`. Hook it to email or a CRM by
  editing the `POST /api/contact` handler in `server/server.js`.
