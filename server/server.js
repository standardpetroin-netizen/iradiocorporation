/**
 * iRadio Corporation - API + web server
 *
 *   npm install
 *   npm start            -> http://localhost:4000
 *
 * Endpoints
 *   POST   /api/auth/login              admin sign in
 *   GET    /api/auth/me                 current admin
 *   GET    /api/radio/channels          public: active channels
 *   GET    /api/radio/featured          public: featured channels
 *   GET    /api/radio/genres            public: genre list
 *   POST   /api/contact                 public: contact form
 *   GET    /api/admin/channels          admin: every channel
 *   POST   /api/admin/channels          admin: create channel
 *   PUT    /api/admin/channels/:id      admin: update channel
 *   DELETE /api/admin/channels/:id      admin: delete channel
 *   GET    /api/admin/messages          admin: contact inbox
 *   PATCH  /api/admin/messages/:id      admin: mark read / unread
 *   DELETE /api/admin/messages/:id      admin: delete message
 *   GET    /api/admin/stats             admin: dashboard counters
 */
const path = require('path');
const fs = require('fs');
const crypto = require('crypto');
const express = require('express');
const db = require('./db');
const { seedDefaults } = require('./seed-data');
const { fetchChannelVideos } = require('./youtube');
const { getSettings, normalizeSettings, youtubeInfo } = require('./site-settings');

const app = express();
const PORT = process.env.PORT || 4000;
const TOKEN_TTL_MS = 1000 * 60 * 60 * 12; // 12 hours
const SECRET = process.env.AUTH_SECRET || 'change-this-auth-secret-in-production';

const GENRES = [
  { value: 'music', label: 'Music' },
  { value: 'news', label: 'News' },
  { value: 'talk_shows', label: 'Talk Shows' },
  { value: 'sports', label: 'Sports' },
  { value: 'jazz', label: 'Jazz' },
  { value: 'rock', label: 'Rock' },
  { value: 'classical', label: 'Classical' },
  { value: 'electronic', label: 'Electronic' },
];

app.use(express.json({ limit: '256kb' }));
app.use(express.urlencoded({ extended: true }));

/* ------------------------------------------------------------------ tokens */

function signToken(user) {
  const payload = Buffer.from(
    JSON.stringify({ sub: user.id, role: user.role, exp: Date.now() + TOKEN_TTL_MS })
  ).toString('base64url');
  const sig = crypto.createHmac('sha256', SECRET).update(payload).digest('base64url');
  return `${payload}.${sig}`;
}

function readToken(token) {
  if (typeof token !== 'string' || !token.includes('.')) return null;
  const [payload, sig] = token.split('.');
  const expected = crypto.createHmac('sha256', SECRET).update(payload).digest('base64url');
  if (sig.length !== expected.length) return null;
  if (!crypto.timingSafeEqual(Buffer.from(sig), Buffer.from(expected))) return null;
  try {
    const data = JSON.parse(Buffer.from(payload, 'base64url').toString('utf8'));
    if (!data.exp || data.exp < Date.now()) return null;
    return data;
  } catch {
    return null;
  }
}

function publicUser(user) {
  return { id: user.id, name: user.name, email: user.email, role: user.role };
}

function requireAdmin(req, res, next) {
  const header = req.headers.authorization || '';
  const token = header.startsWith('Bearer ') ? header.slice(7) : null;
  const data = readToken(token);
  if (!data) return res.status(401).json({ message: 'Please sign in again.' });
  const user = db.read().users.find((u) => u.id === data.sub);
  if (!user || user.role !== 'admin') return res.status(403).json({ message: 'Admin access only.' });
  req.user = user;
  next();
}

/* -------------------------------------------------------------------- auth */

app.post('/api/auth/login', (req, res) => {
  const email = String(req.body?.email || '').trim().toLowerCase();
  const password = String(req.body?.password || '');
  if (!email || !password) return res.status(400).json({ message: 'Email and password are required.' });

  const user = db.read().users.find((u) => u.email.toLowerCase() === email);
  if (!user || !db.verifyPassword(password, user.password)) {
    return res.status(401).json({ message: 'Invalid email or password.' });
  }
  res.json({ token: signToken(user), user: publicUser(user) });
});

app.get('/api/auth/me', requireAdmin, (req, res) => {
  res.json({ user: publicUser(req.user) });
});

/* ------------------------------------------------------------------ public */

