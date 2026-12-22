/* iRadio Corporation - shared front-end helpers (nav, toasts, api, player) */
(function () {
  'use strict';

  const API = window.IRADIO_API || '/api';
  const TOKEN_KEY = 'iradio.admin.token';

  /* ------------------------------------------------------------------- api */
  async function request(path, options = {}) {
    const headers = { ...(options.headers || {}) };
    if (options.body !== undefined && !(options.body instanceof FormData)) {
      headers['Content-Type'] = 'application/json';
    }
    const token = localStorage.getItem(TOKEN_KEY);
    if (options.auth && token) headers.Authorization = `Bearer ${token}`;

    const res = await fetch(`${API}${path}`, {
      ...options,
      headers,
      body:
        options.body !== undefined && !(options.body instanceof FormData)
          ? JSON.stringify(options.body)
          : options.body,
    });

    const text = await res.text();
    let data = null;
    try {
      data = text ? JSON.parse(text) : null;
    } catch {
      data = { message: text };
    }
    if (!res.ok) {
      const err = new Error((data && data.message) || `Request failed (${res.status})`);
      err.status = res.status;
      err.errors = (data && data.errors) || null;
      throw err;
    }
    return data;
  }

  const api = {
    get: (path, auth) => request(path, { method: 'GET', auth }),
    post: (path, body, auth) => request(path, { method: 'POST', body, auth }),
    put: (path, body, auth) => request(path, { method: 'PUT', body, auth }),
    patch: (path, body, auth) => request(path, { method: 'PATCH', body, auth }),
    del: (path, auth) => request(path, { method: 'DELETE', auth }),
    tokenKey: TOKEN_KEY,
  };

  /* ----------------------------------------------------------------- toast */
  function toast(message, type = 'success', ttl = 3800) {
    let stack = document.querySelector('.toast-stack');
    if (!stack) {
      stack = document.createElement('div');
      stack.className = 'toast-stack';
      document.body.appendChild(stack);
    }
    const el = document.createElement('div');
    el.className = `toast ${type}`;
    el.textContent = message;
    stack.appendChild(el);
    setTimeout(() => {
      el.style.transition = 'opacity .3s ease, transform .3s ease';
      el.style.opacity = '0';
      el.style.transform = 'translateX(20px)';
      setTimeout(() => el.remove(), 320);
    }, ttl);
  }

  /* ------------------------------------------------------------------ util */
  function escapeHtml(value) {
    return String(value == null ? '' : value).replace(/[&<>"']/g, (c) => ({
      '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;',
    }[c]));
  }

  function initials(name) {
    return String(name || 'iR')
      .split(/\s+/)
      .filter(Boolean)
      .slice(0, 2)
      .map((w) => w[0].toUpperCase())
      .join('');
  }

  const GENRE_LABELS = {
    music: 'Music',
    news: 'News',
    talk_shows: 'Talk Shows',
    sports: 'Sports',
    jazz: 'Jazz',
    rock: 'Rock',
    classical: 'Classical',
    electronic: 'Electronic',
  };
  const genreLabel = (value) => GENRE_LABELS[value] || (value ? String(value).replace(/_/g, ' ') : 'Radio');

  function formatDate(iso) {
    if (!iso) return '';
    const d = new Date(iso);
    if (Number.isNaN(d.getTime())) return '';
    return d.toLocaleString(undefined, {
      day: '2-digit', month: 'short', year: 'numeric', hour: '2-digit', minute: '2-digit',
    });
  }

  /* ------------------------------------------------------------------- nav */
  function initNav() {
    const toggle = document.querySelector('.nav-toggle');
    const menu = document.querySelector('.mobile-menu');
    if (toggle && menu) {
      toggle.addEventListener('click', () => {
        const open = menu.classList.toggle('open');
        toggle.setAttribute('aria-expanded', String(open));
      });
    }
    const page = (location.pathname.split('/').pop() || 'index.html').replace('.html', '') || 'index';
    document.querySelectorAll('[data-nav]').forEach((link) => {
      if (link.dataset.nav === page) link.classList.add('active');
    });
    const year = document.querySelector('[data-year]');
    if (year) year.textContent = new Date().getFullYear();
  }

  /* ------------------------------------------------------------- preloader */
  function initPreloader() {
    const preloader = document.getElementById('preloader');
    if (!preloader) return;
    for (let i = 0; i < 40; i += 1) {
      const p = document.createElement('div');
      p.className = 'particle';
      p.style.left = `${Math.random() * 100}vw`;
      p.style.animationDuration = `${5 + Math.random() * 10}s`;
      preloader.appendChild(p);
    }
    const slogans = [
      { text: '🌱 Save Tree', cls: 'tree' },
      { text: '⚡ Save Energy', cls: 'energy' },
      { text: '🇮🇳 Save Power of Nation', cls: 'nation' },
    ];
    const el = preloader.querySelector('.slogan');
    let i = 0;
    const timer = setInterval(() => {
      i = (i + 1) % slogans.length;
      if (el) {
        el.className = `slogan ${slogans[i].cls}`;
        el.textContent = slogans[i].text;
      }
    }, 1500);
    const done = () => {
      clearInterval(timer);
      preloader.classList.add('hide');
      setTimeout(() => preloader.remove(), 700);
    };
    if (document.readyState === 'complete') setTimeout(done, 2400);
    else window.addEventListener('load', () => setTimeout(done, 2200));
  }

  /* ---------------------------------------------------------------- youtube */
  // i Radio 99.9 is the station's video channel: wherever the site shows video
  // (player panel, Live TV page, home video section) this channel runs.
  const YT = {
    channelId: 'UCKkEbFWz52FVJZuJpU1l2OQ',
    handle: '@iradio99.9',
    channelUrl: 'https://www.youtube.com/@iradio99.9',
    uploadsPlaylistId: 'UUKkEbFWz52FVJZuJpU1l2OQ',
  };

  function ytPlaylistId() {
    return YT.uploadsPlaylistId || `UU${String(YT.channelId).slice(2)}`;
  }

  function ytApplyConfig(config) {
    if (!config) return;
    if (config.channelId) YT.channelId = config.channelId;
    if (config.handle) YT.handle = config.handle;
    if (config.channelUrl) YT.channelUrl = config.channelUrl;
    if (config.uploadsPlaylistId) YT.uploadsPlaylistId = config.uploadsPlaylistId;
  }

  function ytIframe(kind = 'live', autoplay = false) {
    const src =
      kind === 'uploads'
        ? `https://www.youtube.com/embed/videoseries?list=${ytPlaylistId()}&rel=0&autoplay=${autoplay ? 1 : 0}`
        : `https://www.youtube.com/embed/live_stream?channel=${YT.channelId}&rel=0&autoplay=${autoplay ? 1 : 0}`;
    return `<iframe src="${src}" title="i Radio 99.9 live video" allow="autoplay; encrypted-media; picture-in-picture; fullscreen" allowfullscreen loading="lazy"></iframe>`;
  }

  function ytVideoIframe(id, autoplay = false) {
    const src = `https://www.youtube.com/embed/${id}?rel=0&playsinline=1&autoplay=${autoplay ? 1 : 0}`;
    return `<iframe src="${src}" title="i Radio 99.9 video" allow="autoplay; encrypted-media; picture-in-picture; fullscreen" allowfullscreen></iframe>`;
  }

  function ytUploadsEmbed(autoplay = false) {
    return `https://www.youtube.com/embed/videoseries?list=${ytPlaylistId()}&rel=0&autoplay=${autoplay ? 1 : 0}`;
  }

  function ytVideoId(url) {
    const match = String(url || '').match(
      /(?:youtube\.com\/(?:watch\?v=|live\/|embed\/|shorts\/)|youtu\.be\/)([\w-]{6,})/
    );
    return match ? match[1] : null;
  }

  /**
   * Turn any video reference into an embeddable URL.
   * - empty, @handle, /channel/, /c/, /user/ -> the channel's uploads playlist
   *   (every video plays automatically, newest first)
   * - an explicit live_stream link -> the live embed
   * - a normal YouTube video link -> that video
   * - anything else -> null (caller renders a plain <video> tag)
   */
  function ytEmbedSrc(url, { autoplay = false } = {}) {
    const raw = String(url || '').trim();
    const flag = `autoplay=${autoplay ? 1 : 0}&rel=0`;
    if (!raw) return `https://www.youtube.com/embed/live_stream?channel=${YT.channelId}&${flag}`;
    if (/^@/.test(raw) || /youtube\.com\/(@|channel\/|c\/|user\/)/i.test(raw) || /live_stream/i.test(raw)) {
      return `https://www.youtube.com/embed/live_stream?channel=${YT.channelId}&${flag}`;
    }
    const id = ytVideoId(raw);
    if (id) return `https://www.youtube.com/embed/${id}?${flag}`;
    if (/^[\w-]{11}$/.test(raw)) return `https://www.youtube.com/embed/${raw}?${flag}`;
    return null;
  }

  /* ---------------------------------------------------------------- player */
  const Player = (function () {
    let audio = null;
    let state = { channel: null, playing: false };
    const listeners = new Set();

    function ensure() {
      if (audio) return audio;
      audio = new Audio();
      audio.preload = 'none';
      audio.addEventListener('playing', () => {
        state.playing = true;
        emit();
      });
      audio.addEventListener('pause', () => {
        state.playing = false;
        emit();
      });
      audio.addEventListener('error', () => {
        const err = document.querySelector('.player-error');
        if (err) {
          err.textContent = 'This stream is not responding right now. Try another station.';
          err.classList.add('show');
        }
      });
      return audio;
    }

    function emit() {
      listeners.forEach((fn) => fn({ ...state }));
    }

    function subscribe(fn) {
      listeners.add(fn);
      fn({ ...state });
      return () => listeners.delete(fn);
    }

    function play(channel) {
      ensure();
      if (state.channel && state.channel.id === channel.id) {
        toggle();
        return;
      }
      state.channel = channel;
      const err = document.querySelector('.player-error');
      if (err) err.classList.remove('show');
      audio.src = channel.stream_url;
      audio.play().catch(() => {
        const box = document.querySelector('.player-error');
        if (box) {
          box.textContent = 'Your browser blocked playback. Press play again to start the stream.';
          box.classList.add('show');
        }
      });
      render();
      emit();
    }

    function toggle() {
      if (!audio || !state.channel) return;
      if (audio.paused) audio.play().catch(() => {});
      else audio.pause();
    }

    function stop() {
      if (audio) {
        audio.pause();
        audio.removeAttribute('src');
        audio.load();
      }
      state = { channel: null, playing: false };
      const bar = document.querySelector('.player');
      if (bar) bar.classList.remove('open', 'expanded');
      emit();
    }

    function setVolume(v) {
      ensure();
      audio.volume = Number(v);
    }

    function render() {
      const bar = document.querySelector('.player');
      if (!bar || !state.channel) return;
      const ch = state.channel;
      bar.classList.add('open');
      bar.querySelector('.player-name').textContent = ch.name;
      bar.querySelector('.player-sub').innerHTML = `<span class="live-dot"></span>${escapeHtml(genreLabel(ch.genre))} · Live stream`;
      const logo = bar.querySelector('.player-logo');
      logo.innerHTML = ch.logo_url
        ? `<img src="${escapeHtml(ch.logo_url)}" alt="" onerror="this.remove()">`
        : escapeHtml(initials(ch.name));
      bar.querySelectorAll('.js-play-icon').forEach((el) => {
        el.innerHTML = state.playing
          ? '<svg viewBox="0 0 24 24" fill="currentColor"><rect x="6" y="5" width="4" height="14" rx="1"/><rect x="14" y="5" width="4" height="14" rx="1"/></svg>'
          : '<svg viewBox="0 0 24 24" fill="currentColor"><path d="M8 5.5v13a1 1 0 0 0 1.5.86l10-6.5a1 1 0 0 0 0-1.72l-10-6.5A1 1 0 0 0 8 5.5Z"/></svg>';
      });

      const videoBox = bar.querySelector('.player-video');
      if (videoBox) {
        const embed = ytEmbedSrc(ch.video_url, { autoplay: false });
        videoBox.innerHTML = embed
          ? `<iframe src="${escapeHtml(embed)}" title="${escapeHtml(ch.name)} live video" allow="autoplay; encrypted-media; picture-in-picture; fullscreen" allowfullscreen></iframe>`
          : ch.video_url
            ? `<video src="${escapeHtml(ch.video_url)}" controls playsinline style="width:100%;height:100%;object-fit:cover"></video>`
            : YT.firstVideoId
              ? ytVideoIframe(YT.firstVideoId)
              : ytIframe('uploads');
      }
      const videoCaption = bar.querySelector('.player-video-caption');
      if (videoCaption) {
        videoCaption.innerHTML = `${YT.handle} · videos from our channel <a href="${YT.channelUrl}" target="_blank" rel="noopener">open on YouTube</a>`;
      }
    }

    function init() {
      const bar = document.querySelector('.player');
      if (!bar) return;
      bar.querySelector('.js-player-toggle')?.addEventListener('click', toggle);
      bar.querySelector('.js-player-close')?.addEventListener('click', stop);
      bar.querySelector('.js-player-expand')?.addEventListener('click', () => {
        bar.classList.toggle('expanded');
        render();
      });
      const vol = bar.querySelector('.js-player-volume');
      if (vol) {
        vol.addEventListener('input', (e) => setVolume(e.target.value));
        setVolume(vol.value);
      }
      subscribe(render);
    }

    return { play, toggle, stop, init, subscribe, get state() { return { ...state }; } };
  })();


  /* ------------------------------------------------- editable site settings */
  const siteReady = (async () => {
    try {
      const res = await fetch(`${API}/site`, { headers: { accept: 'application/json' } });
      if (!res.ok) throw new Error('site settings unavailable');
      const site = await res.json();
      ytApplyConfig(site.youtube);
      applySite(site);
      document.dispatchEvent(new CustomEvent('iradio:site', { detail: site }));
      return site;
    } catch (err) {
      return null;
    }
  })();

  function applySite(site) {
    if (!site) return;
    document.querySelectorAll('[data-site]').forEach((el) => {
      const value = site[el.dataset.site];
      if (typeof value === 'string' && value) el.textContent = value;
    });
    document.querySelectorAll('[data-site-href]').forEach((el) => {
      const field = el.dataset.siteHref;
      let value = site[field];
      if (typeof value !== 'string' || !value) return;
      if (field === 'email') value = `mailto:${value}`;
      if (field === 'phone') value = `tel:${value.replace(/[^+\d]/g, '')}`;
      {
        el.setAttribute('href', value);
        if (value.startsWith('http')) {
          el.setAttribute('target', '_blank');
          el.setAttribute('rel', 'noopener');
        }
      }
    });
    document.querySelectorAll('[data-stat]').forEach((el) => {
      const index = Number(el.dataset.stat);
      const stat = (site.stats || [])[index];
      if (!stat) return;
      const valueEl = el.querySelector('[data-stat-value]');
      const labelEl = el.querySelector('[data-stat-label]');
      if (valueEl && stat.value) valueEl.textContent = stat.value;
      if (labelEl && stat.label) labelEl.textContent = stat.label;
    });
  }

  document.addEventListener('DOMContentLoaded', () => {
    initNav();
    Player.init();
  });

  window.IRadio = {
    api, toast, escapeHtml, initials, genreLabel, formatDate, Player, initPreloader, GENRE_LABELS,
    YT, ytIframe, ytVideoIframe, ytVideoId, ytEmbedSrc, ytUploadsEmbed, ytPlaylistId, siteReady, applySite,
  };
})();
