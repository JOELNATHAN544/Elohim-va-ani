/* Elohim va'ani - HTML prototype: data, helpers, icons, saved data and transient UI state.
   Part of the prototype script. The app-*.js files load in order in index.html.
   Screens and flows follow docs/SCREENS.md. All data is sample data. */
'use strict';

  // ---------------------------------------------------------------- data
  const D = window.PROTOTYPE_DATA;
  const BOOKS = D.books.map(([id, name, chapters]) => ({ id, name, chapters }));
  const BOOK_BY_ID = new Map(BOOKS.map(b => [b.id, b]));
  const BOOK_BY_NAME = new Map(BOOKS.map(b => [b.name.toLowerCase(), b]));
  const TRANS = D.translations;
  const STORE_KEY = 'elohim-prototype-v1';
  const HL_COLORS = [
    { key: 'yellow', label: 'Yellow' },
    { key: 'green', label: 'Green' },
    { key: 'blue', label: 'Blue' },
    { key: 'pink', label: 'Pink' },
  ];
  const ABBR = {
    gen: 'Genesis', ex: 'Exodus', exo: 'Exodus', lev: 'Leviticus', num: 'Numbers', deut: 'Deuteronomy',
    josh: 'Joshua', judg: 'Judges', ruth: 'Ruth', '1sam': '1 Samuel', '2sam': '2 Samuel', '1kgs': '1 Kings',
    '2kgs': '2 Kings', '1chr': '1 Chronicles', '2chr': '2 Chronicles', ezra: 'Ezra', neh: 'Nehemiah',
    esth: 'Esther', job: 'Job', ps: 'Psalms', psa: 'Psalms', psalm: 'Psalms', psalms: 'Psalms',
    prov: 'Proverbs', eccl: 'Ecclesiastes', song: 'Song of Solomon', isa: 'Isaiah', jer: 'Jeremiah',
    lam: 'Lamentations', ezek: 'Ezekiel', dan: 'Daniel', hos: 'Hosea', joel: 'Joel', amos: 'Amos',
    obad: 'Obadiah', jonah: 'Jonah', mic: 'Micah', nah: 'Nahum', hab: 'Habakkuk', zeph: 'Zephaniah',
    hag: 'Haggai', zech: 'Zechariah', mal: 'Malachi', matt: 'Matthew', mt: 'Matthew', mark: 'Mark',
    mk: 'Mark', luke: 'Luke', lk: 'Luke', john: 'John', jn: 'John', acts: 'Acts', rom: 'Romans',
    '1cor': '1 Corinthians', '2cor': '2 Corinthians', gal: 'Galatians', eph: 'Ephesians', phil: 'Philippians',
    col: 'Colossians', '1thess': '1 Thessalonians', '2thess': '2 Thessalonians', '1tim': '1 Timothy',
    '2tim': '2 Timothy', titus: 'Titus', phlm: 'Philemon', heb: 'Hebrews', jas: 'James', james: 'James',
    '1pet': '1 Peter', '2pet': '2 Peter', '1john': '1 John', '2john': '2 John', '3john': '3 John',
    jude: 'Jude', rev: 'Revelation', revelation: 'Revelation',
  };

  const root = document.getElementById('app');
  const body = document.body;

  // ---------------------------------------------------------------- helpers
  function esc(v) {
    return String(v == null ? '' : v).replace(/[&<>"']/g, ch => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[ch]));
  }
  function clone(o) { return JSON.parse(JSON.stringify(o)); }
  function uid(prefix) { return (prefix || 'x') + '-' + Date.now().toString(36) + '-' + Math.random().toString(36).slice(2, 8); }
  function truncate(text, n) {
    const s = String(text || '');
    return s.length > n ? s.slice(0, n - 1).trimEnd() + '…' : s;
  }
  function normStr(s) {
    let out = '';
    for (const ch of String(s)) {
      const d = ch.normalize ? ch.normalize('NFD') : ch;
      out += (d && d.length ? d.charAt(0) : ch).toLowerCase();
    }
    return out;
  }
  function stripMarks(tok) {
    let out = '';
    for (const ch of String(tok)) {
      const c = ch.codePointAt(0);
      if (c >= 0x0591 && c <= 0x05c7) continue;
      if (ch === '\u05be' || ch === '\u05f3' || ch === '\u05f4') continue;
      out += ch;
    }
    return out;
  }

  // ---------------------------------------------------------------- icons
  const ICONS = {
    search: '<circle cx="11" cy="11" r="7"/><path d="M16.5 16.5 21 21"/>',
    chevronDown: '<path d="m6 9 6 6 6-6"/>',
    chevronLeft: '<path d="m15 18-6-6 6-6"/>',
    chevronRight: '<path d="m9 18 6-6-6-6"/>',
    close: '<path d="M6 6l12 12M18 6 6 18"/>',
    bookmark: '<path d="M6.5 4.5h11a1 1 0 0 1 1 1v15l-6.5-4.2L5.5 20.5v-15a1 1 0 0 1 1-1z"/>',
    highlight: '<path d="M4 20h16"/><path d="M14.8 4.6a2 2 0 0 1 2.8 0l1.8 1.8a2 2 0 0 1 0 2.8L10 18.2H6.2l-1.4-1.4z"/><path d="m12.5 7 4.5 4.5"/>',
    note: '<rect x="5" y="3.5" width="14" height="17" rx="2"/><path d="M8.5 8.5h7M8.5 12h7M8.5 15.5h4.5"/>',
    copy: '<rect x="8" y="8" width="12" height="12" rx="2"/><path d="M16 8V6a2 2 0 0 0-2-2H6a2 2 0 0 0-2 2v8a2 2 0 0 0 2 2h2"/>',
    share: '<circle cx="18" cy="5" r="2.6"/><circle cx="6" cy="12" r="2.6"/><circle cx="18" cy="19" r="2.6"/><path d="m8.4 10.8 7.2-4.4M8.4 13.2l7.2 4.4"/>',
    book: '<path d="M12 6.5C10 5 7.5 4.3 4.5 4.3v14.2c3 0 5.5.7 7.5 2.2 2-1.5 4.5-2.2 7.5-2.2V4.3c-3 0-5.5.7-7.5 2.2z"/><path d="M12 6.5v14.2"/>',
    daily: '<circle cx="12" cy="12" r="4"/><path d="M12 2.5v2.2M12 19.3v2.2M2.5 12h2.2M19.3 12h2.2M5.3 5.3l1.6 1.6M17.1 17.1l1.6 1.6M18.7 5.3l-1.6 1.6M6.9 17.1l-1.6 1.6"/>',
    settings: '<path d="M4 7h9M17 7h3M4 17h3M11 17h9"/><circle cx="15" cy="7" r="2.4"/><circle cx="9" cy="17" r="2.4"/>',
    clock: '<circle cx="12" cy="12" r="8.5"/><path d="M12 7.5V12l3 2"/>',
    check: '<path d="m5 12.5 4.5 4.5L19 7.5"/>',
    arrowLeft: '<path d="M20 12H4"/><path d="m10 6-6 6 6 6"/>',
    trash: '<path d="M4.5 7h15M9.5 7V4.8h5V7M6.8 7l.9 12.2h8.6L17.2 7M10 10.5v5.5M14 10.5v5.5"/>',
    sort: '<path d="M4 7h10M4 12h7M4 17h4M17 5v14M13.5 15.5 17 19l3.5-3.5"/>',
    image: '<rect x="3.5" y="4.5" width="17" height="15" rx="2.5"/><circle cx="9" cy="10" r="1.8"/><path d="m4.5 17 4.5-4.5 3.5 3.5 2.5-2 4.5 4"/>',
    device: '<rect x="3.5" y="5" width="17" height="11.5" rx="2"/><path d="M8.5 20h7M12 16.5V20"/>',
    sun: '<circle cx="12" cy="12" r="4"/><path d="M12 2.5v2.2M12 19.3v2.2M2.5 12h2.2M19.3 12h2.2M5.3 5.3l1.6 1.6M17.1 17.1l1.6 1.6M18.7 5.3l-1.6 1.6M6.9 17.1l-1.6 1.6"/>',
    moon: '<path d="M20 14.5A8.5 8.5 0 0 1 9.5 4 8.5 8.5 0 1 0 20 14.5z"/>',
    calendar: '<rect x="4" y="5.5" width="16" height="14.5" rx="2"/><path d="M4 10h16M8 3.5v4M16 3.5v4"/>',
  };
  function ic(name, size = 24, filled = false) {
    const fill = name === 'bookmark' && filled ? 'currentColor' : 'none';
    return '<svg class="ic" viewBox="0 0 24 24" width="' + size + '" height="' + size + '" fill="' + fill + '" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true" focusable="false">' + (ICONS[name] || '') + '</svg>';
  }

  // ---------------------------------------------------------------- saved data
  function defaultPrefs() {
    return {
      theme: 'system', textScale: 100, translation: 'OEB', reminder: false, reminderTime: '08:00',
      crashReports: false, lastRead: null, account: null, planProgress: {},
    };
  }
  function loadStored() {
    try { const raw = localStorage.getItem(STORE_KEY); return raw ? JSON.parse(raw) : null; } catch (e) { return null; }
  }
  const stored = loadStored();
  let prefs = Object.assign(defaultPrefs(), (stored && stored.prefs) || {});
  if (!prefs.planProgress || typeof prefs.planProgress !== 'object') prefs.planProgress = {};
  let user;
  if (stored) {
    const u = stored.user || {};
    user = {
      bookmarks: Array.isArray(u.bookmarks) ? u.bookmarks : [],
      highlights: Array.isArray(u.highlights) ? u.highlights : [],
      notes: Array.isArray(u.notes) ? u.notes : [],
    };
  } else {
    prefs.planProgress = { 'gospels-30': [1] };
    user = clone(D.seeds);
  }
  function save() {
    try { localStorage.setItem(STORE_KEY, JSON.stringify({ prefs, user })); } catch (e) { /* private mode */ }
  }

  function verseText(b, c, v, trans) {
    const arr = (D.chapters[trans] || {})[b + ':' + c];
    return arr && arr[v] ? arr[v] : '';
  }
  function verseTextAny(b, c, v) {
    return verseText(b, c, v, prefs.translation) || verseText(b, c, v, 'OEB') || verseText(b, c, v, 'KJV') || '';
  }
  function verseRef(b, c, v) { return BOOK_BY_ID.get(b).name + ' ' + c + ':' + v; }
  function findBookmark(b, c, v) { return user.bookmarks.find(x => x.book === b && x.chapter === c && x.verse === v) || null; }
  function findHighlight(b, c, v) { return user.highlights.find(x => x.book === b && x.chapter === c && x.verse === v) || null; }
  function findNote(b, c, v) { return user.notes.find(x => x.book === b && x.chapter === c && x.verse === v) || null; }
  function toggleBookmark(b, c, v) {
    const ex = findBookmark(b, c, v);
    if (ex) { user.bookmarks = user.bookmarks.filter(x => x !== ex); save(); return false; }
    user.bookmarks.push({ id: uid('bm'), book: b, chapter: c, verse: v, label: null, addedAt: Date.now() });
    save();
    return true;
  }
  function setHighlight(b, c, v, color) {
    const ex = findHighlight(b, c, v);
    if (ex) { ex.color = color; ex.addedAt = Date.now(); } else {
      user.highlights.push({ id: uid('hl'), book: b, chapter: c, verse: v, color, addedAt: Date.now() });
    }
    save();
  }
  function removeHighlight(b, c, v) {
    user.highlights = user.highlights.filter(x => !(x.book === b && x.chapter === c && x.verse === v));
    save();
  }
  function setNote(b, c, v, text) {
    const ex = findNote(b, c, v);
    if (ex) { ex.text = text; ex.updatedAt = Date.now(); } else {
      user.notes.push({ id: uid('nt'), book: b, chapter: c, verse: v, text, updatedAt: Date.now() });
    }
    save();
  }
  function removeNote(b, c, v) {
    user.notes = user.notes.filter(x => !(x.book === b && x.chapter === c && x.verse === v));
    save();
  }
  function saveLastRead(bookId, chapter, scroll) {
    prefs.lastRead = { book: bookId, chapter, scroll: Math.max(0, Math.min(1, Number(scroll) || 0)) };
    save();
  }

  // ---------------------------------------------------------------- transient UI state
  const ui = {
    cleanup: [],
    overlays: [],
    selected: null,
    highlightPicker: false,
    parallel: null,
    searchReturn: null,
    lexReturn: null,
    savedSort: 'canon',
    notesQuery: '',
    settingsScroll: 0,
    pendingScroll: null,
    readerToken: 0,
    demo: {},
  };

  function clearScreenTimers() {
    ui.cleanup.forEach(fn => { try { fn(); } catch (e) { /* ignore */ } });
    ui.cleanup = [];
  }
  function later(fn, ms) {
    const id = setTimeout(() => { try { fn(); } catch (e) { console.error(e); } }, ms);
    ui.cleanup.push(() => clearTimeout(id));
    return id;
  }