function channelView(ch) {
  return {
    id: ch.id,
    _id: ch.id,
    name: ch.name,
    stream_url: ch.stream_url,
    video_url: ch.video_url || '',
    genre: ch.genre,
    logo_url: ch.logo_url || '',
    description: ch.description || '',
    is_featured: !!ch.is_featured,
    is_active: ch.is_active !== false,
    createdAt: ch.createdAt,
    updatedAt: ch.updatedAt,
  };
}

app.get('/api/site', (_req, res) => {
  const settings = getSettings(db.read());
  res.json({ ...settings, youtube: youtubeInfo(settings), genres: GENRES });
});

/* Live check for the YouTube channel. Cached for two minutes; when YouTube is
   unreachable we simply report live:false so the UI keeps playing uploads. */
let liveCache = { at: 0, value: { live: false, videoId: null, checked: false } };

async function detectLive(channelId) {
  const url = `https://www.youtube.com/channel/${channelId}/live`;
  const res = await fetch(url, {
    headers: { 'user-agent': 'Mozilla/5.0 (compatible; iRadioCorporation/1.0)', 'accept-language': 'en' },
    signal: AbortSignal.timeout(7000),
  });
  const html = await res.text();
  const live = /"isLiveNow":true/.test(html) || /"hlsManifestUrl":"https?:/.test(html);
  const idMatch = html.match(/"videoId":"([A-Za-z0-9_-]{11})"/);
  return { live, videoId: live && idMatch ? idMatch[1] : null, checked: true };
}

app.get('/api/youtube/live', async (_req, res) => {
  const settings = getSettings(db.read());
  const { channelId } = youtubeInfo(settings);
  if (Date.now() - liveCache.at < 120000) return res.json({ ...liveCache.value, channelId });
  try {
    const value = await detectLive(channelId);
    liveCache = { at: Date.now(), value };
    res.json({ ...value, channelId });
  } catch (err) {
    liveCache = { at: Date.now(), value: { live: false, videoId: null, checked: false } };
    res.json({ ...liveCache.value, channelId });
  }
});

app.put('/api/admin/settings', requireAdmin, (req, res) => {
  const store = db.read();
  const incoming = normalizeSettings(req.body || {});
  if (incoming.email && !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(incoming.email)) {
    return res.status(400).json({ message: 'Please check the form.', errors: { email: 'Enter a valid email' } });
  }
  store.settings = { ...(store.settings || {}), ...incoming };
  db.write(store);
  const settings = getSettings(store);
  res.json({ message: 'Settings saved', settings, youtube: youtubeInfo(settings) });
});

app.get('/api/radio/genres', (_req, res) => res.json(GENRES));

app.get('/api/radio/channels', (req, res) => {
  const genre = req.query.genre;
  const q = String(req.query.q || '').trim().toLowerCase();
  let channels = db.read().channels.filter((c) => c.is_active !== false);
  if (genre && genre !== 'all') channels = channels.filter((c) => c.genre === genre);
  if (q) {
    channels = channels.filter(
      (c) =>
        c.name.toLowerCase().includes(q) ||
        String(c.genre || '').toLowerCase().includes(q) ||
        String(c.description || '').toLowerCase().includes(q)
    );
  }
  res.json(channels.map(channelView));
});

app.get('/api/radio/featured', (_req, res) => {
  const channels = db.read().channels.filter((c) => c.is_active !== false && c.is_featured);
  res.json(channels.map(channelView));
});

app.post('/api/contact', (req, res) => {
  const name = String(req.body?.name || '').trim();
  const email = String(req.body?.email || '').trim();
  const message = String(req.body?.message || '').trim();

  const errors = {};
  if (!name) errors.name = 'Name is required';
  if (!email) errors.email = 'Email is required';
  else if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)) errors.email = 'Enter valid email';
  if (!message) errors.message = 'Message is required';
  if (Object.keys(errors).length) return res.status(400).json({ message: 'Please fix the form.', errors });

  const data = db.read();
  const record = {
    id: db.id(),
    name,
    email,
    message,
    read: false,
    createdAt: new Date().toISOString(),
  };
  data.messages.unshift(record);
  db.write(data);
  res.status(201).json({ message: 'Message sent successfully!', id: record.id });
});

/* ------------------------------------------------------------------- admin */

