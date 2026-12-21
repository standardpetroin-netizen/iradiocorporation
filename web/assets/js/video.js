/* Live video - i Radio 99.9 YouTube channel
   Click to load keeps the iframe (and YouTube's player) out of the page until
   someone actually wants to watch. */
(function () {
  'use strict';
  const { ytIframe, YT } = window.IRadio;

  function load(frame, kind, autoplay) {
    const box = frame.querySelector('.video-stage') || frame;
    box.innerHTML = ytIframe(kind, autoplay);
    frame.dataset.loaded = kind;
  }

  document.querySelectorAll('[data-video-frame]').forEach((frame) => {
    const kind = frame.dataset.videoFrame === 'uploads' ? 'uploads' : 'live';
    const poster = frame.querySelector('.video-poster');
    if (poster) {
      poster.addEventListener('click', () => load(frame, kind, true));
    }

    const tabs = document.querySelector(`[data-video-tabs="${frame.id}"]`);
    if (tabs) {
      tabs.addEventListener('click', (event) => {
        const btn = event.target.closest('[data-kind]');
        if (!btn) return;
        tabs.querySelectorAll('[data-kind]').forEach((b) => b.classList.toggle('active', b === btn));
        load(frame, btn.dataset.kind, true);
      });
    }
  });

  document.querySelectorAll('[data-yt-link]').forEach((link) => {
    link.setAttribute('href', YT.channelUrl);
  });
})();
