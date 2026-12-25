/* Elohim va'ani - HTML prototype: reader.
   Part of the prototype script. The app-*.js files load in order in index.html.
   Screens and flows follow docs/SCREENS.md. All data is sample data. */
'use strict';

  // ---------------------------------------------------------------- reader
  function hebrewTokens(text) {
    const parts = text.split(/([\s\u05be]+)/);
    return parts.map(part => {
      if (!part) return '';
      if (/^[\s\u05be]+$/.test(part)) return part.indexOf('\u05be') >= 0 ? '\u05be' : ' ';
      let suffix = '';
      let word = part;
      if (word.slice(-1) === '\u05c3') { suffix = '\u05c3'; word = word.slice(0, -1); }
      const clean = stripMarks(word);
      const strong = D.tokenStrongs[clean] || '';
      return '<button class="hword" type="button" data-he-word="' + esc(word) + '" data-strong="' + esc(strong) + '" lang="he" aria-label="Study the word ' + esc(clean) + '">' + esc(word) + '</button>' + suffix;
    }).join('');
  }

  function readerScreen(book, chapter, params) {
    const vParam = parseInt(params.get('verse') || '', 10);
    const targetVerse = Number.isFinite(vParam) && vParam > 0 ? vParam : null;
    const resume = params.get('resume') === '1';
    const wantNote = params.get('note') === '1';
    const wantShare = params.get('share') === '1';
    const wantPicker = params.get('picker') === '1';
    const wantWord = params.get('word') === '1';
    const wantSelect = params.get('select') === '1';
    const token = ++ui.readerToken;
    const pendingScroll = ui.pendingScroll;
    ui.pendingScroll = null;
    const last = prefs.lastRead;
    const savedScroll = (last && last.book === book.id && last.chapter === chapter) ? (Number(last.scroll) || 0) : 0;

    let selected = null;
    if (ui.selected && ui.selected.book === book.id && ui.selected.chapter === chapter) selected = ui.selected.verse;
    if ((wantSelect || wantNote) && targetVerse) { selected = targetVerse; ui.selected = { book: book.id, chapter: chapter, verse: targetVerse }; }
    let hlPicker = ui.highlightPicker;
    let mode = ui.parallel ? 'parallel' : 'normal';
    let loaded = false;
    const rtl = !!(TRANS.find(t => t.code === prefs.translation) || {}).rtl;

    const titleBtn = '<button class="appbar-title-btn" type="button" data-picker aria-haspopup="dialog" aria-label="Choose book and chapter: ' + esc(book.name + ' ' + chapter) + '">' + esc(book.name + ' ' + chapter) + ic('chevronDown', 22) + '</button>';
    const codeLabel = ui.parallel ? ('WLC + ' + ui.parallel.pair) : prefs.translation;
    const bar = appbarHtml({
      leading: titleBtn,
      actions: '<button class="iconbtn" type="button" data-open-search aria-label="Search">' + ic('search') + '</button>' +
        '<button class="codebtn" type="button" data-open-menu aria-haspopup="menu" aria-label="Translation menu: ' + esc(codeLabel) + '">' + esc(codeLabel) + '</button>',
    });
    const parallelBar = ui.parallel
      ? '<div class="parallel-bar"><span class="pb-label">Parallel view</span><span class="pb-code">WLC</span><span class="pb-plus">+</span>' +
        '<span class="select-wrap sm"><select id="parallelPair" aria-label="Paired English translation">' +
        ['OEB', 'KJV'].map(c => '<option value="' + c + '"' + (ui.parallel.pair === c ? ' selected' : '') + '>' + c + '</option>').join('') +
        '</select>' + ic('chevronDown', 18) + '</span><span class="spacer"></span>' +
        '<button class="iconbtn" type="button" id="exitParallel" aria-label="Close parallel view">' + ic('close', 20) + '</button></div>'
      : '';

    mount(bar + parallelBar + '<div class="content" id="readerContent"></div><div id="readerBottom" class="docked-bottom"></div>');
    const content = document.getElementById('readerContent');
    const bottom = document.getElementById('readerBottom');

    // app bar actions
    const pickerBtn = root.querySelector('[data-picker]');
    if (pickerBtn) pickerBtn.addEventListener('click', () => openPicker(book, chapter));
    const searchBtn = root.querySelector('[data-open-search]');
    if (searchBtn) searchBtn.addEventListener('click', () => {
      ui.searchReturn = location.hash || '#/read/' + book.id + '/' + chapter;
      navigate('/search');
    });
    const menuBtn = root.querySelector('[data-open-menu]');
    if (menuBtn) menuBtn.addEventListener('click', openTranslationMenu);
    const pairSel = document.getElementById('parallelPair');
    if (pairSel) pairSel.addEventListener('change', () => {
      ui.parallel.pair = pairSel.value;
      ui.pendingScroll = currentScrollFraction();
      renderRoute();
    });
    const exitParallel = document.getElementById('exitParallel');
    if (exitParallel) exitParallel.addEventListener('click', () => {
      ui.parallel = null;
      ui.pendingScroll = currentScrollFraction();
      renderRoute();
    });

    function currentScrollFraction() {
      const c = document.getElementById('readerContent');
      if (!c) return 0;
      const max = c.scrollHeight - c.clientHeight;
      return max > 0 ? c.scrollTop / max : 0;
    }
    function changeTranslation(code) {
      const frac = currentScrollFraction();
      if (code === prefs.translation && !ui.parallel) return;
      ui.parallel = null;
      prefs.translation = code;
      save();
      ui.pendingScroll = frac;
      renderRoute();
    }

    // ---- loading
    startLoad();
    function startLoad() {
      hlPicker = false; ui.highlightPicker = false;
      content.innerHTML = '<div class="state fill" role="status" aria-label="Loading"><div class="spinner"></div></div>';
      bottom.innerHTML = '';
      const slow = ui.demo.slowReader;
      if (slow) ui.demo.slowReader = false;
      later(() => {
        if (token !== ui.readerToken || !document.getElementById('readerContent')) return;
        if (ui.demo.readerError) {
          ui.demo.readerError = false;
          content.innerHTML = '<div class="state fill"><p>Could not load this chapter.</p><button class="btn btn-tonal" type="button" data-retry>Try again</button></div>';
          const btn = content.querySelector('[data-retry]');
          if (btn) btn.addEventListener('click', startLoad);
          return;
        }
        buildChapter();
      }, slow ? 2400 : 220);
    }

    // ---- chapter rendering
    function buildChapter() {
      const key = book.id + ':' + chapter;
      if (ui.parallel) {
        const he = (D.chapters.WLC || {})[key];
        const en = (D.chapters[ui.parallel.pair] || {})[key];
        if (!hasText(he)) { showReaderMessage('No Hebrew text found for this chapter.'); return; }
        renderParallel(he, en);
        return;
      }
      const info = TRANS.find(t => t.code === prefs.translation);
      const data = (D.chapters[prefs.translation] || {})[key];
      if (!hasText(data)) { showReaderMessage('No text found for this chapter in the selected translation.'); return; }
      if (info && info.rtl) renderHebrew(data);
      else renderNormal(data);
    }

    function showReaderMessage(msg) {
      mode = 'normal';
      selected = null;
      ui.selected = null;
      content.innerHTML = '<div class="state fill"><p>' + esc(msg) + '</p></div>';
      loaded = true;
      saveLastRead(book.id, chapter, 0);
      renderBottom();
    }

    function renderNormal(data) {
      mode = 'normal';
      let html = '<div class="verses">';
      for (let v = 1; v < data.length; v++) html += verseHtml(data[v], v);
      html += '</div>';
      content.innerHTML = html;
      loaded = true;
      afterChapterShown();
    }

    function renderHebrew(data) {
      mode = 'hebrew';
      let html = '<div class="verses rtl hebrew">';
      for (let v = 1; v < data.length; v++) {
        const text = data[v];
        if (!text) continue;
        html += '<div class="verse rtl hverse" data-v="' + v + '"><span class="vnum">' + v + '</span><span class="vtext hw" lang="he">' + hebrewTokens(text) + '</span></div>';
      }
      html += '</div>';
      content.innerHTML = html;
      loaded = true;
      afterChapterShown();
    }

    function renderParallel(he, en) {
      mode = 'parallel';
      let html = '<div class="parallel-pairs">';
      for (let v = 1; v < he.length; v++) {
        const htext = he[v];
        const etext = en && en[v] ? en[v] : '';
        if (!htext && !etext) continue;
        html += '<div class="parallel-pair" data-v="' + v + '">' +
          '<div class="parallel-he"><span class="vnum">' + v + '</span><span class="hw" lang="he">' + (htext ? hebrewTokens(htext) : '') + '</span></div>' +
          '<div class="parallel-en"><span class="vnum">' + v + '</span>' + (etext ? '<span class="vtext">' + esc(etext) + '</span>' : '<em class="vmissing"> (not in this translation)</em>') + '</div></div>';
      }
      html += '</div>';
      content.innerHTML = html;
      loaded = true;
      afterChapterShown();
    }

    function verseHtml(text, v) {
      const hl = findHighlight(book.id, chapter, v);
      let cls = 'verse';
      if (hl) cls += ' hl-' + hl.color;
      if (v === targetVerse) cls += ' target tinted';
      if (v === selected) cls += ' selected tinted';
      const marks = [];
      if (findBookmark(book.id, chapter, v)) marks.push('<span title="Bookmarked">' + ic('bookmark', 14, true) + '</span>');
      if (findNote(book.id, chapter, v)) marks.push('<span title="Has a note">' + ic('note', 14) + '</span>');
      let bodyHtml;
      if (text && text.trim()) bodyHtml = '<span class="vnum">' + v + '</span><span class="vtext">' + esc(text) + '</span>';
      else bodyHtml = '<span class="vnum">' + v + '</span><em class="vmissing"> (not in this translation)</em>';
      return '<div class="' + cls + '" data-v="' + v + '" role="button" tabindex="0" aria-pressed="' + (v === selected ? 'true' : 'false') + '">' + bodyHtml +
        (marks.length ? '<span class="vm">' + marks.join('') + '</span>' : '') + '</div>';
    }

    function scrollToVerse(v) {
      const el = content.querySelector('.verse[data-v="' + v + '"]');
      if (!el) return;
      const cRect = content.getBoundingClientRect();
      const vRect = el.getBoundingClientRect();
      const top = content.scrollTop + (vRect.top - cRect.top) - content.clientHeight * 0.2;
      content.scrollTop = Math.max(0, top);
    }

    function afterChapterShown() {
      const maxScroll = () => Math.max(0, content.scrollHeight - content.clientHeight);
      renderBottom();
      requestAnimationFrame(() => {
        if (!document.getElementById('readerContent')) return;
        if (pendingScroll != null) content.scrollTop = pendingScroll * maxScroll();
        else if (targetVerse) scrollToVerse(targetVerse);
        else if (resume) content.scrollTop = savedScroll * maxScroll();
        saveLastRead(book.id, chapter, maxScroll() > 0 ? content.scrollTop / maxScroll() : 0);
      });
      maybeOpenRequested();
    }

    function maybeOpenRequested() {
      if (wantNote && targetVerse) {
        openNoteSheet(book.id, chapter, targetVerse, { focus: true, onClose: () => { refreshVerse(targetVerse); renderBottom(); } });
      } else if (wantShare && targetVerse) {
        openShareSheet(book.id, chapter, targetVerse);
      } else if (wantPicker) {
        openPicker(book, chapter);
      } else if (wantWord) {
        const w = content.querySelector('.hword');
        if (w) w.click();
      }
   }

    // ---- selection and verse updates
    function toggleSelect(v) {
      selected = (selected === v) ? null : v;
      ui.selected = selected ? { book: book.id, chapter: chapter, verse: selected } : null;
      hlPicker = false; ui.highlightPicker = false;
      applySelection();
    }
    function applySelection() {
      content.querySelectorAll('.verse').forEach(el => {
        const v = +el.dataset.v;
        el.classList.toggle('selected', v === selected);
        el.classList.toggle('tinted', v === selected || v === targetVerse);
        el.setAttribute('aria-pressed', v === selected ? 'true' : 'false');
      });
      renderBottom();
    }
    function refreshVerse(v) {
      const el = content.querySelector('.verse[data-v="' + v + '"]');
      if (!el) return;
      const hl = findHighlight(book.id, chapter, v);
      el.classList.remove('hl-yellow', 'hl-green', 'hl-blue', 'hl-pink');
      if (hl) el.classList.add('hl-' + hl.color);
      const old = el.querySelector('.vm');
      if (old) old.remove();
      const marks = [];
      if (findBookmark(book.id, chapter, v)) marks.push('<span title="Bookmarked">' + ic('bookmark', 14, true) + '</span>');
      if (findNote(book.id, chapter, v)) marks.push('<span title="Has a note">' + ic('note', 14) + '</span>');
      if (marks.length) {
        const span = document.createElement('span');
        span.className = 'vm';
        span.innerHTML = marks.join('');
        el.appendChild(span);
      }
    }

    // ---- bottom bar
    function renderBottom() {
      const mirror = mode === 'hebrew' || mode === 'parallel';
      const prev = chapterStep(book, chapter, -1);
      const next = chapterStep(book, chapter, +1);
      const chevL = ic('chevronLeft', 22), chevR = ic('chevronRight', 22);
      const prevInner = mirror ? '<span>Previous</span>' + chevR : chevL + '<span>Previous</span>';
      const nextInner = mirror ? chevL + '<span>Next</span>' : '<span>Next</span>' + chevR;
      const prevBtn = '<button class="bar-btn" type="button" data-step="-1"' + (prev ? '' : ' disabled') + '>' + prevInner + '</button>';
      const nextBtn = '<button class="bar-btn" type="button" data-step="1"' + (next ? '' : ' disabled') + '>' + nextInner + '</button>';
      const navBar = '<div class="reader-bar">' + (mirror ? nextBtn + prevBtn : prevBtn + nextBtn) + '</div>';

      if (mode === 'normal' && selected != null) {
        const hl = findHighlight(book.id, chapter, selected);
        const hlColor = hl ? hl.color : null;
        const bm = !!findBookmark(book.id, chapter, selected);
        const nt = !!findNote(book.id, chapter, selected);
        let sw = '';
        if (hlPicker) {
          sw = '<div class="swatches" role="group" aria-label="Highlight color">' + HL_COLORS.map(c =>
            '<button class="swatch" type="button" data-color="' + c.key + '" aria-label="' + c.label + (hlColor === c.key ? ' (applied, tap to remove)' : '') + '" aria-pressed="' + (hlColor === c.key) + '"><i class="hl-' + c.key + '">' + (hlColor === c.key ? ic('check', 18) : '') + '</i></button>'
          ).join('') + '</div>';
        }
        bottom.innerHTML = '<div class="actionbar">' + sw + '<div class="actionbar-main"><div class="action-scroll">' +
          '<button class="action-btn' + (bm ? ' on' : '') + '" type="button" data-act="bookmark" aria-pressed="' + bm + '">' + ic('bookmark', 22, bm) + '<span>Bookmark</span></button>' +
          '<button class="action-btn' + (hlPicker ? ' on' : '') + '" type="button" data-act="highlight" aria-expanded="' + hlPicker + '">' + ic('highlight', 22) + '<span>Highlight</span></button>' +
          '<button class="action-btn' + (nt ? ' on' : '') + '" type="button" data-act="note">' + ic('note', 22) + '<span>Note</span></button>' +
          '<button class="action-btn" type="button" data-act="copy">' + ic('copy', 22) + '<span>Copy</span></button>' +
          '<button class="action-btn" type="button" data-act="share">' + ic('share', 22) + '<span>Share</span></button>' +
          '</div><button class="iconbtn action-close" type="button" data-act="close" aria-label="Close verse actions">' + ic('close') + '</button></div></div>';
      } else {
        bottom.innerHTML = navBar;
      }
    }

    function verseCopyText(v) {
      const trans = prefs.translation;
      const text = verseText(book.id, chapter, v, trans) || '';
      return text + '\n\u2014 ' + book.name + ' ' + chapter + ':' + v + ' (' + trans + ')';
    }

    function handleAction(act) {
      if (selected == null) return;
      const v = selected;
      if (act === 'close') {
        selected = null; ui.selected = null; hlPicker = false; ui.highlightPicker = false;
        applySelection();
        return;
      }
      if (act === 'highlight') { hlPicker = !hlPicker; ui.highlightPicker = hlPicker; renderBottom(); return; }
      if (act === 'bookmark') { toggleBookmark(book.id, chapter, v); refreshVerse(v); renderBottom(); return; }
      if (act === 'note') {
        openNoteSheet(book.id, chapter, v, { focus: true, onClose: () => { refreshVerse(v); renderBottom(); } });
        return;
      }
      if (act === 'copy') { copyText(verseCopyText(v), 'Copied'); return; }
      if (act === 'share') { openShareSheet(book.id, chapter, v); return; }
    }

    function applyHighlightColor(color) {
      if (selected == null) return;
      const v = selected;
      const ex = findHighlight(book.id, chapter, v);
      if (ex && ex.color === color) removeHighlight(book.id, chapter, v);
      else setHighlight(book.id, chapter, v, color);
      refreshVerse(v);
      renderBottom();
    }

    function goChapter(dir) {
      const step = chapterStep(book, chapter, dir);
      if (!step) return;
      ui.selected = null; ui.highlightPicker = false; ui.pendingScroll = null;
      navigate('/read/' + step.book.id + '/' + step.chapter);
    }

    // ---- events on the content and bottom bar (bound once per screen)
    content.addEventListener('click', e => {
      const word = e.target.closest('.hword');
      if (word) {
        const verseEl = word.closest('[data-v]');
        openWordSheet(word.dataset.heWord, word.dataset.strong, { b: book.id, c: chapter, v: verseEl ? +verseEl.dataset.v : null });
        return;
      }
      if (mode !== 'normal') return;
      const verse = e.target.closest('.verse');
      if (!verse || !content.contains(verse)) return;
      toggleSelect(+verse.dataset.v);
    });
    content.addEventListener('keydown', e => {
      if (e.key !== 'Enter' && e.key !== ' ') return;
      if (mode !== 'normal') return;
      const verse = e.target.closest('.verse');
      if (!verse || e.target !== verse) return;
      e.preventDefault();
      toggleSelect(+verse.dataset.v);
    });
    bottom.addEventListener('click', e => {
      const step = e.target.closest('[data-step]');
      if (step) { if (!step.disabled) goChapter(+step.dataset.step); return; }
      const act = e.target.closest('[data-act]');
      if (act) { handleAction(act.dataset.act); return; }
      const sw = e.target.closest('[data-color]');
      if (sw) { applyHighlightColor(sw.dataset.color); return; }
    });

    let scrollTimer = null;
    content.addEventListener('scroll', () => {
      if (!loaded) return;
      if (scrollTimer) clearTimeout(scrollTimer);
      scrollTimer = setTimeout(() => {
        if (!document.getElementById('readerContent')) return;
        const max = content.scrollHeight - content.clientHeight;
        saveLastRead(book.id, chapter, max > 0 ? content.scrollTop / max : 0);
      }, 400);
    }, { passive: true });
    ui.cleanup.push(() => { if (scrollTimer) clearTimeout(scrollTimer); });

    // swipe left/right with touch to change chapter
    let touchStart = null;
    content.addEventListener('touchstart', e => {
      if (!loaded || e.touches.length !== 1) { touchStart = null; return; }
      const t = e.touches[0];
      touchStart = { x: t.clientX, y: t.clientY, time: Date.now() };
    }, { passive: true });
    content.addEventListener('touchend', e => {
      if (!touchStart || !loaded || e.changedTouches.length !== 1) { touchStart = null; return; }
      const t = e.changedTouches[0];
      const dx = t.clientX - touchStart.x;
      const dy = t.clientY - touchStart.y;
      const dt = Math.max(1, Date.now() - touchStart.time);
      touchStart = null;
      if (Math.abs(dx) < 60 || Math.abs(dx) < Math.abs(dy) * 1.5 || Math.abs(dx) / dt < 0.3) return;
      const isRtlMode = mode === 'hebrew' || mode === 'parallel' || rtl;
      const forward = isRtlMode ? dx > 0 : dx < 0;
      goChapter(forward ? 1 : -1);
    }, { passive: true });
  }
