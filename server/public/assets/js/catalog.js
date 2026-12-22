/* Catalog page - search, genre filter, sort and playback */
(function () {
  'use strict';
  const { api, escapeHtml, GENRE_LABELS } = window.IRadio;
  const { mount, loadFeatured, emptyHtml } = window.Stations;

  const grid = document.getElementById('stationGrid');
  const countEl = document.getElementById('resultCount');
  const chips = document.getElementById('genreChips');
  const search = document.getElementById('searchInput');
  const sort = document.getElementById('sortSelect');
  const featuredSection = document.getElementById('featuredSection');

  let channels = [];
  let genre = 'all';
  let query = '';

  function renderChips() {
    const used = new Set(channels.map((c) => c.genre));
    const options = Object.entries(GENRE_LABELS).filter(([value]) => used.has(value));
    chips.innerHTML = [
      '<button class="chip active" data-genre="all">All stations</button>',
      ...options.map(([value, label]) => `<button class="chip" data-genre="${value}">${label}</button>`),
    ].join('');
    chips.addEventListener('click', (event) => {
      const btn = event.target.closest('[data-genre]');
      if (!btn) return;
      genre = btn.dataset.genre;
      chips.querySelectorAll('.chip').forEach((c) => c.classList.toggle('active', c === btn));
      paint();
    });
  }

  function visible() {
    const q = query.trim().toLowerCase();
    let list = channels.filter((c) => genre === 'all' || c.genre === genre);
    if (q) {
      list = list.filter((c) =>
        c.name.toLowerCase().includes(q) ||
        (c.description || '').toLowerCase().includes(q) ||
        (GENRE_LABELS[c.genre] || c.genre || '').toLowerCase().includes(q)
      );
    }
    const mode = sort.value;
    list = [...list];
    if (mode === 'name') list.sort((a, b) => a.name.localeCompare(b.name));
    else if (mode === 'genre') list.sort((a, b) => (a.genre || '').localeCompare(b.genre || '') || a.name.localeCompare(b.name));
    else list.sort((a, b) => new Date(b.createdAt || 0) - new Date(a.createdAt || 0));
    return list;
  }

  function paint() {
    const list = visible();
    countEl.textContent = `${list.length} station${list.length === 1 ? '' : 's'} found`;
    if (!list.length) {
      grid.innerHTML = emptyHtml('No stations match your search', 'Try a different keyword or pick another genre.');
      return;
    }
    mount(grid, list);
    featuredSection.style.display = genre === 'all' && !query.trim() ? 'block' : 'none';
  }

  async function init() {
    try {
      channels = await api.get('/radio/channels');
    } catch (err) {
      countEl.textContent = '';
      grid.innerHTML = emptyHtml('Catalog unavailable', 'We could not load the station list. Please refresh in a moment.');
      return;
    }
    renderChips();
    paint();
    loadFeatured(document.getElementById('featuredGrid'));
  }

  let debounce;
  search.addEventListener('input', (event) => {
    query = event.target.value;
    clearTimeout(debounce);
    debounce = setTimeout(paint, 180);
  });
  sort.addEventListener('change', paint);

  init();
})();
