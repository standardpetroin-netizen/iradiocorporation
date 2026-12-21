/**
 * Seeds the database with an admin user and a starter channel catalog.
 *
 *   node seed.js            -> adds missing seed data, keeps existing rows
 *   node seed.js --reset    -> wipes db.json first (channels + messages)
 *
 * Credentials come from the environment when present:
 *   ADMIN_EMAIL     (default admin@iradiocorporation.com)
 *   ADMIN_PASSWORD  (default iRadio@2026  - change it after first login)
 */
const db = require('./db');

const reset = process.argv.includes('--reset');
const ADMIN_EMAIL = (process.env.ADMIN_EMAIL || 'admin@iradiocorporation.com').toLowerCase();
const ADMIN_PASSWORD = process.env.ADMIN_PASSWORD || 'iRadio@2026';

const AIR_STREAM = 'https://air.pc.cdn.bitgravity.com/air/live/pbaudio001/playlist.m3u8';

const SEED_CHANNELS = [
  {
    name: 'AIR FM Gold',
    stream_url: AIR_STREAM,
    genre: 'music',
    description: 'All India Radio - golden Hindi film classics, retro songs and hourly news.',
    is_featured: true,
  },
  {
    name: 'AIR Vividh Bharati',
    stream_url: AIR_STREAM,
    genre: 'music',
    description: 'The most loved All India Radio entertainment service: music, film songs and features.',
    is_featured: true,
    logo_url: 'https://res.cloudinary.com/dwg2xptz3/image/upload/v1766663318/iradio/logos/jwlitkytsbuco7x7pcwb.png',
  },
  {
    name: 'DD News',
    stream_url: AIR_STREAM,
    video_url: 'https://www.youtube.com/@DDNews/live',
    genre: 'news',
    description: 'Doordarshan national news - headlines, debates and public information bulletins.',
    is_featured: true,
    logo_url: 'https://res.cloudinary.com/dwg2xptz3/image/upload/v1767866526/iradio/logos/x87dtzcjbmag9g6upswt.png',
  },
  {
    name: 'BBC World Service',
    stream_url: 'https://stream.live.vc.bbcmedia.co.uk/bbc_world_service',
    video_url: 'https://www.youtube.com/@BBCNews/live',
    genre: 'news',
    description: 'Global news, analysis and documentaries from the BBC newsroom in London.',
    is_featured: true,
    logo_url: 'https://res.cloudinary.com/dwg2xptz3/image/upload/v1767866425/iradio/logos/w0nnnxqjsbqripiq5dg8.jpg',
  },
  {
    name: 'NPR News',
    stream_url: 'https://npr-ice.streamguys1.com/live.mp3',
    genre: 'talk_shows',
    description: 'American public radio: news magazines, interviews and long-form conversation.',
  },
  {
    name: 'Radio Paradise - Main Mix',
    stream_url: 'https://stream.radioparadise.com/rock-128',
    genre: 'rock',
    description: 'Hand-picked rock, indie and alternative - listener supported and always commercial free.',
  },
  {
    name: 'Radio Paradise - Mellow Mix',
    stream_url: 'https://stream.radioparadise.com/mellow-128',
    genre: 'jazz',
    description: 'A calm blend of jazz, acoustic and downtempo for quiet listening.',
  },
  {
    name: 'Radio Paradise - Global Mix',
    stream_url: 'https://stream.radioparadise.com/global-128',
    genre: 'electronic',
    description: 'World music, electronica and global grooves from every continent.',
  },
  {
    name: 'Radio Paradise - 2050',
    stream_url: 'https://stream.radioparadise.com/radio2050-128',
    genre: 'electronic',
    description: 'Future-facing electronic, ambient and experimental sets.',
  },
];

function run() {
  const data = reset
    ? { users: [], channels: [], messages: [], meta: { createdAt: new Date().toISOString() } }
    : db.read();

  const existingEmails = new Set(data.users.map((u) => u.email.toLowerCase()));
  if (!existingEmails.has(ADMIN_EMAIL)) {
    data.users.push({
      id: db.id(),
      name: 'iRadio Admin',
      email: ADMIN_EMAIL,
      password: db.hashPassword(ADMIN_PASSWORD),
      role: 'admin',
      createdAt: new Date().toISOString(),
    });
    console.log(`admin created: ${ADMIN_EMAIL}`);
  } else {
    console.log(`admin exists:  ${ADMIN_EMAIL}`);
  }

  const existingNames = new Set(data.channels.map((c) => c.name.toLowerCase()));
  let added = 0;
  for (const channel of SEED_CHANNELS) {
    if (existingNames.has(channel.name.toLowerCase())) continue;
    const now = new Date().toISOString();
    data.channels.push({
      id: db.id(),
      video_url: '',
      logo_url: '',
      description: '',
      is_featured: false,
      is_active: true,
      ...channel,
      createdAt: now,
      updatedAt: now,
    });
    added += 1;
  }

  db.write(data);
  console.log(`channels added: ${added} (total ${data.channels.length})`);
}

run();
