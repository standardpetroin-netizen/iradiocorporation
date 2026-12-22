/**
 * Editable site settings - everything the admin panel can change without
 * touching code. Stored in db.settings and served publicly at /api/site.
 */
const DEFAULT_SITE = {
  siteName: 'iRadio Corporation',
  tagline: 'Listen to your favourite radio channels anytime, anywhere.',
  heroTitle: 'Empowering Communities Through The Power of Radio',
  heroSubtitle:
    'I Radio Corporation is committed to bringing information, education and entertainment to communities that have limited access to traditional media.',
  aboutTitle: 'Who We Are',
  aboutText:
    'I Radio Corporation, founded by Narhari Patil, is committed to bringing information, education and entertainment to communities that have limited access to traditional media. We believe radio is the most inclusive medium - free, local and available even where the internet is weak.',
  founder: 'Narhari Patil',
  email: 'narharipatil1969@gmail.com',
  phone: '+91 7709979585',
  address: 'iRadio Corporation, India',
  facebook: 'https://facebook.com',
  instagram: 'https://instagram.com',
  twitter: 'https://twitter.com',
  youtube: 'https://www.youtube.com/@iradio99.9',
  youtubeHandle: '@iradio99.9',
  youtubeChannelId: 'UCKkEbFWz52FVJZuJpU1l2OQ',
  stats: [
    { value: '100+', label: 'Programs Broadcasted' },
    { value: '50K+', label: 'Listeners Impacted' },
    { value: '24/7', label: 'Availability' },
    { value: '10+', label: 'Social Initiatives' },
  ],
};

const TEXT_FIELDS = [
  'siteName',
  'tagline',
  'heroTitle',
  'heroSubtitle',
  'aboutTitle',
  'aboutText',
  'founder',
  'email',
  'phone',
  'address',
  'facebook',
  'instagram',
  'twitter',
  'youtube',
  'youtubeHandle',
  'youtubeChannelId',
];

function cleanText(value, max = 400) {
  return String(value === undefined || value === null ? '' : value)
    .replace(/\s+/g, ' ')
    .trim()
    .slice(0, max);
}

function cleanChannelId(value) {
  const raw = cleanText(value, 80);
  const match = raw.match(/UC[A-Za-z0-9_-]{22}/);
  return match ? match[0] : '';
}

/** Merge stored settings over the defaults. */
function getSettings(store) {
  const saved = (store && store.settings) || {};
  const merged = { ...DEFAULT_SITE };
  for (const field of TEXT_FIELDS) {
    if (typeof saved[field] === 'string' && saved[field].trim()) {
      merged[field] = saved[field].trim();
    }
  }
  if (Array.isArray(saved.stats) && saved.stats.length) {
    merged.stats = saved.stats
      .slice(0, 4)
      .map((s) => ({ value: cleanText(s.value, 20), label: cleanText(s.label, 60) }))
      .filter((s) => s.value || s.label);
  }
  return merged;
}

/** Validate an admin update and return only the stored part. */
function normalizeSettings(input) {
  const out = {};
  for (const field of TEXT_FIELDS) {
    if (input[field] !== undefined) {
      out[field] =
        field === 'youtubeChannelId' ? cleanChannelId(input[field]) : cleanText(input[field], 600);
    }
  }
  if (Array.isArray(input.stats)) {
    out.stats = input.stats
      .slice(0, 4)
      .map((s) => ({ value: cleanText(s && s.value, 20), label: cleanText(s && s.label, 60) }))
      .filter((s) => s.value || s.label);
  }
  return out;
}

/** Embed URLs derived from the channel id - no API key needed. */
function youtubeInfo(settings) {
  const channelId = cleanChannelId(settings.youtubeChannelId) || DEFAULT_SITE.youtubeChannelId;
  const handle = settings.youtubeHandle || DEFAULT_SITE.youtubeHandle;
  const uploads = `UU${channelId.slice(2)}`;
  return {
    channelId,
    handle,
    channelUrl: handle.startsWith('http')
      ? handle
      : `https://www.youtube.com/${handle.startsWith('@') ? handle : '@' + handle}`,
    uploadsPlaylistId: uploads,
    liveEmbed: `https://www.youtube.com/embed/live_stream?channel=${channelId}&rel=0`,
    uploadsEmbed: `https://www.youtube.com/embed/videoseries?list=${uploads}&rel=0`,
  };
}

module.exports = { DEFAULT_SITE, getSettings, normalizeSettings, youtubeInfo, cleanChannelId };
