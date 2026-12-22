/* Live video - the i Radio 99.9 YouTube channel.
 *
 * The channel's uploads playlist is embedded by default, so every video the
 * channel publishes shows up and plays automatically (newest first). If the
 * channel is live at that moment, the player switches to the live stream.
 */
(function () {
  'use strict';
  const { ytUploadsEmbed, ytIframe, YT } = window.IRadio;

  function mount(frame, kind, autoplay) {
    const box = frame.querySelector('.video-stage') || frame;
    box.innerHTML =
      kind === 'live'
        ? ytIframe('live', autoplay)
        : ytIframe('uploads', autoplay);
    frame.dataset.loaded = kind;
  }

  async function liveState() {
    try {
      const res = await fetch('/api/youtube/live', { headers: { accept: 'application/json' } });
      if (!res.ok) return { live: false };
      return await res.json();
    } catch (err) {
      return { live: false };
    }
  }

  function paintLiveBadges(state) {
    document.querySelectorAll('[data-live-badge]').forEach((el) => {
      el.hidden = !state.live;
    });
    document.querySelectorAll('[data-live-only]').forEach((el) => {
      el.hidden = !state.live;
    });
    document.querySelectorAll('[data-live-poster-title]').forEach((el) => {
      el.textContent = state.live ? 'We are live right now' : 'Watch our videos';
    });
    document.querySelectorAll('[data-live-poster-sub]').forEach((el) => {
      el.textContent = state.live
        ? 'Press play to join the live broadcast'
        : 'Every video from our channel, newest first';
    });
  }

  document.querySelectorAll('[data-video-frame]').forEach((frame) => {
    const poster = frame.querySelector('.video-poster');
    const wantsLive = frame.dataset.videoFrame === 'live';
    if (poster) {
      poster.addEventListener('click', () => mount(frame, wantsLive ? 'live' : 'uploads', true));
    }
    if (frame.dataset.autoload === 'true') {
      mount(frame, wantsLive ? 'live' : 'uploads', false);
    }
  });

  document.querySelectorAll('[data-yt-link]').forEach((link) => {
    link.setAttribute('href', YT.channelUrl);
  });

  document.querySelectorAll('[data-live-play]').forEach((btn) => {
    btn.addEventListener('click', () => {
      const frame = document.querySelector('[data-video-frame]');
      if (frame) mount(frame, 'live', true);
    });
  });

  liveState().then(paintLiveBadges);
})();