function cleanChannelPayload(body, { partial = false } = {}) {
  const out = {};
  const has = (key) => body[key] !== undefined && body[key] !== null;

  if (has('name') || !partial) out.name = String(body.name || '').trim();
  if (has('stream_url') || !partial) out.stream_url = String(body.stream_url || '').trim();
  if (has('video_url')) out.video_url = String(body.video_url || '').trim();
  if (has('genre') || !partial) out.genre = String(body.genre || '').trim();
  if (has('logo_url')) out.logo_url = String(body.logo_url || '').trim();
  if (has('description')) out.description = String(body.description || '').trim();
  if (has('is_featured')) out.is_featured = body.is_featured === true || body.is_featured === 'true';
  if (has('is_active')) out.is_active = body.is_active === true || body.is_active === 'true';

  const errors = {};
  if (!partial || has('name')) if (!out.name) errors.name = 'Radio name is required';
  if (!partial || has('stream_url')) if (!out.stream_url) errors.stream_url = 'Audio stream URL is required';
  if (!partial || has('genre')) {
    if (!out.genre) errors.genre = 'Genre is required';
    else if (!GENRES.some((g) => g.value === out.genre)) errors.genre = 'Unknown genre';
  }
  if (out.stream_url && !/^https?:\/\//i.test(out.stream_url)) errors.stream_url = 'Stream URL must start with http(s)://';
  return { data: out, errors };
}

app.get('/api/admin/channels', requireAdmin, (_req, res) => {
  const channels = [...db.read().channels].sort((a, b) => (a.name || '').localeCompare(b.name || ''));
  res.json(channels.map(channelView));
});

app.post('/api/admin/channels', requireAdmin, (req, res) => {
  const { data: payload, errors } = cleanChannelPayload(req.body || {});
  if (Object.keys(errors).length) return res.status(400).json({ message: 'Please check the form.', errors });

  const now = new Date().toISOString();
  const channel = {
    id: db.id(),
    video_url: '',
    logo_url: '',
    description: '',
    is_featured: false,
    ...payload,
    is_active: payload.is_active !== false,
    createdAt: now,
    updatedAt: now,
  };
  const store = db.read();
  store.channels.push(channel);
  db.write(store);
  res.status(201).json({ message: 'Channel added successfully', channel: channelView(channel) });
});

app.put('/api/admin/channels/:id', requireAdmin, (req, res) => {
  const store = db.read();
  const channel = store.channels.find((c) => c.id === req.params.id);
  if (!channel) return res.status(404).json({ message: 'Channel not found.' });

  const { data: payload, errors } = cleanChannelPayload(req.body || {}, { partial: true });
  if (Object.keys(errors).length) return res.status(400).json({ message: 'Please check the form.', errors });

  Object.assign(channel, payload, { updatedAt: new Date().toISOString() });
  db.write(store);
  res.json({ message: 'Channel updated', channel: channelView(channel) });
});

app.delete('/api/admin/channels/:id', requireAdmin, (req, res) => {
  const store = db.read();
  const before = store.channels.length;
  store.channels = store.channels.filter((c) => c.id !== req.params.id);
  if (store.channels.length === before) return res.status(404).json({ message: 'Channel not found.' });
  db.write(store);
  res.json({ message: 'Channel deleted' });
});

app.get('/api/admin/messages', requireAdmin, (_req, res) => {
  res.json(db.read().messages);
});

app.patch('/api/admin/messages/:id', requireAdmin, (req, res) => {
  const store = db.read();
  const msg = store.messages.find((m) => m.id === req.params.id);
  if (!msg) return res.status(404).json({ message: 'Message not found.' });
  msg.read = req.body?.read !== false;
  db.write(store);
  res.json({ message: 'Message updated', id: msg.id, read: msg.read });
});

app.delete('/api/admin/messages/:id', requireAdmin, (req, res) => {
  const store = db.read();
  const before = store.messages.length;
  store.messages = store.messages.filter((m) => m.id !== req.params.id);
  if (store.messages.length === before) return res.status(404).json({ message: 'Message not found.' });
  db.write(store);
  res.json({ message: 'Message deleted' });
});

app.get('/api/admin/stats', requireAdmin, (_req, res) => {
  const store = db.read();
  res.json({
    channels: store.channels.length,
    activeChannels: store.channels.filter((c) => c.is_active !== false).length,
    featuredChannels: store.channels.filter((c) => c.is_featured).length,
    messages: store.messages.length,
    unreadMessages: store.messages.filter((m) => !m.read).length,
    genres: new Set(store.channels.map((c) => c.genre)).size,
  });
});

app.get('/api/youtube/videos', async (_req, res) => {
  const site = getSettings();
  const videos = await fetchChannelVideos({ channelId: site.youtubeChannelId, handle: site.youtubeHandle });
  res.json({
    channel: { handle: site.youtubeHandle, channelUrl: site.youtube, channelId: site.youtubeChannelId },
    count: videos.length,
    videos,
  });
});

/* ------------------------------------------------------------------- web */

/* The website can live next to the server (../web) or inside it (server/public),
   so a host that deploys only the server/ folder still serves the full site. */
function resolveWebDir() {
  const candidates = [
    process.env.WEB_DIR,
    path.join(__dirname, '..', 'web'),
    path.join(__dirname, 'public'),
    path.join(__dirname, 'web'),
  ].filter(Boolean);
  for (const dir of candidates) {
    if (fs.existsSync(path.join(dir, 'index.html'))) return dir;
  }
  return path.join(__dirname, 'public');
}

const WEB_DIR = resolveWebDir();
const WEB_AVAILABLE = fs.existsSync(path.join(WEB_DIR, 'index.html'));

if (!WEB_AVAILABLE) {
  console.warn(
    `[web] website folder not found (looked in ../web and server/public).\n` +
      '      Run "npm run sync-web" from the repository root to copy web/ into\n' +
      '      server/public, then redeploy. The API keeps working meanwhile.'
  );
} else {
  console.log(`  website: ${WEB_DIR}`);
}

// Friendly page shown when the website files were not uploaded with the API.
const SETUP_PAGE = `<!doctype html><html lang="en"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1"><title>iRadio Corporation - setup</title>
<style>body{margin:0;min-height:100vh;display:grid;place-items:center;background:linear-gradient(135deg,#f97316,#ec4899);font-family:system-ui,sans-serif;color:#fff;padding:24px}
main{max-width:620px;background:rgba(0,0,0,.35);padding:36px;border-radius:28px;backdrop-filter:blur(8px)}
h1{margin:0 0 12px;font-size:1.6rem}code{background:rgba(255,255,255,.18);padding:2px 6px;border-radius:6px}
li{margin:6px 0;line-height:1.5}</style></head><body><main>
<h1>API is running, website files are missing</h1>
<p>The Node server started correctly but could not find the website files (looked for <code>web/</code> next to the server and <code>server/public/</code> inside it).</p>
<p>Run <code>npm run sync-web</code> in the repository root and redeploy, or clear the host's
<b>Root Directory</b> setting so the whole repository is deployed. The API endpoints
under <code>/api/</code> already work.</p>
<ul><li><code>/api/radio/channels</code> - catalog JSON</li>
<li><code>/api/auth/login</code> - admin login</li></ul>
</main></body></html>`;

app.get('/favicon.ico', (_req, res) => {
  const icon = path.join(WEB_DIR, 'assets', 'img', 'icon-32.png');
  if (fs.existsSync(icon)) return res.sendFile(icon);
  return res.status(204).end();
});

app.get('/api', (_req, res) =>
  res.json({ service: 'iRadio Corporation API', status: 'ok', website: WEB_AVAILABLE })
);

if (WEB_AVAILABLE) {
  app.use(express.static(WEB_DIR, { extensions: ['html'] }));

  app.get('*', (req, res, next) => {
    if (req.path.startsWith('/api/')) {
      return res.status(404).json({ message: `Unknown API route: ${req.method} ${req.path}` });
    }
    const clean = req.path.replace(/\/+$/, '') || '/';
    const file = clean === '/' ? 'index.html' : `${clean.slice(1)}.html`;
    res.sendFile(path.join(WEB_DIR, file), (err) => (err ? next() : undefined));
  });

  app.use((req, res) => {
    if (req.path.startsWith('/api/')) return res.status(404).json({ message: 'Not found' });
    return res.status(404).sendFile(path.join(WEB_DIR, '404.html'));
  });
} else {
  app.use((req, res) => {
    if (req.path.startsWith('/api/')) return res.status(404).json({ message: 'Not found' });
    return res.status(503).type('html').send(SETUP_PAGE);
  });
}

// First boot on a fresh host: create the admin from ADMIN_EMAIL / ADMIN_PASSWORD
// and load the starter catalog, so deployment needs no extra command.
try {
  const seeded = seedDefaults();
  if (seeded.adminCreated) console.log(`[seed] admin created: ${seeded.adminEmail}`);
  if (seeded.channelsAdded) console.log(`[seed] channels added: ${seeded.channelsAdded}`);
} catch (err) {
  console.error('[seed] could not prepare starter data:', err.message);
}

app.listen(PORT, () => {
  const store = db.read();
  console.log(`iRadio Corporation running on http://localhost:${PORT}`);
  console.log(`  channels: ${store.channels.length} | admins: ${store.users.length} | data: ${db.DB_FILE}`);
});
