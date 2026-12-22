/* Live video - i Radio 99.9 channel.
   The channel's videos come from /api/youtube/videos (no API key), newest first.
   One video plays at a time by id: playlist embeds showed "Video unavailable"
   for this channel, single video embeds work. */
(function () {
  'use strict';
  const { api, ytVideoIframe, escapeHtml, YT } = window.IRadio;

  const state = { videos: [], current: null, live: null };

  function playerFrame() {
    return document.querySelector('[data-video-frame]');
  }

  function load(id, autoplay = true) {
    const frame = playerFrame();
    if (!frame || !id) return;
    state.current = id;
    frame.dataset.loaded = id;
    frame.innerHTML = ytVideoIframe(id, autoplay);
    frame.scrollIntoView({ behavior: 'smooth', block: 'center' });
  }

  function posterMarkup(video) {
    const thumb = video ? video.thumbnail : '';
    const title = video ? video.title : 'Watch our videos';
    return `
      <button class="video-poster" type="button" ${thumb ? `style="background-image:linear-gradient(rgba(2,6,23,.55),rgba(2,6,23,.75)),url('${escapeHtml(thumb)}');background-size:cover;background-position:center"` : ''}>
        <span class="live-pill" data-live-badge hidden><span class="live-dot"></span> Live now</span>
        <span class="play-ring">
          <svg viewBox="0 0 24 24" fill="currentColor" width="26" height="26"><path d="M8 5.5v13a1 1 0 0 0 1.5.86l10-6.5a1 1 0 0 0 0-1.72l-10-6.5A1 1 0 0 0 8 5.5Z"/></svg>
        </span>
        <strong data-live-poster-title>${escapeHtml(title)}</strong>
        <span data-live-poster-sub>${state.videos.length} videos from ${escapeHtml(YT.handle)}</span>
      </button>`;
  }

  function renderGrid() {
    const grid = document.querySelector('[data-video-grid]');
    if (!grid) return;
    if (!state.videos.length) {
      grid.innerHTML = `<p class="muted">No videos found yet. <a href="${YT.channelUrl}" target="_blank" rel="noopener">Open the channel on YouTube</a>.</p>`;
      return;
    }
    grid.innerHTML = state.videos
      .map(
        (v, i) => `
      <button class="video-card${v.id === state.current ? ' playing' : ''}" type="button" data-video-id="${escapeHtml(v.id)}">
        <span class="video-thumb" style="background-image:url('${escapeHtml(v.thumbnail)}')">
          ${v.duration ? `<span class="video-time">${escapeHtml(v.duration)}</span>` : ''}
        </span>
        <span class="video-title">${escapeHtml(v.title)}</span>
        <span class="video-sub">${i === 0 ? 'Latest upload' : 'Watch now'}</span>
      </button>`
      )
      .join('');
    grid.querySelectorAll('[data-video-id]').forEach((card) => {
      card.addEventListener('click', () => load(card.dataset.videoId));
    });
  }

  function showLive() {
    if (!state.live) return;
    document.querySelectorAll('[data-live-badge]').forEach((el) => (el.hidden = false));
    const title = document.querySelector('[data-live-poster-title]');
    const sub = document.querySelector('[data-live-poster-sub]');
    if (title) title.textContent = 'We are live now';
    if (sub) sub.textContent = 'Tap to watch the live stream';
    const frame = playerFrame();
    if (frame) frame.dataset.live = '1';
  }

  async function init() {
    const frame = playerFrame();
    try {
      const [feed, live] = await Promise.all([
        api.get('/youtube/videos'),
        api.get('/youtube/live').catch(() => null),
      ]);
      state.videos = (feed && feed.videos) || [];
      state.live = live && live.live ? live : null;
    } catch (err) {
      state.videos = [];
    }

    if (frame) {
      const first = state.videos[0];
      frame.innerHTML = posterMarkup(first);
      frame.querySelector('.video-poster')?.addEventListener('click', () => {
        if (state.live && state.live.videoId) load(state.live.videoId);
        else if (state.live) {
          frame.innerHTML = `<iframe src="${YT.liveEmbed}" title="i Radio 99.9 live" allow="autoplay; encrypted-media; picture-in-picture; fullscreen" allowfullscreen></iframe>`;
        } else if (first) load(first.id);
      });
    }

    renderGrid();
    if (state.live) showLive();

    document.querySelectorAll('[data-yt-link]').forEach((link) => {
      link.setAttribute('href', YT.channelUrl);
    });
  }

  document.addEventListener('DOMContentLoaded', init);
  window.IRadio.videoFeed = state;
})();
