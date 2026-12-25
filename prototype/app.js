/* Elohim va'ani prototype.
 * Plain JavaScript, no libraries. Screens follow docs/SCREENS.md.
 * State that should survive a reload (settings, saved items) lives in localStorage. */
(() => {
  'use strict';

  const BOOKS = window.BOOKS, SAMPLE = window.SAMPLE, DAILY = window.DAILY;
  const $ = (sel, root = document) => root.querySelector(sel);
  const $$ = (sel, root = document) => Array.from(root.querySelectorAll(sel));
  const esc = (s) => String(s).replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
  const icon = (name, cls = '') => `<svg class="ic ${cls}" aria-hidden="true"><use href="#i-${name}"/></svg>`;

  /* ---------- Saved state ---------- */

  const KEY = 'elohim-vaani-prototype-v1';
  const DAY = 24 * 3600 * 1000;
  const defaults = () => ({
    phase: 2, theme: 'system', fontScale: 1, translation: 'OEB',
    reminderOn: false, bg: true, hour: 8, minute: 0, crash: false,
    lastPos: null, savedSub: 'bookmarks', bookmarkSort: 'canon',
    bookmarks: [{ b: 43, c: 3, v: 16, at: Date.now() - 3 * DAY }],
    highlights: [{ b: 19, c: 23, v: 1, color: 'yellow', at: Date.now() - 2 * DAY }],
    notes: [{ b: 50, c: 4, v: 6, text: 'Pray about everything. Worry about nothing.', at: Date.now() - DAY }],
  });
  let S = defaults();
  try { Object.assign(S, JSON.parse(localStorage.getItem(KEY) || '{}')); } catch (e) { /* private mode: keep defaults */ }
  const save = () => { try { localStorage.setItem(KEY, JSON.stringify(S)); } catch (e) { /* ignore */ } };

  /* Things that are not saved */
  const V = { screen: 'read', tab: 'read', book: 1, chapter: 1, target: null, selected: null, colorsOpen: false, dayOffset: 0, back: 'settings', noteFor: null, noteTimer: null, query: '', scope: 'all' };

  /* ---------- Bible helpers ---------- */

  const bookName = (b) => BOOKS[b - 1][0];
  const chapterText = (tr, b, c) => (SAMPLE[tr] && SAMPLE[tr][`${b}:${c}`]) || null;
  const verseText = (tr, b, c, v) => { const ch = chapterText(tr, b, c); return ch ? ch[v - 1] : null; };
  const refLabel = (b, c, v1, v2) => `${bookName(b)} ${c}:${v1}${v2 && v2 !== v1 ? '-' + v2 : ''}`;
  const trName = (code) => window.TRANSLATIONS.find((t) => t.code === code).name;
  function nextChapter(b, c) { if (c < BOOKS[b - 1][1]) return [b, c + 1]; return b < 66 ? [b + 1, 1] : null; }
  function prevChapter(b, c) { if (c > 1) return [b, c - 1]; return b > 1 ? [b - 1, BOOKS[b - 2][1]] : null; }
  const keyOf = (x) => `${x.b}:${x.c}:${x.v}`;
  const sameVerse = (x, y) => keyOf(x) === keyOf(y);

  /* ---------- Small UI helpers ---------- */

  let snackTimer = null;
  function snack(text, opts = {}) {
    const bar = $('#snackbar'), act = $('#snackAction');
    $('#snackText').textContent = text;
    act.hidden = !opts.action;
    act.textContent = opts.action || '';
    act.onclick = () => { hideSnack(); if (opts.onAction) opts.onAction(); };
    bar.hidden = false;
    clearTimeout(snackTimer);
    snackTimer = setTimeout(hideSnack, opts.ms || 2000);
  }
  function hideSnack() { $('#snackbar').hidden = true; }

  async function copyText(text) {
    try { await navigator.clipboard.writeText(text); } catch (e) { /* clipboard may be blocked here; still show the message */ }
    snack('Copied');
  }

  /* ---------- Theme, phase, size ---------- */

  const dark = window.matchMedia('(prefers-color-scheme: dark)');
  function applyTheme() {
    const t = S.theme === 'system' ? (dark.matches ? 'dark' : 'light') : S.theme;
    document.documentElement.dataset.t = t;
    $$('[data-theme-set]').forEach((b) => b.setAttribute('aria-pressed', String(b.dataset.themeSet === S.theme)));
  }
  dark.addEventListener('change', applyTheme);

  function applyPhase() {
    $('#device').dataset.phase = String(S.phase);
    document.body.dataset.phase = String(S.phase);
    $$('[data-phase]').forEach((b) => { if (b.tagName === 'BUTTON') b.setAttribute('aria-pressed', String(Number(b.dataset.phase) === S.phase)); });
    if (S.phase === 1 && (V.tab === 'saved' || V.screen === 'search')) go('read');
    renderBottom();
  }

  function applySize() {
    $('#device').style.setProperty('--fs', S.fontScale);
    $('#fontRange').value = S.fontScale;
    $('#fontOut').textContent = `${Math.round(S.fontScale * 100)}%`;
  }

  /* ---------- Navigation between screens ---------- */

  function go(screen) {
    closeSheets();
    V.screen = screen;
    if (['read', 'daily', 'saved', 'settings'].includes(screen)) V.tab = screen;
    $$('.screen').forEach((s) => { s.hidden = s.id !== `screen-${screen}`; });
    const pushed = screen === 'search' || screen === 'planned';
    $('#tabbar').hidden = pushed;
    $$('#tabbar button').forEach((b) => { if (b.dataset.tab === V.tab) b.setAttribute('aria-current', 'page'); else b.removeAttribute('aria-current'); });
    $('#trMenu').hidden = true;
    if (screen === 'daily') renderDaily();
    if (screen === 'saved') renderSaved();
    if (screen === 'settings') renderSettings();
  }
  $$('#tabbar button').forEach((b) => b.addEventListener('click', () => go(b.dataset.tab)));

  /* ---------- Reader ---------- */

  function openChapter(b, c, opts = {}) {
    V.book = b; V.chapter = c; V.target = opts.verse || null; V.selected = opts.select || null; V.colorsOpen = false;
    S.lastPos = { b, c }; save();
    go('read');
    renderReader();
    const box = $('#verses');
    if (V.target) {
      const el = $(`[data-v="${V.target}"]`, box);
      if (el) box.scrollTop = Math.max(0, el.offsetTop - box.clientHeight * 0.2);
    } else box.scrollTop = 0;
  }

  function renderReader() {
    const { book, chapter } = V;
    $('#titleText').textContent = `${bookName(book)} ${chapter}`;
    $('#trBtn').textContent = S.translation;
    $('#trBtn').setAttribute('aria-label', `Translation: ${trName(S.translation)}`);
    const box = $('#verses');
    box.innerHTML = '';
    const ch = chapterText(S.translation, book, chapter);
    if (!ch) {
      const other = chapterText(S.translation, 43, 3) ? 'John 3' : '';
      box.innerHTML = `<div class="empty-card">
        <p><strong>No sample text for ${esc(bookName(book))} ${chapter}.</strong></p>
        <p>In the real app every chapter of all 66 books is installed on the phone. This prototype includes only 12 chapters (marked with a dot in the picker).</p>
        <p class="proto-note">The real empty message is "No text found for this chapter in the selected translation."</p>
        <button type="button" class="tonal" id="goSample">Open ${other}</button></div>`;
      $('#goSample').addEventListener('click', () => openChapter(43, 3));
    } else {
      ch.forEach((text, i) => box.appendChild(verseEl(book, chapter, i + 1, text)));
    }
    refreshVerseStates();
    renderBottom();
  }

  function verseEl(b, c, v, text) {
    const el = document.createElement('button');
    el.type = 'button';
    el.className = 'verse';
    el.dataset.v = v;
    el.innerHTML = `<span class="vn">${v}</span><span class="vt">${esc(text)}</span><span class="marks"></span>`;
    el.addEventListener('click', () => {
      V.selected = V.selected === v ? null : v;
      V.colorsOpen = false;
      refreshVerseStates();
      renderBottom();
    });
    return el;
  }

  function refreshVerseStates() {
    $$('#verses .verse').forEach((el) => {
      const v = Number(el.dataset.v), id = { b: V.book, c: V.chapter, v };
      el.classList.toggle('selected', V.selected === v);
      el.classList.toggle('target', V.target === v && V.selected !== v);
      el.setAttribute('aria-pressed', String(V.selected === v));
      const hl = S.highlights.find((h) => sameVerse(h, id));
      ['yellow', 'green', 'blue', 'pink'].forEach((col) => el.classList.toggle(`hl-${col}`, !!hl && hl.color === col && V.selected !== v));
      const marks = $('.marks', el);
      marks.innerHTML = (S.bookmarks.some((x) => sameVerse(x, id)) ? icon('bookmark') : '') + (S.notes.some((x) => sameVerse(x, id)) ? icon('note') : '');
      if (S.bookmarks.some((x) => sameVerse(x, id))) marks.title = 'Bookmarked';
    });
  }

  function renderBottom() {
    const box = $('#readBottom');
    const hasText = !!chapterText(S.translation, V.book, V.chapter);
    if (V.selected == null || !hasText) {
      const prev = prevChapter(V.book, V.chapter), next = nextChapter(V.book, V.chapter);
      box.innerHTML = `<div class="navbar">
        <div><button type="button" class="text-btn" id="prevBtn" ${prev ? '' : 'disabled'}>${icon('left')}Previous</button></div>
        <div><button type="button" class="text-btn" id="nextBtn" ${next ? '' : 'disabled'}>Next${icon('right')}</button></div></div>`;
      $('#prevBtn').addEventListener('click', () => prev && openChapter(...prev));
      $('#nextBtn').addEventListener('click', () => next && openChapter(...next));
      return;
    }
    const id = { b: V.book, c: V.chapter, v: V.selected };
    const marked = S.bookmarks.some((x) => sameVerse(x, id));
    const hl = S.highlights.find((x) => sameVerse(x, id));
    const hasNote = S.notes.some((x) => sameVerse(x, id));
    const p2 = S.phase === 2;
    box.innerHTML = (p2 && V.colorsOpen ? `<div class="colors" role="group" aria-label="Highlight color">${['yellow', 'green', 'blue', 'pink'].map((c) => `<button type="button" class="c-${c}" data-color="${c}" aria-label="${c}" aria-pressed="${hl && hl.color === c}">${hl && hl.color === c ? icon('check') : ''}</button>`).join('')}</div>` : '') +
      `<div class="actionbar">` +
      (p2 ? `<button type="button" id="actBook" aria-pressed="${marked}">${icon('bookmark')}Bookmark</button>
             <button type="button" id="actHl" aria-pressed="${!!hl}">${icon('marker')}Highlight</button>
             <button type="button" id="actNote" aria-pressed="${hasNote}">${icon('note')}Note</button>` : '') +
      `<button type="button" id="actCopy">${icon('copy')}Copy</button>` +
      (p2 ? `<button type="button" id="actShare">${icon('share')}Share</button>` : '') +
      `<button type="button" class="close" id="actClose" aria-label="Clear selection">${icon('x')}</button></div>`;
    $('#actCopy').addEventListener('click', () => { copyText(shareTextFor(id)); V.selected = null; refreshVerseStates(); renderBottom(); });
    $('#actClose').addEventListener('click', () => { V.selected = null; V.colorsOpen = false; refreshVerseStates(); renderBottom(); });
    if (p2) {
      $('#actBook').addEventListener('click', () => toggleBookmark(id));
      $('#actHl').addEventListener('click', () => { V.colorsOpen = !V.colorsOpen; renderBottom(); });
      $('#actNote').addEventListener('click', () => openNote(id));
      $('#actShare').addEventListener('click', () => openShare(id, id));
      $$('[data-color]', box).forEach((b) => b.addEventListener('click', () => setHighlight(id, b.dataset.color)));
    }
  }

  function shareTextFor(first, last) {
    const l = last || first;
    const parts = [];
    for (let v = first.v; v <= l.v; v++) parts.push(verseText(S.translation, first.b, first.c, v) || '');
    return `${parts.join(' ')}\n— ${refLabel(first.b, first.c, first.v, l.v)} (${S.translation})`;
  }

  function toggleBookmark(id) {
    const i = S.bookmarks.findIndex((x) => sameVerse(x, id));
    if (i >= 0) { S.bookmarks.splice(i, 1); snack('Bookmark removed'); } else { S.bookmarks.push({ ...id, at: Date.now() }); snack('Bookmark added'); }
    save(); refreshVerseStates(); renderBottom();
  }
  function setHighlight(id, color) {
    const i = S.highlights.findIndex((x) => sameVerse(x, id));
    if (i >= 0 && S.highlights[i].color === color) S.highlights.splice(i, 1);
    else if (i >= 0) S.highlights[i].color = color;
    else S.highlights.push({ ...id, color, at: Date.now() });
    save(); refreshVerseStates(); renderBottom();
  }

  /* Swipe between chapters (about 300 px per second, as in the app) */
  (() => {
    const box = $('#verses');
    let start = null;
    box.addEventListener('pointerdown', (e) => { start = { x: e.clientX, y: e.clientY, t: performance.now() }; });
    box.addEventListener('pointerup', (e) => {
      if (!start) return;
      const dx = e.clientX - start.x, dy = e.clientY - start.y, dt = Math.max(1, performance.now() - start.t);
      start = null;
      if (Math.abs(dx) > 70 && Math.abs(dx) > 2 * Math.abs(dy) && Math.abs(dx) / dt > 0.3) {
        const t = dx < 0 ? nextChapter(V.book, V.chapter) : prevChapter(V.book, V.chapter);
        if (t) openChapter(...t);
      }
    });
    box.addEventListener('pointercancel', () => { start = null; });
  })();

  /* Translation menu */
  $('#trBtn').addEventListener('click', (e) => {
    e.stopPropagation();
    const menu = $('#trMenu');
    if (!menu.hidden) { menu.hidden = true; return; }
    menu.innerHTML = window.TRANSLATIONS.map((t) => `<button type="button" role="menuitemradio" aria-checked="${t.code === S.translation}" data-code="${t.code}">${icon('check')}${t.code} · ${esc(t.name)}</button>`).join('');
    menu.hidden = false;
    $$('button', menu).forEach((b) => b.addEventListener('click', () => { S.translation = b.dataset.code; save(); menu.hidden = true; renderReader(); }));
    $('button', menu).focus();
  });
  document.addEventListener('click', (e) => { if (!e.target.closest('#trMenu')) $('#trMenu').hidden = true; });

  /* ---------- Sheets ---------- */

  function openSheet(id) {
    closeSheets();
    $('#scrim').hidden = false;
    $(id).hidden = false;
  }
  function closeSheets() {
    ['#pickerSheet', '#noteSheet', '#shareSheet', '#wordSheet'].forEach((s) => { $(s).hidden = true; });
    $('#scrim').hidden = true;
    flushNote();
  }
  $('#scrim').addEventListener('click', closeSheets);
  document.addEventListener('keydown', (e) => {
    if (e.key !== 'Escape') return;
    if (!$('#permDialog').hidden) { $('#permDeny').click(); return; }
    if (!$('#trMenu').hidden) { $('#trMenu').hidden = true; return; }
    if (!$('#scrim').hidden) closeSheets();
  });

  /* Book and chapter picker */
  function openPicker() {
    openSheet('#pickerSheet');
    renderBooks();
  }
  function renderBooks() {
    const body = $('#pickerBody');
    let html = '<div class="book-list">';
    BOOKS.forEach(([name, n], i) => {
      if (i === 0) html += '<div class="group-head">Old Testament</div>';
      if (i === window.OT_COUNT) html += '<div class="group-head">New Testament</div>';
      html += `<button type="button" class="book-row" data-book="${i + 1}"><span>${esc(name)}</span><span>${n}</span></button>`;
    });
    body.innerHTML = html + '</div>';
    $$('.book-row', body).forEach((b) => b.addEventListener('click', () => renderChapters(Number(b.dataset.book))));
    const cur = $(`[data-book="${V.book}"]`, body);
    if (cur) $('.book-list', body).scrollTop = Math.max(0, cur.offsetTop - 120);
  }
  function renderChapters(b) {
    const [name, n] = BOOKS[b - 1];
    const body = $('#pickerBody');
    let grid = '';
    for (let c = 1; c <= n; c++) grid += `<button type="button" class="chap-btn ${chapterText(S.translation, b, c) ? 'has' : ''}" data-c="${c}">${c}</button>`;
    body.innerHTML = `<div class="chap-head"><button type="button" class="icon-btn" id="allBooks" aria-label="All books">${icon('left')}</button>
      <div><h2>${esc(name)}</h2><small>${n === 1 ? '1 chapter' : n + ' chapters'}</small></div></div>
      <div class="chap-grid">${grid}</div>
      <div class="chap-legend"><i></i>Has sample text in this prototype</div>`;
    $('#allBooks').addEventListener('click', renderBooks);
    $$('.chap-btn', body).forEach((btn) => btn.addEventListener('click', () => { closeSheets(); openChapter(b, Number(btn.dataset.c)); }));
  }
  $('#titleBtn').addEventListener('click', openPicker);

  /* Note sheet */
  function openNote(id) {
    V.noteFor = id;
    const existing = S.notes.find((n) => sameVerse(n, id));
    $('#noteRef').textContent = refLabel(id.b, id.c, id.v);
    $('#noteVerse').textContent = verseText(S.translation, id.b, id.c, id.v) || '';
    $('#noteText').value = existing ? existing.text : '';
    $('#noteDelete').hidden = !existing;
    $('#noteSaved').classList.remove('on');
    openSheet('#noteSheet');
    $('#noteText').focus();
  }
  function commitNote() {
    if (!V.noteFor) return;
    const text = $('#noteText').value.trim();
    const i = S.notes.findIndex((n) => sameVerse(n, V.noteFor));
    if (text) { if (i >= 0) S.notes[i].text = text; else S.notes.push({ ...V.noteFor, text, at: Date.now() }); }
    else if (i >= 0) S.notes.splice(i, 1);
    save();
    $('#noteDelete').hidden = !text;
  }
  function flushNote() {
    clearTimeout(V.noteTimer);
    if (V.noteFor && !$('#noteSheet').hidden) commitNote();
    if (!$('#noteSheet').hidden || V.noteFor) {
      V.noteFor = null;
      refreshVerseStates(); if (V.screen === 'read') renderBottom(); if (V.screen === 'saved') renderSaved();
    }
  }
  $('#noteText').addEventListener('input', () => {
    clearTimeout(V.noteTimer);
    V.noteTimer = setTimeout(() => { commitNote(); const f = $('#noteSaved'); f.classList.add('on'); setTimeout(() => f.classList.remove('on'), 1200); }, 350);
  });
  $('#noteDone').addEventListener('click', closeSheets);
  $('#noteDelete').addEventListener('click', () => { $('#noteText').value = ''; commitNote(); closeSheets(); snack('Note deleted'); });

  /* Share sheet: text, or a verse image card */
  const card = { style: 'photo', size: 'square' };
  function openShare(first, last) {
    const text = shareTextFor(first, last);
    const body = $('#shareBody');
    const showImage = S.phase === 2;
    body.innerHTML = `<p class="share-title">Share</p><p class="sheet-verse" style="-webkit-line-clamp:4">${esc(text).replace('\n', '<br>')}</p>
      <button type="button" class="share-opt" id="shText">${icon('share')}<span><strong>Share as text</strong><small>Opens the phone's share sheet (WhatsApp, Messages, Facebook and more)</small></span></button>
      ${showImage ? `<button type="button" class="share-opt" id="shImg">${icon('marker')}<span><strong>Share as image</strong><small>A verse card to post or send</small></span></button>` : ''}`;
    openSheet('#shareSheet');
    $('#shText').addEventListener('click', () => { closeSheets(); snack('Opens the phone\'s share sheet with the verse text'); });
    if (showImage) $('#shImg').addEventListener('click', () => renderCardEditor(first, last));
  }
  function renderCardEditor(first, last) {
    const l = last || first, body = $('#shareBody');
    const verses = []; for (let v = first.v; v <= l.v; v++) verses.push(verseText(S.translation, first.b, first.c, v) || '');
    body.innerHTML = `<p class="share-title">Share as image</p>
      <div class="card-stage"><div class="vcard ${card.style} ${card.size === 'story' ? 'story' : ''}" id="vcard"><p>${esc(verses.join(' '))}</p><span class="ref">${esc(refLabel(first.b, first.c, first.v, l.v))} · ${S.translation}</span></div></div>
      <div class="opt-row"><span class="lab">Style</span>${['photo', 's1', 's2', 's3'].map((s, i) => `<button type="button" class="pill" data-style="${s}" aria-pressed="${card.style === s}">${['Daily photo', 'Navy', 'Paper', 'Teal'][i]}</button>`).join('')}</div>
      <div class="opt-row"><span class="lab">Size</span>${[['square', 'Square'], ['story', 'Story']].map(([k, n]) => `<button type="button" class="pill" data-size="${k}" aria-pressed="${card.size === k}">${n}</button>`).join('')}</div>
      <button type="button" class="share-go" id="cardGo">Share image</button>`;
    if (card.style === 'photo') $('#vcard').style.backgroundImage = SCENES[sceneIndex()];
    $$('[data-style]', body).forEach((b) => b.addEventListener('click', () => { card.style = b.dataset.style; renderCardEditor(first, last); }));
    $$('[data-size]', body).forEach((b) => b.addEventListener('click', () => { card.size = b.dataset.size; renderCardEditor(first, last); }));
    $('#cardGo').addEventListener('click', () => { closeSheets(); snack('Opens the phone\'s share sheet with the image'); });
  }

  /* ---------- Daily verse ---------- */

  /* Stand-ins for the photos the real app would bundle: simple drawn scenes.
   * One scene per day, picked from the date like the verse, so the daily screen
   * and the shared image always match. */
  const SCENES = (() => {
    const mk = (top, bot, body) => 'url("data:image/svg+xml;utf8,' + encodeURIComponent(
      `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 400 600" preserveAspectRatio="xMidYMid slice"><defs><linearGradient id="g" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="${top}"/><stop offset="1" stop-color="${bot}"/></linearGradient></defs><rect width="400" height="600" fill="url(#g)"/>${body}</svg>`) + '")';
    const hills = (c1, c2, c3) => `<path d="M0 400 Q100 330 200 390 T400 360 V600 H0Z" fill="${c1}"/><path d="M0 450 Q120 390 240 440 T400 430 V600 H0Z" fill="${c2}"/><path d="M0 510 Q150 470 280 510 T400 500 V600 H0Z" fill="${c3}"/>`;
    return [
      mk('#f6b26b', '#ffe3b0', '<circle cx="260" cy="330" r="60" fill="#fff3d6" opacity=".9"/>' + hills('#7a8c6a', '#566a4b', '#3a4c37')),
      mk('#0f2747', '#35618f', '<g fill="#fff">' + [[50, 60], [120, 140], [210, 50], [300, 110], [350, 190], [80, 230], [260, 220]].map(([x, y]) => `<circle cx="${x}" cy="${y}" r="2"/>`).join('') + '</g><path d="M0 430 L90 330 L170 410 L260 300 L400 420 V600 H0Z" fill="#14233d"/><path d="M0 500 L120 430 L240 490 L400 440 V600 H0Z" fill="#0b1626"/>'),
      mk('#9ad0ec', '#e7f4fb', '<ellipse cx="110" cy="130" rx="70" ry="22" fill="#fff" opacity=".85"/><ellipse cx="300" cy="200" rx="90" ry="26" fill="#fff" opacity=".8"/><rect y="380" width="400" height="220" fill="#3f86b8"/><path d="M0 420 Q50 410 100 420 T200 420 T300 420 T400 420" stroke="#fff" stroke-opacity=".5" fill="none" stroke-width="3"/><path d="M0 470 Q60 460 120 470 T240 470 T400 470" stroke="#fff" stroke-opacity=".35" fill="none" stroke-width="3"/>'),
      mk('#d8e8c0', '#9fc27a', '<path d="M0 360 Q200 300 400 370 V600 H0Z" fill="#6f9a52"/>' + [[60, 400], [150, 360], [250, 390], [330, 350]].map(([x, y]) => `<path d="M${x} ${y} l-28 110 h56z" fill="#2f5a34"/><path d="M${x} ${y - 40} l-22 90 h44z" fill="#3b6c3e"/>`).join('')),
      mk('#6b3e75', '#f08a5d', '<circle cx="200" cy="360" r="80" fill="#ffd27a"/><rect y="400" width="400" height="200" fill="#3a2540"/><path d="M0 400 Q100 380 200 400 T400 400" fill="none" stroke="#ffd27a" stroke-opacity=".5" stroke-width="3"/>'),
      mk('#c9d6e6', '#f2f5fa', '<path d="M0 420 L120 290 L210 400 L290 320 L400 430 V600 H0Z" fill="#8fa3bd"/><path d="M120 290 l-30 40 l25 -8 l20 18 l15 -50z" fill="#fff"/><path d="M0 500 Q200 440 400 500 V600 H0Z" fill="#dfe7f1"/>'),
    ];
  })();
  const sceneIndex = () => { const days = Math.floor((Date.now() - new Date().getTimezoneOffset() * 60000) / DAY); return (days + V.dayOffset) % SCENES.length; };

  function todaysRef() {
    const days = Math.floor((Date.now() - new Date().getTimezoneOffset() * 60000) / DAY);
    const [b, c, v1, v2] = DAILY[(days + V.dayOffset) % DAILY.length];
    return { b, c, v1, v2 };
  }
  function renderDaily() {
    const r = todaysRef(), tr = S.translation;
    const parts = []; for (let v = r.v1; v <= r.v2; v++) parts.push(verseText(tr, r.b, r.c, v));
    $('#dailyText').textContent = parts.join(' ');
    $('#dailyLabel').textContent = `${refLabel(r.b, r.c, r.v1, r.v2)} (${tr})`;
    const hero = $('#dailyHero');
    hero.classList.toggle('photo', S.bg);
    hero.style.backgroundImage = S.bg ? SCENES[sceneIndex()] : '';
    const cont = $('#dailyContinue');
    cont.hidden = !S.lastPos;
    if (S.lastPos) cont.textContent = `Continue reading ${bookName(S.lastPos.b)} ${S.lastPos.c}`;
  }
  $('#dailyCopy').addEventListener('click', () => { const r = todaysRef(); copyText(shareTextFor({ b: r.b, c: r.c, v: r.v1 }, { v: r.v2 })); });
  $('#dailyShare').addEventListener('click', () => { const r = todaysRef(); openShare({ b: r.b, c: r.c, v: r.v1 }, { b: r.b, c: r.c, v: r.v2 }); });
  $('#dailyContext').addEventListener('click', () => { const r = todaysRef(); openChapter(r.b, r.c, { verse: r.v1 }); });
  $('#dailyContinue').addEventListener('click', () => S.lastPos && openChapter(S.lastPos.b, S.lastPos.c));
  $('#dailyNext').addEventListener('click', () => { V.dayOffset++; renderDaily(); });

  /* ---------- Saved ---------- */

  let notesFilter = '';
  function renderSaved() {
    $$('.subtabs button').forEach((b) => b.setAttribute('aria-selected', String(b.dataset.sub === S.savedSub)));
    const tools = $('#savedTools');
    if (S.savedSub === 'bookmarks') {
      tools.innerHTML = `<label for="sortSel">Sort by</label><select id="sortSel"><option value="canon">Bible order</option><option value="date">Date added</option></select>`;
      $('#sortSel').value = S.bookmarkSort;
      $('#sortSel').addEventListener('change', (e) => { S.bookmarkSort = e.target.value; save(); renderSaved(); });
    } else if (S.savedSub === 'notes') {
      tools.innerHTML = `<input type="search" id="noteSearch" placeholder="Search in notes" aria-label="Search in notes">`;
      $('#noteSearch').value = notesFilter;
      $('#noteSearch').addEventListener('input', (e) => { notesFilter = e.target.value; renderList(); });
    } else tools.innerHTML = '';
    renderList();
  }
  const canonSort = (a, b) => a.b - b.b || a.c - b.c || a.v - b.v;
  function renderList() {
    const list = $('#savedList'), kind = S.savedSub;
    let items = S[kind].slice();
    if (kind === 'bookmarks') items.sort(S.bookmarkSort === 'date' ? (a, b) => b.at - a.at : canonSort);
    else if (kind === 'notes') { const q = notesFilter.trim().toLowerCase(); if (q) items = items.filter((n) => n.text.toLowerCase().includes(q)); items.sort((a, b) => b.at - a.at); }
    else items.sort((a, b) => b.at - a.at);
    list.innerHTML = '';
    if (!items.length) {
      const msg = { bookmarks: 'No bookmarks yet. Select a verse and tap Bookmark.', highlights: 'No highlights yet. Select a verse and tap Highlight.', notes: notesFilter ? 'No notes match your search.' : 'No notes yet. Select a verse and tap Note.' }[kind];
      list.innerHTML = `<div class="empty-state">${icon(kind === 'bookmarks' ? 'bookmark' : kind === 'notes' ? 'note' : 'marker')}<p>${msg}</p></div>`;
      return;
    }
    items.forEach((it) => list.appendChild(savedRow(kind, it)));
  }
  function savedRow(kind, it) {
    const wrap = document.createElement('div');
    wrap.className = 'item-wrap';
    const snippet = verseText(S.translation, it.b, it.c, it.v) || '';
    const colorVar = it.color ? `var(--hl-${it.color})` : 'transparent';
    wrap.innerHTML = `<div class="del-bg" aria-hidden="true">${icon('trash')}</div>
      <div class="item">
        <button type="button" class="open">${kind === 'highlights' ? `<span class="strip" style="background:${colorVar};border:1px solid var(--line)"></span>` : ''}
          <span class="body"><span class="ref">${esc(refLabel(it.b, it.c, it.v))}</span>
          ${kind === 'notes' ? `<div class="note-text">${esc(it.text)}</div>` : ''}
          <div class="snip">${esc(snippet)}</div></span></button>
        <button type="button" class="del" aria-label="Delete ${esc(refLabel(it.b, it.c, it.v))}">${icon('trash')}</button></div>`;
    const row = $('.item', wrap);
    $('.open', wrap).addEventListener('click', () => {
      if (wrap.dataset.moved) return;
      openChapter(it.b, it.c, { verse: it.v });
      if (kind === 'notes') openNote({ b: it.b, c: it.c, v: it.v });
    });
    const remove = () => {
      const i = S[kind].findIndex((x) => sameVerse(x, it));
      if (i < 0) return;
      const [gone] = S[kind].splice(i, 1);
      save(); renderList();
      snack(`${{ bookmarks: 'Bookmark', highlights: 'Highlight', notes: 'Note' }[kind]} deleted`, { action: 'Undo', ms: 5000, onAction: () => { S[kind].push(gone); save(); renderList(); } });
    };
    $('.del', wrap).addEventListener('click', remove);
    /* swipe left to delete */
    let sx = null;
    row.addEventListener('pointerdown', (e) => { if (e.target.closest('.del')) return; sx = e.clientX; wrap.dataset.moved = ''; row.style.transition = 'none'; });
    row.addEventListener('pointermove', (e) => {
      if (sx == null) return;
      const dx = Math.min(0, e.clientX - sx);
      if (Math.abs(dx) > 6) { wrap.dataset.moved = '1'; wrap.classList.add('swiping'); }
      row.style.transform = `translateX(${dx}px)`;
    });
    const end = (e) => {
      if (sx == null) return;
      const dx = e.clientX - sx; sx = null;
      row.style.transition = ''; row.style.transform = ''; wrap.classList.remove('swiping');
      if (dx < -90) remove();
      setTimeout(() => { wrap.dataset.moved = ''; }, 0);
    };
    row.addEventListener('pointerup', end);
    row.addEventListener('pointercancel', end);
    return wrap;
  }
  $$('.subtabs button').forEach((b) => b.addEventListener('click', () => { S.savedSub = b.dataset.sub; save(); renderSaved(); }));

  /* ---------- Search ---------- */

  const norm = (s) => s.toLowerCase().replace(/[^a-z0-9]/g, '');
  function parseRef(q) {
    const m = q.trim().match(/^([1-3]?\s*[a-z][a-z .]*?)\s+(\d{1,3})(?::(\d{1,3}))?$/i);
    if (!m) return null;
    const key = norm(m[1]);
    let idx = BOOKS.findIndex(([n]) => norm(n) === key);
    if (idx < 0) idx = BOOKS.findIndex(([n]) => norm(n).startsWith(key));
    if (idx < 0 || key.length < 2) return null;
    const c = Number(m[2]);
    if (c < 1 || c > BOOKS[idx][1]) return null;
    return { b: idx + 1, c, v: m[3] ? Number(m[3]) : null };
  }
  function doSearch() {
    const q = $('#searchInput').value.trim();
    $('#searchClear').hidden = !q;
    $('#searchTr').textContent = S.translation;
    const out = $('#searchResults');
    if (!q) {
      out.innerHTML = `<div class="empty-state">${icon('search')}<p>Search for a word or phrase</p></div><p class="scope-note">Prototype: this searches the 12 sample chapters only. Try "love", "shepherd" or "John 3:16".</p>`;
      return;
    }
    let html = '';
    const ref = parseRef(q);
    if (ref) {
      const label = ref.v ? refLabel(ref.b, ref.c, ref.v) : `${bookName(ref.b)} ${ref.c}`;
      html += `<button type="button" class="result goto" data-go="${ref.b}:${ref.c}:${ref.v || ''}">${icon('right')}Go to ${esc(label)}</button>`;
    }
    const words = q.toLowerCase().split(/\s+/).filter(Boolean);
    const hits = [];
    const tr = S.translation;
    Object.keys(SAMPLE[tr]).forEach((k) => {
      const [b, c] = k.split(':').map(Number);
      if (S.scope === 'ot' && b > window.OT_COUNT) return;
      if (S.scope === 'nt' && b <= window.OT_COUNT) return;
      SAMPLE[tr][k].forEach((text, i) => { const low = text.toLowerCase(); if (words.every((w) => low.includes(w))) hits.push({ b, c, v: i + 1, text }); });
    });
    hits.sort(canonSort);
    hits.slice(0, 50).forEach((h) => {
      let snip = h.text;
      if (snip.length > 150) { const at = Math.max(0, snip.toLowerCase().indexOf(words[0]) - 50); snip = (at ? '… ' : '') + snip.slice(at, at + 150) + '…'; }
      let safe = esc(snip);
      words.forEach((w) => { safe = safe.replace(new RegExp(`(${w.replace(/[.*+?^${}()|[\]\\]/g, '\\$&')})`, 'ig'), '<mark>$1</mark>'); });
      html += `<button type="button" class="result" data-go="${h.b}:${h.c}:${h.v}"><b>${esc(refLabel(h.b, h.c, h.v))}</b><span>${safe}</span></button>`;
    });
    if (!hits.length && !ref) html += `<div class="empty-state">${icon('search')}<p>No verses found for "${esc(q)}"</p></div>`;
    if (hits.length) html += `<p class="scope-note">${hits.length} verse${hits.length === 1 ? '' : 's'} in the sample chapters</p>`;
    out.innerHTML = html;
    $$('[data-go]', out).forEach((b) => b.addEventListener('click', () => { const [bb, cc, vv] = b.dataset.go.split(':'); openChapter(Number(bb), Number(cc), vv ? { verse: Number(vv) } : {}); }));
  }
  let searchTimer = null;
  $('#searchInput').addEventListener('input', () => { clearTimeout(searchTimer); searchTimer = setTimeout(doSearch, 200); $('#searchClear').hidden = !$('#searchInput').value; });
  $('#searchClear').addEventListener('click', () => { $('#searchInput').value = ''; doSearch(); $('#searchInput').focus(); });
  $('#searchBack').addEventListener('click', () => go('read'));
  $('#searchBtn').addEventListener('click', () => openSearch());
  $$('.filters [data-scope]').forEach((b) => b.addEventListener('click', () => { S.scope = b.dataset.scope; syncScope(); doSearch(); }));
  function syncScope() { $$('.filters [data-scope]').forEach((b) => b.setAttribute('aria-pressed', String(b.dataset.scope === S.scope))); }
  function openSearch(q = '') {
    go('search'); syncScope();
    $('#searchInput').value = q;
    doSearch();
    if (!q) $('#searchInput').focus();
  }
  S.scope = 'all';

  /* ---------- Settings ---------- */

  const fmtTime = (h, m) => `${((h + 11) % 12) + 1}:${String(m).padStart(2, '0')} ${h < 12 ? 'AM' : 'PM'}`;
  function renderSettings() {
    $('#trRadios').innerHTML = window.TRANSLATIONS.map((t) => `<button type="button" class="radio" role="radio" aria-checked="${t.code === S.translation}" data-code="${t.code}"><span class="dot"></span><span><strong>${esc(t.name)}</strong><small>${t.code}</small></span></button>`).join('');
    $$('#trRadios .radio').forEach((b) => b.addEventListener('click', () => { S.translation = b.dataset.code; save(); renderSettings(); renderReader(); }));
    setSwitch('#reminderSwitch', S.reminderOn);
    setSwitch('#crashSwitch', S.crash);
    setSwitch('#bgSwitch', S.bg);
    $('#timeRow').classList.toggle('off', !S.reminderOn);
    $('#timeInput').disabled = !S.reminderOn;
    $('#timeInput').value = `${String(S.hour).padStart(2, '0')}:${String(S.minute).padStart(2, '0')}`;
    $('#timeText').textContent = fmtTime(S.hour, S.minute);
    $('#fontPreview').textContent = 'In the beginning God created the heavens and the earth.';
    applySize();
  }
  function setSwitch(sel, on) { $(sel).setAttribute('aria-checked', String(on)); }

  $$('[data-theme-set]').forEach((b) => b.addEventListener('click', () => { S.theme = b.dataset.themeSet; save(); applyTheme(); }));
  $$('[data-phase]').forEach((b) => { if (b.tagName === 'BUTTON') b.addEventListener('click', () => { S.phase = Number(b.dataset.phase); save(); applyPhase(); }); });
  $('#fontRange').addEventListener('input', (e) => { S.fontScale = Number(e.target.value); save(); applySize(); });

  $('#reminderSwitch').addEventListener('click', () => {
    if (S.reminderOn) { S.reminderOn = false; save(); renderSettings(); return; }
    $('#permDialog').hidden = false;
    $('#permAllow').focus();
  });
  $('#permAllow').addEventListener('click', () => { $('#permDialog').hidden = true; S.reminderOn = true; save(); renderSettings(); snack('Reminder on. Next 30 days scheduled.'); });
  $('#permDeny').addEventListener('click', () => {
    $('#permDialog').hidden = true;
    snack('Notifications are turned off for this app. Allow them in your phone settings to get the reminder.', { ms: 4500 });
    renderSettings();
  });
  $('#timeInput').addEventListener('change', (e) => {
    const [h, m] = e.target.value.split(':').map(Number);
    if (!Number.isNaN(h)) { S.hour = h; S.minute = m; save(); renderSettings(); }
  });
  $('#bgSwitch').addEventListener('click', () => { S.bg = !S.bg; if (!S.bg && card.style === 'photo') card.style = 's1'; save(); renderSettings(); });
  $('#crashSwitch').addEventListener('click', () => { S.crash = !S.crash; save(); renderSettings(); });

  /* Reminder notification preview */
  let notifTimer = null;
  function showNotification() {
    const r = todaysRef(), parts = [];
    for (let v = r.v1; v <= r.v2; v++) parts.push(verseText(S.translation, r.b, r.c, v));
    $('#notifText').textContent = `${parts.join(' ')} — ${refLabel(r.b, r.c, r.v1, r.v2)} (${S.translation})`;
    const n = $('#notif');
    n.hidden = false;
    n.onclick = () => { n.hidden = true; openChapter(r.b, r.c, { verse: r.v1 }); };
    clearTimeout(notifTimer);
    notifTimer = setTimeout(() => { n.hidden = true; }, 9000);
  }
  $('#previewNotif').addEventListener('click', showNotification);

  /* ---------- Planned screens (phases 3 and 4, mockups) ---------- */

  function openPlanned(kind) {
    V.back = V.screen === 'search' ? 'read' : V.tab;
    go('planned');
    const body = $('#plannedBody');
    if (kind === 'account') {
      $('#plannedTitle').textContent = 'Account';
      body.innerHTML = `<div class="planned"><span class="badge">Planned: Phase 4</span>
        <p>Sign in to keep bookmarks, highlights and notes on all your devices. The app works without an account.</p>
        <button type="button" class="big-btn" disabled>Sign in with Apple</button>
        <button type="button" class="big-btn" disabled>Sign in with Google</button>
        <button type="button" class="big-btn" disabled>Send sign-in link by email</button></div>`;
    } else if (kind === 'plans') {
      $('#plannedTitle').textContent = 'Reading plans';
      body.innerHTML = `<div class="planned"><span class="badge">Planned: Phase 4</span>
        <p>Plans pick up where you left off after missed days. No streaks and no guilt.</p>
        ${[['Bible in a year', 'Day 12 of 365', 3], ['Gospels in 30 days', 'Not started', 0], ['Psalms and Proverbs', 'Day 5 of 60', 8]].map(([n, s, p]) => `<div class="plan-card"><strong>${n}</strong><small>${s}</small><div class="bar"><i style="width:${p}%"></i></div></div>`).join('')}</div>`;
    } else {
      $('#plannedTitle').textContent = 'Genesis 1 · Parallel view';
      const en = SAMPLE.KJV['1:1'];
      body.innerHTML = `<div class="planned"><span class="badge">Planned: Phase 3</span>
        <p>Hebrew above, English (KJV here) below. Tap an underlined word to study it (two words are wired in this mockup).</p></div>` +
        window.HEBREW.map((h) => `<div class="heb-verse"><div class="heb">${h.words.map((w, i) => `<button type="button" class="${w.s ? 'wired' : ''}" data-v="${h.v}" data-i="${i}">${w.t}</button>`).join('')}</div>
          <div class="heb-en"><span class="heb-v">${h.v}</span>${esc(en[h.v - 1])}</div></div>`).join('');
      $$('.heb button.wired', body).forEach((b) => b.addEventListener('click', () => {
        const w = window.HEBREW[Number(b.dataset.v) - 1].words[Number(b.dataset.i)];
        $('#wordBody').innerHTML = `<p class="word-big" lang="he">${w.t}</p>
          <dl class="word-grid"><dt>Transliteration</dt><dd>${esc(w.tr)}</dd><dt>Lemma</dt><dd lang="he">${w.lemma}</dd><dt>Meaning</dt><dd>${esc(w.gloss)}</dd><dt>Strong's number</dt><dd>${w.s}</dd></dl>
          <div class="btn-row"><button type="button" class="tonal" data-snack="Opens the lexicon entry ${w.s}">Open lexicon</button><button type="button" class="tonal" data-snack="Lists the other verses with ${w.s}">Other occurrences</button></div>`;
        $$('[data-snack]', $('#wordBody')).forEach((x) => x.addEventListener('click', () => snack(x.dataset.snack)));
        openSheet('#wordSheet');
      }));
    }
  }
  $$('[data-planned]').forEach((b) => b.addEventListener('click', () => openPlanned(b.dataset.planned)));
  $('#plannedBack').addEventListener('click', () => go(V.back));

  /* ---------- Side panel shortcuts ---------- */

  const jumps = {
    read: () => openChapter(43, 3),
    picker: () => { openChapter(43, 3); openPicker(); },
    verse: () => openChapter(43, 3, { verse: 16, select: 16 }),
    daily: () => go('daily'),
    notification: () => { go('daily'); showNotification(); },
    search: () => { if (S.phase === 1) { S.phase = 2; save(); applyPhase(); } openSearch('love'); },
    saved: () => { if (S.phase === 1) { S.phase = 2; save(); applyPhase(); } go('saved'); },
    settings: () => go('settings'),
    share: () => { if (S.phase === 1) { S.phase = 2; save(); applyPhase(); } openChapter(43, 3, { verse: 16, select: 16 }); const id = { b: 43, c: 3, v: 16 }; openShare(id, id); renderCardEditor(id, id); },
    hebrew: () => openPlanned('hebrew'),
  };
  $$('[data-jump]').forEach((b) => b.addEventListener('click', () => jumps[b.dataset.jump]()));
  const reset = () => { try { localStorage.removeItem(KEY); } catch (e) { /* ignore */ } location.reload(); };
  $('#resetAll').addEventListener('click', reset);
  $$('[data-reset]').forEach((b) => b.addEventListener('click', reset));

  /* ---------- Start ---------- */

  applyTheme(); applyPhase(); applySize();
  const start = S.lastPos || { b: 43, c: 1 };
  V.book = start.b; V.chapter = start.c;
  go('read');
  renderReader();
  setTimeout(() => { $('#splash').classList.add('gone'); setTimeout(() => { $('#splash').hidden = true; }, 600); }, 900);
})();
