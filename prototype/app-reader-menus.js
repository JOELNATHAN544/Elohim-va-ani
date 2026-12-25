/* Elohim va'ani - HTML prototype: translation menu, book and chapter picker.
   Part of the prototype script. The app-*.js files load in order in index.html.
   Screens and flows follow docs/SCREENS.md. All data is sample data. */
'use strict';

  // ---------------------------------------------------------------- translation menu
  function openTranslationMenu() {
    const host = overlayRoot();
    if (!host || ui.overlays.length) return;
    const scrim = document.createElement('div');
    scrim.className = 'menu-scrim';
    const current = ui.parallel ? null : prefs.translation;
    let items = '';
    TRANS.forEach(t => {
      const active = current === t.code;
      const sub = t.preview ? (t.preview + (t.sampleNote ? ' \u00b7 ' + t.sampleNote : '')) : '';
      items += '<button class="menu-item" type="button" role="menuitemradio" aria-checked="' + active + '" data-tcode="' + t.code + '">' +
        '<span class="mi-main"><span class="mi-code">' + t.code + ' <em>\u00b7 ' + esc(t.name) + '</em></span>' + (sub ? '<span class="mi-sub">' + esc(sub) + '</span>' : '') + '</span>' +
        (active ? '<span class="mi-check">' + ic('check', 20) + '</span>' : '') + '</button>';
    });
    items += '<div class="menu-sep"></div>' +
      '<button class="menu-item" type="button" role="menuitemcheckbox" aria-checked="' + (!!ui.parallel) + '" data-parallel="1">' +
      '<span class="mi-main"><span class="mi-code">Parallel view</span><span class="mi-sub">Hebrew (WLC) and English, verse by verse</span></span>' +
      (ui.parallel ? '<span class="mi-check">' + ic('check', 20) + '</span>' : '') + '</button>';
    scrim.innerHTML = '<div class="menu" role="menu" aria-label="Translation and view">' + items + '</div>';
    host.appendChild(scrim);
    let closed = false;
    const record = { el: scrim, close: close };
    function close() {
      if (closed) return;
      closed = true;
      if (scrim.parentNode) scrim.remove();
      const i = ui.overlays.indexOf(record);
      if (i >= 0) ui.overlays.splice(i, 1);
    }
    ui.overlays.push(record);
    scrim.addEventListener('pointerdown', e => { if (e.target === scrim) close(); });
    scrim.querySelectorAll('[data-tcode]').forEach(b => b.addEventListener('click', () => {
      close();
      const frac = currentScrollFractionSafe();
      if (b.dataset.tcode === prefs.translation && !ui.parallel) return;
      ui.parallel = null;
      prefs.translation = b.dataset.tcode;
      save();
      ui.pendingScroll = frac;
      renderRoute();
    }));
    const par = scrim.querySelector('[data-parallel]');
    if (par) par.addEventListener('click', () => {
      close();
      ui.pendingScroll = currentScrollFractionSafe();
      if (ui.parallel) ui.parallel = null;
      else {
        const pair = (prefs.translation === 'OEB' || prefs.translation === 'KJV') ? prefs.translation : 'OEB';
        ui.parallel = { pair: pair };
      }
      renderRoute();
    });
  }
  function currentScrollFractionSafe() {
    const c = document.getElementById('readerContent');
    if (!c) return 0;
    const max = c.scrollHeight - c.clientHeight;
    return max > 0 ? c.scrollTop / max : 0;
  }

  // ---------------------------------------------------------------- book and chapter picker
  function openPicker(book, chapter) {
    const host = overlayRoot();
    if (!host || host.querySelector('.scrim')) return;
    const ctl = openSheet('<div class="sheet-grab"></div><div class="picker-body" id="pickerBody"></div>', { className: 'picker', label: 'Choose book and chapter' });
    const bodyEl = ctl.sheet.querySelector('#pickerBody');
    let selectedBook = book;

    function bookRow(b) {
      const cur = b.id === book.id ? ' current' : '';
      return '<button class="book-row' + cur + '" type="button" data-book="' + b.id + '">' +
        '<span class="book-name">' + esc(b.name) + '</span>' +
        '<span class="book-ch">' + b.chapters + ' ' + (b.chapters === 1 ? 'chapter' : 'chapters') + '</span></button>';
    }
    function renderBooks() {
      const ot = BOOKS.filter(b => b.id <= 39);
      const nt = BOOKS.filter(b => b.id > 39);
      bodyEl.innerHTML = '<div class="picker-head"><h2 class="sheet-title">Books</h2>' +
        '<button class="iconbtn" type="button" data-close aria-label="Close">' + ic('close') + '</button></div>' +
        '<div class="picker-list">' +
        '<h3 class="group-title">Old Testament <span>' + ot.length + ' books</span></h3>' + ot.map(bookRow).join('') +
        '<h3 class="group-title">New Testament <span>' + nt.length + ' books</span></h3>' + nt.map(bookRow).join('') +
        '</div>';
      bodyEl.scrollTop = 0;
    }
    function renderChapters(b) {
      selectedBook = b;
      let btns = '';
      for (let n = 1; n <= b.chapters; n++) {
        btns += '<button class="chapbtn' + (b.id === book.id && n === chapter ? ' current' : '') + '" type="button" data-chapter="' + n + '" aria-label="Chapter ' + n + '">' + n + '</button>';
      }
      bodyEl.innerHTML = '<div class="picker-head2">' +
        '<button class="picker-back" type="button" data-allbooks>' + ic('arrowLeft', 20) + '<span>All books</span></button>' +
        '<button class="iconbtn" type="button" data-close aria-label="Close">' + ic('close') + '</button></div>' +
        '<div class="chapter-head"><h2>' + esc(b.name) + '</h2><span>' + b.chapters + ' ' + (b.chapters === 1 ? 'chapter' : 'chapters') + '</span></div>' +
        '<div class="chapter-grid">' + btns + '</div>';
      bodyEl.scrollTop = 0;
    }
    bodyEl.addEventListener('click', e => {
      if (e.target.closest('[data-close]')) { ctl.close(); return; }
      if (e.target.closest('[data-allbooks]')) { renderBooks(); return; }
      const bk = e.target.closest('[data-book]');
      if (bk) { const b = BOOK_BY_ID.get(+bk.dataset.book); if (b) renderChapters(b); return; }
      const ch = e.target.closest('[data-chapter]');
      if (ch) {
        ui.selected = null; ui.pendingScroll = null;
        ctl.close(true);
        navigate('/read/' + selectedBook.id + '/' + (+ch.dataset.chapter));
      }
    });
    renderBooks();
  }
