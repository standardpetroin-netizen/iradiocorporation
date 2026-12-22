/**
 * Channel video feed without any API key.
 *
 * YouTube's public channel page is scraped for the newest uploads and cached,
 * so the website and the app can list every video and play it by id. The old
 * playlist embed showed "Video unavailable" for this channel, while single
 * video embeds work, so the front-end plays one video at a time from this list.
 */
const CACHE_MS = 10 * 60 * 1000;

let cache = { at: 0, key: '', data: null };

const HEADERS = {
  'user-agent':
    'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0 Safari/537.36',
  'accept-language': 'en-US,en;q=0.9',
};

function decode(str) {
  try {
    return JSON.parse(`"${str}"`);
  } catch {
    return str;
  }
}

function parseVideos(html, limit = 24) {
  const videos = [];
  const blocks = html.split('"lockupViewModel"').slice(1);
  for (const block of blocks) {
    const thumb = block.match(/i\.ytimg\.com\/vi\/([\w-]{11})\//);
    const title = block.match(/"title":\{"content":"((?:[^"\\]|\\.)*)"/);
    if (!thumb || !title) continue;
    const id = thumb[1];
    if (videos.some((v) => v.id === id)) continue;
    const duration = block.match(/"text":"(\d{1,2}:\d{2}(?::\d{2})?)"/);
    videos.push({
      id,
      title: decode(title[1]),
      duration: duration ? duration[1] : null,
      thumbnail: `https://i.ytimg.com/vi/${id}/hqdefault.jpg`,
      embed: `https://www.youtube.com/embed/${id}?rel=0&playsinline=1`,
      url: `https://www.youtube.com/watch?v=${id}`,
    });
    if (videos.length >= limit) break;
  }
  return videos;
}

async function fetchChannelVideos({ channelId, handle }) {
  const key = channelId || handle;
  if (cache.data && cache.key === key && Date.now() - cache.at < CACHE_MS) return cache.data;

  const targets = [];
  if (channelId) targets.push(`https://www.youtube.com/channel/${channelId}/videos`);
  if (handle) targets.push(`https://www.youtube.com/${handle.startsWith('@') ? handle : `@${handle}`}/videos`);

  for (const url of targets) {
    try {
      const res = await fetch(url, { headers: HEADERS, redirect: 'follow' });
      if (!res.ok) continue;
      const html = await res.text();
      const videos = parseVideos(html);
      if (videos.length) {
        cache = { at: Date.now(), key, data: videos };
        return videos;
      }
    } catch (err) {
      console.warn('[youtube] feed failed for', url, err.message);
    }
  }
  return cache.data && cache.key === key ? cache.data : [];
}

module.exports = { fetchChannelVideos, parseVideos };
