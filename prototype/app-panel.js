/* Elohim va'ani - HTML prototype: lexicon, prototype panel and start.
   Part of the prototype script. The app-*.js files load in order in index.html.
   Screens and flows follow docs/SCREENS.md. All data is sample data. */
'use strict';

  // ---------------------------------------------------------------- lexicon (Phase 3 preview)
  function lexiconScreen(rawStrongs) {
    const strongs = String(rawStrongs || '').toUpperCase();
    const entry = D.lexicon[strongs];
    const backPath = ui.lexReturn ? ui.lexReturn.replace(/^#/, '') : '/read/19/23';
    const back = '<button class="iconbtn" type="button" data-go="' + esc(backPath) + '" aria-label="Back to reading">' + ic('arrowLeft') + '</button><h1 class="appbar-title">' + esc(strongs) + '</h1>';
    if (!entry) {
      mount(appbarHtml({ leading: back, chip: 'Phase 3 preview' }) +
        '<div class="content"><div class="state fill"><p>No lexicon entry for "' + esc(strongs) + '" in the sample.</p>' +
        '<button class="btn btn-tonal" type="button" data-go="/read/19/23">Back to reading</button></div></div>');
      return;
    }
    const occ = entry.occurrences.map(o => {
      const he = verseText(o[0], o[1], o[2], 'WLC');
      return '<button class="occ-row" type="button" data-go="/read/' + o[0] + '/' + o[1] + '?verse=' + o[2] + '">' +
        '<span class="occ-ref">' + esc(verseRef(o[0], o[1], o[2])) + '</span>' +
        '<span class="occ-text" lang="he" dir="rtl">' + esc(truncate(he, 80)) + '</span></button>';
    }).join('');
    const body = '<div class="lex-wrap">' +
      '<div class="lex-card">' +
      '<div class="lex-top"><span class="lex-strongs">' + esc(entry.strongs) + '</span><span class="chip soft">' + esc(entry.gloss) + '</span></div>' +
      '<p class="lex-lemma" lang="he" dir="rtl">' + esc(entry.lemma) + '</p>' +
      '<p class="lex-translit">' + esc(entry.translit) + '</p>' +
      '<p class="lex-gloss">' + esc(entry.gloss) + '</p>' +
      '<p class="lex-def">' + esc(entry.definition) + '</p>' +
      '</div>' +
      '<h2 class="section-title">Occurrences in the sample (' + entry.occurrences.length + ')</h2>' +
      '<div class="lex-occ">' + occ + '</div>' +
      '</div>';
    mount(appbarHtml({ leading: back, chip: 'Phase 3 preview' }) + '<div class="content">' + body + '</div>');
  }

  // ---------------------------------------------------------------- prototype panel
  function resetAll() {
    try { localStorage.removeItem(STORE_KEY); } catch (e) { /* ignore */ }
    prefs = defaultPrefs();
    prefs.planProgress = { 'gospels-30': [1] };
    user = clone(D.seeds);
    ui.selected = null; ui.highlightPicker = false; ui.parallel = null;
    ui.searchReturn = null; ui.lexReturn = null; ui.pendingScroll = null;
    ui.savedSort = 'canon'; ui.notesQuery = ''; ui.settingsScroll = 0; ui.demo = {};
    applyTheme();
    save();
  }
  function ensureSampleTranslation(b, c) {
    const key = b + ':' + c;
    if ((D.chapters[prefs.translation] || {})[key]) return;
    if ((D.chapters.OEB || {})[key]) prefs.translation = 'OEB';
    else if ((D.chapters.KJV || {})[key]) prefs.translation = 'KJV';
  }
  function handlePanelAction(btn) {
    const act = btn.dataset.action;
    const ds = btn.dataset;
    const clear = () => { ui.parallel = null; ui.selected = null; ui.highlightPicker = false; };
    switch (act) {
      case 'splash': clear(); navigate('/splash'); break;
      case 'notfound': clear(); navigate('/no-such-page'); break;
      case 'open-reader': {
        clear();
        const b = +ds.book, c = +ds.chapter;
        if (ds.translation) prefs.translation = ds.translation;
        else ensureSampleTranslation(b, c);
        save();
        const q = new URLSearchParams();
        if (ds.verse) q.set('verse', ds.verse);
        if (ds.picker) q.set('picker', '1');
        if (ds.note) q.set('note', '1');
        if (ds.share) q.set('share', '1');
        const qs = q.toString();
        navigate('/read/' + b + '/' + c + (qs ? '?' + qs : ''));
        break;
      }
      case 'open-search': clear(); ui.searchReturn = null; navigate('/search'); break;
      case 'select-verse': clear(); navigate('/read/43/3?verse=16&select=1'); break;
      case 'hebrew': clear(); prefs.translation = 'WLC'; save(); navigate('/read/19/23'); break;
      case 'parallel':
        clear();
        if (!(prefs.translation === 'OEB' || prefs.translation === 'KJV')) prefs.translation = 'OEB';
        save();
        ui.parallel = { pair: 'OEB' };
        navigate('/read/19/23');
        break;
      case 'word-sheet': clear(); prefs.translation = 'WLC'; save(); navigate('/read/19/23?word=1'); break;
      case 'demo-reader-error': clear(); ui.demo.readerError = true; navigate('/read/19/23'); break;
      case 'demo-reader-slow': clear(); ensureSampleTranslation(43, 3); save(); ui.demo.slowReader = true; navigate('/read/43/3'); break;
      case 'demo-daily-error': ui.demo.dailyError = true; navigate('/daily'); break;
      case 'demo-search-error': ui.demo.searchError = true; ui.searchReturn = null; navigate('/search?q=love'); break;
      case 'demo-empty': clear(); prefs.translation = 'OEB'; save(); navigate('/read/1/1'); break;
      default: break;
    }
  }

  const panel = document.getElementById('protoPanel');
  const panelToggle = document.getElementById('panelToggle');
  function closePanel() {
    body.classList.remove('panel-open');
    if (panelToggle) { panelToggle.setAttribute('aria-expanded', 'false'); panelToggle.textContent = 'Prototype menu'; }
  }
  if (panelToggle) panelToggle.addEventListener('click', () => {
    const open = body.classList.toggle('panel-open');
    panelToggle.setAttribute('aria-expanded', String(open));
    panelToggle.textContent = open ? 'Close menu' : 'Prototype menu';
  });
  if (panel) {
    panel.addEventListener('click', e => {
      if (e.target.closest('#resetProto')) {
        resetAll();
        closePanel();
        navigate('/splash');
        return;
      }
      const go = e.target.closest('[data-go]');
      if (go) { closePanel(); navigate(go.getAttribute('data-go')); return; }
      const act = e.target.closest('[data-action]');
      if (act) { closePanel(); handlePanelAction(act); }
    });
  }

  // ---------------------------------------------------------------- start
  window.addEventListener('hashchange', renderRoute);
  applyTheme();
  renderRoute();
