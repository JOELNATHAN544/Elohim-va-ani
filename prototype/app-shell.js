/* Elohim va'ani - HTML prototype: theme, snackbar, overlays, router, shared chrome, splash, not found, clipboard and share.
   Part of the prototype script. The app-*.js files load in order in index.html.
   Screens and flows follow docs/SCREENS.md. All data is sample data. */
'use strict';

  // ---------------------------------------------------------------- theme
  function resolvedTheme() {
    if (prefs.theme === 'dark') return 'dark';
    if (prefs.theme === 'light') return 'light';
    return window.matchMedia && window.matchMedia('(prefers-color-scheme: dark)').matches ? 'dark' : 'light';
  }
  function applyTheme() {
    const theme = resolvedTheme();
    root.dataset.theme = theme;
    root.style.setProperty('--scale', (prefs.textScale / 100).toFixed(2));
    document.documentElement.style.colorScheme = theme;
  }
  if (window.matchMedia) {
    const mq = window.matchMedia('(prefers-color-scheme: dark)');
    if (mq.addEventListener) mq.addEventListener('change', () => { if (prefs.theme === 'system') applyTheme(); });
  }

  // ---------------------------------------------------------------- snackbar, overlays
  function showSnackbar(message, opts) {
    const o = opts || {};
    const host = document.getElementById('snackroot');
    if (!host) return;
    host.innerHTML = '';
    const dock = root.querySelector('.docked-bottom');
    const bottom = dock ? dock.offsetHeight + 12 : 20;
    const bar = document.createElement('div');
    bar.className = 'snackbar';
    bar.setAttribute('role', 'status');
    bar.style.bottom = bottom + 'px';
    const span = document.createElement('span');
    span.textContent = message;
    bar.appendChild(span);
    let timer = null;
    const remove = () => { if (timer) clearTimeout(timer); if (bar.parentNode) bar.remove(); };
    if (o.action) {
      const btn = document.createElement('button');
      btn.type = 'button';
      btn.textContent = o.action;
      btn.addEventListener('click', () => { remove(); if (o.onAction) o.onAction(); });
      bar.appendChild(btn);
    }
    host.appendChild(bar);
    timer = setTimeout(remove, o.duration || 2000);
  }

  function overlayRoot() { return document.getElementById('overlay'); }

  function openSheet(html, opts) {
    const o = opts || {};
    const host = overlayRoot();
    if (!host) return { close: function () {}, sheet: null };
    const scrim = document.createElement('div');
    scrim.className = 'scrim';
    scrim.innerHTML = '<div class="sheet ' + (o.className || '') + '" role="dialog" aria-modal="true"' + (o.label ? ' aria-label="' + esc(o.label) + '"' : '') + '>' + html + '</div>';
    host.appendChild(scrim);
    const sheet = scrim.querySelector('.sheet');
    let closed = false;
    const record = { el: scrim, close: close };
    function close(silent) {
      if (closed) return;
      closed = true;
      if (scrim.parentNode) scrim.remove();
      const i = ui.overlays.indexOf(record);
      if (i >= 0) ui.overlays.splice(i, 1);
      if (!silent && o.onClose) o.onClose();
    }
    ui.overlays.push(record);
    scrim.addEventListener('pointerdown', e => { if (e.target === scrim) close(); });
    // drag down on a handle or header to close
    sheet.addEventListener('pointerdown', e => {
      const handle = e.target.closest('.sheet-grab, .sheet-head, .sheet-drag, .picker-head, .picker-head2');
      if (!handle || e.target.closest('button')) return;
      const startY = e.clientY;
      let dy = 0;
      const move = ev => {
        dy = Math.max(0, ev.clientY - startY);
        sheet.style.transform = 'translateY(' + dy + 'px)';
        sheet.style.animation = 'none';
      };
      const up = () => {
        window.removeEventListener('pointermove', move);
        window.removeEventListener('pointerup', up);
        window.removeEventListener('pointercancel', up);
        if (dy > 90) close();
        else { sheet.style.transform = ''; sheet.style.animation = ''; }
      };
      window.addEventListener('pointermove', move);
      window.addEventListener('pointerup', up);
      window.addEventListener('pointercancel', up);
    });
    return { scrim: scrim, sheet: sheet, close: close };
  }

  function openDialog(opts) {
    const host = overlayRoot();
    if (!host) return;
    const scrim = document.createElement('div');
    scrim.className = 'scrim center';
    scrim.innerHTML = '<div class="dialog" role="alertdialog" aria-modal="true" aria-label="' + esc(opts.title) + '">' +
      '<h2>' + esc(opts.title) + '</h2>' + (opts.text ? '<p>' + esc(opts.text) + '</p>' : '') + '<div class="dialog-actions"></div></div>';
    host.appendChild(scrim);
    const wrap = scrim.querySelector('.dialog-actions');
    let closed = false;
    const record = { el: scrim, close: close };
    function close() {
      if (closed) return;
      closed = true;
      if (scrim.parentNode) scrim.remove();
      const i = ui.overlays.indexOf(record);
      if (i >= 0) ui.overlays.splice(i, 1);
    }
    (opts.actions || []).forEach(a => {
      const b = document.createElement('button');
      b.type = 'button';
      b.className = 'btn ' + (a.primary ? 'btn-filled' : a.danger ? 'btn-text btn-danger' : 'btn-text');
      b.textContent = a.label;
      b.addEventListener('click', () => { close(); if (a.onClick) a.onClick(); });
      wrap.appendChild(b);
    });
    ui.overlays.push(record);
    scrim.addEventListener('pointerdown', e => { if (e.target === scrim) close(); });
    const first = wrap.querySelector('.btn-filled') || wrap.querySelector('button');
    if (first) first.focus();
  }

  document.addEventListener('keydown', e => {
    if (e.key === 'Escape' && ui.overlays.length) {
      ui.overlays[ui.overlays.length - 1].close();
    }
  });

  // ---------------------------------------------------------------- router
  function parseHash() {
    let raw = location.hash || '';
    if (raw.charAt(0) === '#') raw = raw.slice(1);
    if (!raw) return { seg: [], params: new URLSearchParams(), raw: '' };
    const qi = raw.indexOf('?');
    const pathPart = qi >= 0 ? raw.slice(0, qi) : raw;
    const query = qi >= 0 ? raw.slice(qi + 1) : '';
    let params;
    try { params = new URLSearchParams(query); } catch (e) { params = new URLSearchParams(); }
    const seg = pathPart.split('/').filter(Boolean).map(s => { try { return decodeURIComponent(s); } catch (e) { return s; } });
    return { seg: seg, params: params, raw: raw };
  }
  function navigate(path, opts) {
    const o = opts || {};
    const target = '#' + path;
    if (o.replace) {
      try { history.replaceState(null, '', target); } catch (e) { location.hash = target; return; }
      renderRoute();
    } else if (location.hash === target) {
      renderRoute();
    } else {
      location.hash = target;
    }
  }
  function lastReadPath() {
    const last = prefs.lastRead;
    const bk = last && BOOK_BY_ID.get(last.book);
    if (bk && last.chapter >= 1 && last.chapter <= bk.chapters) return '/read/' + last.book + '/' + last.chapter + '?resume=1';
    return '/read/1/1';
  }
  function readerTarget() {
    const last = prefs.lastRead;
    const bk = last && BOOK_BY_ID.get(last.book);
    if (bk && last.chapter >= 1 && last.chapter <= bk.chapters) return '/read/' + last.book + '/' + last.chapter + '?resume=1';
    return '/read/1/1';
  }

  function renderRoute() {
    clearScreenTimers();
    ui.overlays = [];
    const r = parseHash();
    const first = r.seg[0] || '';
    const isReader = first === 'read' && r.seg.length === 3;
    if (!isReader) { ui.selected = null; ui.highlightPicker = false; ui.parallel = null; }
    if (first !== 'settings') ui.settingsScroll = 0;
    if (first !== 'read' && first !== 'lexicon') ui.lexReturn = null;
    switch (first) {
      case '':
      case 'splash':
        renderSplash(); return;
      case 'read': {
        if (r.seg.length === 1) { navigate(lastReadPath(), { replace: true }); return; }
        if (r.seg.length === 3) {
          const book = BOOK_BY_ID.get(parseInt(r.seg[1], 10));
          const chapter = parseInt(r.seg[2], 10);
          if (book && Number.isInteger(chapter) && chapter >= 1 && chapter <= book.chapters) {
            readerScreen(book, chapter, r.params); return;
          }
        }
        notFoundScreen(); return;
      }
      case 'verse': {
        const b = parseInt(r.seg[1], 10), c = parseInt(r.seg[2], 10), v = parseInt(r.seg[3], 10);
        const bk = BOOK_BY_ID.get(b);
        if (r.seg.length === 4 && bk && Number.isInteger(c) && c >= 1 && c <= bk.chapters && Number.isInteger(v) && v >= 1) {
          navigate('/read/' + b + '/' + c + '?verse=' + v, { replace: true }); return;
        }
        navigate('/read/1/1', { replace: true }); return;
      }
      case 'daily': dailyScreen(); return;
      case 'saved': savedScreen(r.params); return;
      case 'settings': settingsScreen(); return;
      case 'search': searchScreen(r.params); return;
      case 'account': accountScreen(); return;
      case 'plans':
        if (r.seg.length === 1) plansScreen();
        else if (r.seg.length === 2) planDetailScreen(r.seg[1]);
        else notFoundScreen();
        return;
      case 'lexicon':
        if (r.seg.length === 2) lexiconScreen(r.seg[1]); else notFoundScreen();
        return;
      default: notFoundScreen();
    }
  }

  // ---------------------------------------------------------------- shared chrome
  function mount(html, opts) {
    const o = opts || {};
    clearScreenTimers();
    ui.overlays = [];
    root.innerHTML = '<div class="screen">' + html + (o.nav ? bottomNav(o.nav) : '') + '</div><div id="overlay"></div><div id="snackroot"></div>';
  }
  function appbarHtml(opts) {
    const o = opts || {};
    return '<header class="appbar ' + (o.className || '') + '">' +
      '<div class="appbar-lead">' + (o.leading || '<h1 class="appbar-title">' + esc(o.title || '') + '</h1>') + '</div>' +
      (o.chip ? '<span class="chip appbar-chip">' + esc(o.chip) + '</span>' : '') +
      '<div class="appbar-actions">' + (o.actions || '') + '</div></header>';
  }
  function backAppbar(backPath, title, chip) {
    const back = '<button class="iconbtn" type="button" data-go="' + esc(backPath) + '" aria-label="Back">' + ic('arrowLeft') + '</button><h1 class="appbar-title">' + esc(title) + '</h1>';
    return appbarHtml({ leading: back, chip: chip || '' });
  }
  function bottomNav(active) {
    const items = [
      ['read', 'Read', 'book', readerTarget()],
      ['daily', 'Daily', 'daily', '/daily'],
      ['saved', 'Saved', 'bookmark', '/saved'],
      ['settings', 'Settings', 'settings', '/settings'],
    ];
    return '<nav class="bottomnav" aria-label="Main">' + items.map(it =>
      '<button class="navitem" type="button" data-go="' + it[3] + '"' + (it[0] === active ? ' aria-current="page"' : '') + ' aria-label="' + it[1] + '">' +
      '<span class="navicon">' + ic(it[2], 24) + '</span><span>' + it[1] + '</span></button>'
    ).join('') + '</nav>';
  }
  function chapterStep(book, chapter, dir) {
    if (dir > 0) {
      if (chapter < book.chapters) return { book: book, chapter: chapter + 1 };
      if (book.id < 66) return { book: BOOK_BY_ID.get(book.id + 1), chapter: 1 };
      return null;
    }
    if (chapter > 1) return { book: book, chapter: chapter - 1 };
    if (book.id > 1) { const pb = BOOK_BY_ID.get(book.id - 1); return { book: pb, chapter: pb.chapters }; }
    return null;
  }
  function hasText(arr) {
    return Array.isArray(arr) && arr.some((t, i) => i > 0 && typeof t === 'string' && t.trim());
  }

  root.addEventListener('click', e => {
    const go = e.target.closest('[data-go]');
    if (go && root.contains(go)) {
      e.preventDefault();
      navigate(go.getAttribute('data-go'));
    }
  });

  // ---------------------------------------------------------------- splash, not found
  function renderSplash() {
    root.innerHTML = '<div class="splash" role="img" aria-label="Elohim va\'ani"></div>';
    later(() => { navigate(lastReadPath(), { replace: true }); }, 1500);
  }
  function notFoundScreen() {
    mount(appbarHtml({ title: 'Not found' }) +
      '<div class="content"><div class="state fill"><p>This page does not exist.</p>' +
      '<button class="btn btn-tonal" type="button" data-go="/read">Back to reading</button></div></div>');
  }

  // ---------------------------------------------------------------- clipboard, share
  function fallbackCopy(text) {
    try {
      const ta = document.createElement('textarea');
      ta.value = text;
      ta.style.position = 'fixed';
      ta.style.opacity = '0';
      document.body.appendChild(ta);
      ta.select();
      document.execCommand('copy');
      ta.remove();
    } catch (e) { /* ignore */ }
  }
  function copyPlain(text) {
    if (navigator.clipboard && navigator.clipboard.writeText) {
      return navigator.clipboard.writeText(text).catch(() => { fallbackCopy(text); });
    }
    fallbackCopy(text);
    return Promise.resolve();
  }
  function copyText(text, okMsg) {
    copyPlain(text).then(() => showSnackbar(okMsg || 'Copied'));
  }
  async function sharePlain(text) {
    if (navigator.share) {
      try { await navigator.share({ text: text }); return true; } catch (err) {
        if (err && err.name === 'AbortError') return true;
        return false;
      }
    }
    return false;
  }
