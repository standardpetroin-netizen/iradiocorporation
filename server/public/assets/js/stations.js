/* Station cards - shared by the home page and the catalog */
(function () {
  'use strict';
  const { api, escapeHtml, initials, genreLabel, Player } = window.IRadio;

  const registry = new Map();

  function cardHtml(channel) {
    const logo = channel.logo_url
      ? `<img src="${escapeHtml(channel.logo_url)}" alt="${escapeHtml(channel.name)} logo" loading="lazy" onerror="this.remove()">`
      : escapeHtml(initials(channel.name));
    const hasVideo = !!channel.video_url;
    return `
      <article class="station" data-station="${escapeHtml(channel.id)}">
        <div class="station-top">
          <div class="station-logo">${logo}</div>
          <div style="min-width:0">
            <div class="station-name">${escapeHtml(channel.name)}</div>
            <div class="station-meta">
              <span class="tag">${escapeHtml(genreLabel(channel.genre))}</span>
              <span class="tag live">● Live</span>
              ${hasVideo ? '<span class="tag video">Video</span>' : ''}
            </div>
          </div>
        </div>
        <p>${escapeHtml(channel.description || 'Live radio stream from iRadio Corporation.')}</p>
        <div class="station-actions">
          <button class="play-btn" data-play="${escapeHtml(channel.id)}">
            <span class="js-play-icon">
              <svg viewBox="0 0 24 24" fill="currentColor"><path d="M8 5.5v13a1 1 0 0 0 1.5.86l10-6.5a1 1 0 0 0 0-1.72l-10-6.5A1 1 0 0 0 8 5.5Z"/></svg>
            </span>
            <span class="js-play-label">Listen Live</span>
          </button>
        </div>
      </article>`;
  }

  function paint(container) {
    const { channel, playing } = Player.state;
    container.querySelectorAll('[data-station]').forEach((el) => {
      const active = channel && el.dataset.station === channel.id;
      el.classList.toggle('is-playing', !!active);
      const label = el.querySelector('.js-play-label');
      if (label) label.textContent = active && playing ? 'Playing' : active ? 'Paused' : 'Listen Live';
    });
  }

  function mount(container, channels) {
    channels.forEach((c) => registry.set(c.id, c));
    container.innerHTML = channels.map(cardHtml).join('');
    container.addEventListener('click', (event) => {
      const btn = event.target.closest('[data-play]');
      if (!btn) return;
      const channel = registry.get(btn.dataset.play);
      if (channel) Player.play(channel);
    });
    Player.subscribe(() => paint(container));
    paint(container);
  }

  function emptyHtml(title, text) {
    return `<div class="empty-state" style="grid-column:1/-1"><strong>${escapeHtml(title)}</strong>${escapeHtml(text)}</div>`;
  }

  async function loadFeatured(container) {
    if (!container) return;
    try {
      const featured = await api.get('/radio/featured');
      const channels = featured.length ? featured : (await api.get('/radio/channels')).slice(0, 3);
      if (!channels.length) {
        container.innerHTML = emptyHtml('No stations on air yet', 'Sign in to the admin panel to add the first channel.');
        return;
      }
      mount(container, channels.slice(0, 3));
    } catch (err) {
      container.innerHTML = emptyHtml('Stations are unavailable', 'The catalog service could not be reached. Please try again in a moment.');
    }
  }

  window.Stations = { mount, loadFeatured, emptyHtml, cardHtml, paint };
})();
