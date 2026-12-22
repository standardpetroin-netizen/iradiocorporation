/* Admin panel - login, channel CRUD, contact inbox */
(function () {
  'use strict';
  const { api, toast, escapeHtml, initials, genreLabel, formatDate } = window.IRadio;

  const loginView = document.getElementById('loginView');
  const dashboardView = document.getElementById('dashboardView');
  const loginForm = document.getElementById('loginForm');
  const logoutBtn = document.getElementById('logoutBtn');
  const channelRows = document.getElementById('channelRows');
  const messageList = document.getElementById('messageList');
  const channelModal = document.getElementById('channelModal');
  const channelForm = document.getElementById('channelForm');
  const confirmModal = document.getElementById('confirmModal');

  let channels = [];
  let pendingConfirm = null;

  /* -------------------------------------------------------------- session */
  function showLogin() {
    loginView.style.display = 'grid';
    dashboardView.style.display = 'none';
    logoutBtn.style.display = 'none';
  }

  function showDashboard(user) {
    loginView.style.display = 'none';
    dashboardView.style.display = 'block';
    logoutBtn.style.display = 'inline-flex';
    document.getElementById('whoami').textContent = user ? `Signed in as ${user.email}` : 'Signed in';
    loadAll();
  }

  async function restore() {
    if (!localStorage.getItem(api.tokenKey)) return showLogin();
    try {
      const { user } = await api.get('/auth/me', true);
      showDashboard(user);
    } catch {
      localStorage.removeItem(api.tokenKey);
      showLogin();
    }
  }

  loginForm.addEventListener('submit', async (event) => {
    event.preventDefault();
    const email = loginForm.elements.email.value.trim();
    const password = loginForm.elements.password.value;
    const btn = document.getElementById('loginSubmit');
    if (!email || !password) return toast('Enter your email and password.', 'error');
    btn.disabled = true;
    btn.textContent = 'Logging in...';
    try {
      const data = await api.post('/auth/login', { email, password });
      localStorage.setItem(api.tokenKey, data.token);
      loginForm.reset();
      showDashboard(data.user);
      toast('Welcome back!', 'success');
    } catch (err) {
      toast(err.message || 'Login failed.', 'error');
    } finally {
      btn.disabled = false;
      btn.textContent = 'Login';
    }
  });

  logoutBtn.addEventListener('click', () => {
    localStorage.removeItem(api.tokenKey);
    showLogin();
    toast('Signed out.', 'success');
  });

  /* --------------------------------------------------------------- loading */
  async function loadAll() {
    await Promise.all([loadStats(), loadChannels(), loadMessages(), loadSettings()]);
  }

  /* ------------------------------------------------------------ site settings */
  const settingsForm = document.getElementById('settingsForm');

  const SETTINGS_FIELDS = [
    'siteName', 'founder', 'tagline', 'heroTitle', 'heroSubtitle', 'aboutTitle', 'aboutText',
    'email', 'phone', 'address', 'facebook', 'instagram', 'twitter', 'youtube',
    'youtubeHandle', 'youtubeChannelId',
  ];

  async function loadSettings() {
    if (!settingsForm) return;
    try {
      const site = await api.get('/site');
      SETTINGS_FIELDS.forEach((name) => {
        const input = settingsForm.elements[name];
        if (input && typeof site[name] === 'string') input.value = site[name];
      });
      (site.stats || []).slice(0, 4).forEach((stat, i) => {
        const v = settingsForm.elements[`stat${i}value`];
        const l = settingsForm.elements[`stat${i}label`];
        if (v) v.value = stat.value || '';
        if (l) l.value = stat.label || '';
      });
    } catch (err) {
      if (err.status === 401) showLogin();
    }
  }

  settingsForm?.addEventListener('submit', async (event) => {
    event.preventDefault();
    const button = document.getElementById('settingsSubmit');
    const data = {};
    SETTINGS_FIELDS.forEach((name) => {
      const input = settingsForm.elements[name];
      if (input) data[name] = input.value.trim();
    });
    data.stats = [0, 1, 2, 3]
      .map((i) => ({
        value: (settingsForm.elements[`stat${i}value`]?.value || '').trim(),
        label: (settingsForm.elements[`stat${i}label`]?.value || '').trim(),
      }))
      .filter((stat) => stat.value || stat.label);

    button.disabled = true;
    button.textContent = 'Saving...';
    try {
      await api.put('/admin/settings', data, true);
      toast('Settings saved - the website and the app will use them', 'success');
    } catch (err) {
      const first = err.errors ? Object.values(err.errors)[0] : null;
      toast(first || err.message || 'Could not save settings', 'error');
    } finally {
      button.disabled = false;
      button.textContent = 'Save settings';
    }
  });

  async function loadStats() {
    try {
      const s = await api.get('/admin/stats', true);
      document.getElementById('statChannels').textContent = s.channels;
      document.getElementById('statActive').textContent = s.activeChannels;
      document.getElementById('statFeatured').textContent = s.featuredChannels;
      document.getElementById('statUnread').textContent = s.unreadMessages;
    } catch (err) {
      if (err.status === 401) return showLogin();
    }
  }

  async function loadChannels() {
    try {
      channels = await api.get('/admin/channels', true);
    } catch (err) {
      if (err.status === 401) return showLogin();
      channelRows.innerHTML = `<tr><td colspan="5" class="muted" style="padding:24px">${escapeHtml(err.message)}</td></tr>`;
      return;
    }
    document.getElementById('channelCount').textContent = `${channels.length} total`;
    if (!channels.length) {
      channelRows.innerHTML = '<tr><td colspan="5" class="muted" style="padding:28px 24px">No channels yet. Use “Add New Channel” to create the first one.</td></tr>';
      return;
    }
    channelRows.innerHTML = channels
      .map((c) => {
        const logo = c.logo_url
          ? `<img src="${escapeHtml(c.logo_url)}" alt="" onerror="this.remove()">`
          : escapeHtml(initials(c.name));
        return `
          <tr data-id="${escapeHtml(c.id)}">
            <td>
              <div class="cell-name">
                <span class="cell-logo">${logo}</span>
                <span>
                  ${escapeHtml(c.name)}
                  <div class="muted" style="font-size:.78rem;font-weight:500">${escapeHtml((c.stream_url || '').slice(0, 46))}${(c.stream_url || '').length > 46 ? '…' : ''}</div>
                </span>
              </div>
            </td>
            <td><span class="tag">${escapeHtml(genreLabel(c.genre))}</span></td>
            <td>
              <span class="badge ${c.is_active ? 'on' : 'off'}">${c.is_active ? 'Active' : 'Hidden'}</span>
              ${c.is_featured ? '<span class="badge star">Featured</span>' : ''}
              ${c.video_url ? '<span class="badge" style="background:#ede9fe;color:#6d28d9">Video</span>' : ''}
            </td>
            <td class="muted" style="font-size:.82rem">${escapeHtml(formatDate(c.createdAt))}</td>
            <td>
              <div class="row-actions">
                <button class="icon-btn" data-action="edit" data-id="${escapeHtml(c.id)}" title="Edit">
                  <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round"><path d="M4 20h4l10-10-4-4L4 16v4Z"/><path d="m13 6 4 4"/></svg>
                </button>
                <button class="icon-btn danger" data-action="delete" data-id="${escapeHtml(c.id)}" title="Delete">
                  <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round"><path d="M4 7h16M9 7V4h6v3M6 7l1 13h10l1-13"/></svg>
                </button>
              </div>
            </td>
          </tr>`;
      })
      .join('');
  }

  async function loadMessages() {
    let messages = [];
    try {
      messages = await api.get('/admin/messages', true);
    } catch (err) {
      if (err.status === 401) return showLogin();
      messageList.innerHTML = `<p class="muted" style="padding:24px">${escapeHtml(err.message)}</p>`;
      return;
    }
    document.getElementById('messageCount').textContent = `${messages.length} total · ${messages.filter((m) => !m.read).length} unread`;
    if (!messages.length) {
      messageList.innerHTML = '<p class="muted" style="padding:28px 24px">No messages yet. Submissions from the contact page appear here.</p>';
      return;
    }
    messageList.innerHTML = messages
      .map((m) => `
        <div class="message-item ${m.read ? '' : 'unread'}" data-id="${escapeHtml(m.id)}">
          <div class="message-body">
            <div class="message-meta">
              <strong>${escapeHtml(m.name)}</strong>
              <a href="mailto:${escapeHtml(m.email)}">${escapeHtml(m.email)}</a>
              <time>${escapeHtml(formatDate(m.createdAt))}</time>
            </div>
            <p class="message-text">${escapeHtml(m.message)}</p>
          </div>
          <div class="row-actions">
            <button class="icon-btn" data-msg="toggle" data-id="${escapeHtml(m.id)}" title="${m.read ? 'Mark unread' : 'Mark read'}">
              <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round"><path d="m4 13 5 5L20 7"/></svg>
            </button>
            <button class="icon-btn danger" data-msg="delete" data-id="${escapeHtml(m.id)}" title="Delete">
              <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round"><path d="M4 7h16M9 7V4h6v3M6 7l1 13h10l1-13"/></svg>
            </button>
          </div>
        </div>`)
      .join('');
  }

  /* ------------------------------------------------------------ channel UI */
  function setFieldError(name, message) {
    const field = channelForm.querySelector(`[data-field="${name}"]`);
    if (!field) return;
    field.classList.toggle('invalid', !!message);
    const box = field.querySelector('.error');
    if (box) box.textContent = message || '';
  }

  function clearErrors() {
    ['name', 'stream_url', 'genre'].forEach((n) => setFieldError(n, ''));
  }

  function openChannelModal(channel) {
    clearErrors();
    channelForm.reset();
    const editing = !!channel;
    document.getElementById('modalTitle').textContent = editing ? 'Edit Radio Channel' : 'Add New Radio Channel';
    document.getElementById('modalSub').textContent = editing
      ? 'Update the stream details for this station.'
      : 'Fill in the details below to add a new radio station to iRadio.';
    document.getElementById('channelSubmit').textContent = editing ? 'Update Channel' : 'Save Channel';
    channelForm.elements.id.value = editing ? channel.id : '';
    if (editing) {
      channelForm.elements.name.value = channel.name || '';
      channelForm.elements.stream_url.value = channel.stream_url || '';
      channelForm.elements.video_url.value = channel.video_url || '';
      channelForm.elements.genre.value = channel.genre || '';
      channelForm.elements.logo_url.value = channel.logo_url || '';
      channelForm.elements.description.value = channel.description || '';
      channelForm.elements.is_active.checked = channel.is_active !== false;
      channelForm.elements.is_featured.checked = !!channel.is_featured;
    }
    channelModal.classList.add('open');
    setTimeout(() => channelForm.elements.name.focus(), 60);
  }

  function closeChannelModal() {
    channelModal.classList.remove('open');
  }

  document.getElementById('addChannelBtn').addEventListener('click', () => openChannelModal(null));
  document.getElementById('modalClose').addEventListener('click', closeChannelModal);
  document.getElementById('modalCancel').addEventListener('click', closeChannelModal);
  channelModal.addEventListener('click', (e) => {
    if (e.target === channelModal) closeChannelModal();
  });

  channelForm.addEventListener('submit', async (event) => {
    event.preventDefault();
    const f = channelForm.elements;
    const payload = {
      name: f.name.value.trim(),
      stream_url: f.stream_url.value.trim(),
      video_url: f.video_url.value.trim(),
      genre: f.genre.value,
      logo_url: f.logo_url.value.trim(),
      description: f.description.value.trim(),
      is_active: f.is_active.checked,
      is_featured: f.is_featured.checked,
    };
    const errors = {};
    if (!payload.name) errors.name = 'Radio name is required';
    if (!payload.stream_url) errors.stream_url = 'Audio stream URL is required';
    if (!payload.genre) errors.genre = 'Genre is required';
    clearErrors();
    Object.entries(errors).forEach(([k, v]) => setFieldError(k, v));
    if (Object.keys(errors).length) return;

    const id = f.id.value;
    const btn = document.getElementById('channelSubmit');
    btn.disabled = true;
    try {
      if (id) {
        await api.put(`/admin/channels/${id}`, payload, true);
        toast('Channel updated', 'success');
      } else {
        await api.post('/admin/channels', payload, true);
        toast('Channel added successfully', 'success');
      }
      closeChannelModal();
      await Promise.all([loadChannels(), loadStats()]);
    } catch (err) {
      if (err.errors) Object.entries(err.errors).forEach(([k, v]) => setFieldError(k, v));
      toast(err.message || 'Could not save the channel.', 'error');
    } finally {
      btn.disabled = false;
    }
  });

  channelRows.addEventListener('click', (event) => {
    const btn = event.target.closest('[data-action]');
    if (!btn) return;
    const channel = channels.find((c) => c.id === btn.dataset.id);
    if (!channel) return;
    if (btn.dataset.action === 'edit') return openChannelModal(channel);
    if (btn.dataset.action === 'delete') {
      askConfirm({
        title: 'Delete channel?',
        text: `“${channel.name}” will be removed from the catalog. This action cannot be undone.`,
        confirmLabel: 'Delete',
        onConfirm: async () => {
          try {
            await api.del(`/admin/channels/${channel.id}`, true);
            toast('Channel deleted', 'success');
            await Promise.all([loadChannels(), loadStats()]);
          } catch (err) {
            toast(err.message || 'Could not delete the channel.', 'error');
          }
        },
      });
    }
  });

  /* ------------------------------------------------------------ messages UI */
  messageList.addEventListener('click', (event) => {
    const btn = event.target.closest('[data-msg]');
    if (!btn) return;
    const id = btn.dataset.id;
    if (btn.dataset.msg === 'toggle') {
      const item = messageList.querySelector(`[data-id="${id}"]`);
      const nextRead = item ? item.classList.contains('unread') : true;
      api.patch(`/admin/messages/${id}`, { read: nextRead }, true)
        .then(() => Promise.all([loadMessages(), loadStats()]))
        .catch((err) => toast(err.message || 'Could not update the message.', 'error'));
    }
    if (btn.dataset.msg === 'delete') {
      askConfirm({
        title: 'Delete message?',
        text: 'This message will be removed from the inbox.',
        confirmLabel: 'Delete',
        onConfirm: async () => {
          try {
            await api.del(`/admin/messages/${id}`, true);
            toast('Message deleted', 'success');
            await Promise.all([loadMessages(), loadStats()]);
          } catch (err) {
            toast(err.message || 'Could not delete the message.', 'error');
          }
        },
      });
    }
  });

  /* ------------------------------------------------------------- confirm UI */
  function askConfirm({ title, text, confirmLabel, onConfirm }) {
    document.getElementById('confirmTitle').textContent = title;
    document.getElementById('confirmText').textContent = text;
    document.getElementById('confirmOk').textContent = confirmLabel || 'Delete';
    pendingConfirm = onConfirm;
    confirmModal.classList.add('open');
  }

  document.getElementById('confirmCancel').addEventListener('click', () => {
    confirmModal.classList.remove('open');
    pendingConfirm = null;
  });
  confirmModal.addEventListener('click', (e) => {
    if (e.target === confirmModal) {
      confirmModal.classList.remove('open');
      pendingConfirm = null;
    }
  });
  document.getElementById('confirmOk').addEventListener('click', async () => {
    const fn = pendingConfirm;
    pendingConfirm = null;
    confirmModal.classList.remove('open');
    if (fn) await fn();
  });

  document.addEventListener('keydown', (event) => {
    if (event.key !== 'Escape') return;
    channelModal.classList.remove('open');
    confirmModal.classList.remove('open');
  });

  document.getElementById('refreshBtn').addEventListener('click', async () => {
    await loadAll();
    toast('Dashboard refreshed', 'success');
  });

  restore();
})();
