/* Home page - slogan showcase, counters, featured stations */
(function () {
  'use strict';
  const { initPreloader } = window.IRadio;

  initPreloader();

  /* slogan showcase ------------------------------------------------------- */
  const stage = document.getElementById('sloganStage');
  const dots = document.getElementById('sloganDots');
  const slogans = [
    { text: '🌱 Save Tree', cls: 'tree' },
    { text: '⚡ Save Energy', cls: 'energy' },
    { text: '🇮🇳 Save Power of Nation', cls: 'nation' },
  ];

  if (stage) {
    for (let i = 0; i < 34; i += 1) {
      const p = document.createElement('div');
      p.className = 'particle';
      p.style.left = `${Math.random() * 100}%`;
      p.style.animationDuration = `${6 + Math.random() * 9}s`;
      p.style.animationDelay = `${Math.random() * 6}s`;
      stage.appendChild(p);
    }

    const label = stage.querySelector('.slogan');
    let index = 0;

    const show = (next) => {
      index = (next + slogans.length) % slogans.length;
      label.classList.add('swap');
      setTimeout(() => {
        label.className = `slogan ${slogans[index].cls}`;
        label.textContent = slogans[index].text;
        label.classList.remove('swap');
      }, 260);
      [...dots.children].forEach((dot, i) => dot.classList.toggle('active', i === index));
    };

    slogans.forEach((s, i) => {
      const dot = document.createElement('button');
      dot.type = 'button';
      dot.setAttribute('aria-label', `Show message ${i + 1}`);
      if (i === 0) dot.classList.add('active');
      dot.addEventListener('click', () => show(i));
      dots.appendChild(dot);
    });

    let timer = setInterval(() => show(index + 1), 3200);
    stage.addEventListener('mouseenter', () => clearInterval(timer));
    stage.addEventListener('mouseleave', () => {
      clearInterval(timer);
      timer = setInterval(() => show(index + 1), 3200);
    });
  }

  /* animated counters ----------------------------------------------------- */
  const counters = document.querySelectorAll('[data-count]');
  if (counters.length && 'IntersectionObserver' in window) {
    const io = new IntersectionObserver((entries) => {
      entries.forEach((entry) => {
        if (!entry.isIntersecting) return;
        const el = entry.target;
        const target = Number(el.dataset.count || 0);
        const suffix = el.dataset.suffix || '';
        const start = performance.now();
        const duration = 1100;
        const tick = (now) => {
          const progress = Math.min(1, (now - start) / duration);
          const eased = 1 - Math.pow(1 - progress, 3);
          el.textContent = `${Math.round(target * eased)}${suffix}`;
          if (progress < 1) requestAnimationFrame(tick);
        };
        requestAnimationFrame(tick);
        io.unobserve(el);
      });
    }, { threshold: 0.4 });
    counters.forEach((el) => io.observe(el));
  }

  /* featured stations ----------------------------------------------------- */
  window.Stations.loadFeatured(document.getElementById('featuredStations'));
})();
