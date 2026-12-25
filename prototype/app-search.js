/* Elohim va'ani - HTML prototype: search.
   Part of the prototype script. The app-*.js files load in order in index.html.
   Screens and flows follow docs/SCREENS.md. All data is sample data. */
'use strict';

  // ---------------------------------------------------------------- search (MVP 2 preview)
  function findBookByName(name) {
    const n = String(name || '').toLowerCase().replace(/\s+/g, ' ').trim();
    if (BOOK_BY_NAME.has(n)) return BOOK_BY_NAME.get(n);
    const key = n.replace(/\./g, '').replace(/\s+/g, '');
    const ab = ABBR[key];
    if (ab) return BOOK_BY_NAME.get(ab.toLowerCase());
    return null;
  }
  function parseReference(q) {
    const m = String(q || '').trim().match(/^(.+?)\s+(\d+)(?:\s*:\s*(\d+))?$/);
    if (!m) return null;
    const book = findBookByName(m[1]);
    if (!book) return null;
    const chapter = parseInt(m[2], 10);
    if (!Number.isInteger(chapter) || chapter < 1 || chapter > book.chapters) return null;
    const verse = m[3] ? parseInt(m[3], 10) : null;
    if (verse !== null && (!Number.isInteger(verse) || verse < 1)) return null;
    return { book: book.id, chapter: chapter, verse: verse };
  }
  function validScope(v) {
    if (v === 'all' || v === 'ot' || v === 'nt') return v;
    const m = /^book:(\d+)$/.exec(v || '');
    if (m && BOOK_BY_ID.get(+m[1])) return 'book:' + m[1];
    return 'all';
  }
  function scopeMatches(scope, bookId) {
    if (scope === 'ot') return bookId <= 39;
    if (scope === 'nt') return bookId >= 40;
    const m = /^book:(\d+)$/.exec(scope || '');
    if (m) return bookId === +m[1];
    return true;
  }
  function scopeOptions(scope) {
    let html = '<option value="all"' + (scope === 'all' ? ' selected' : '') + '>All</option>' +
      '<option value="ot"' + (scope === 'ot' ? ' selected' : '') + '>Old Testament</option>' +
      '<option value="nt"' + (scope === 'nt' ? ' selected' : '') + '>New Testament</option><optgroup label="One book">';
    BOOKS.forEach(b => {
      const v = 'book:' + b.id;
      html += '<option value="' + v + '"' + (scope === v ? ' selected' : '') + '>' + esc(b.name) + '</option>';
    });
    return html + '</optgroup>';
  }
  function transSelectOptions() {
    return TRANS.map(t => '<option value="' + t.code + '"' + (prefs.translation === t.code ? ' selected' : '') + '>' + t.code + (t.preview ? ' (preview)' : '') + '</option>').join('');
  }
  function tokenizeQuery(q) {
    let s = String(q || '').trim();
    if (s.length >= 2 && s.charAt(0) === '"' && s.charAt(s.length - 1) === '"') s = s.slice(1, -1).trim();
    return s.split(/\s+/).map(t => t.replace(/^"+|"+$/g, '')).filter(Boolean);
  }
  function snippetHtml(text, terms) {
    const chars = Array.from(text);
    const norm = normStr(text);
    const ranges = [];
    let first = -1;
    terms.forEach(term => {
      const t = normStr(term);
      if (!t) return;
      let from = 0, idx;
      while ((idx = norm.indexOf(t, from)) !== -1) {
        ranges.push([idx, idx + t.length]);
        if (first === -1 || idx < first) first = idx;
        from = idx + t.length;
      }
    });
    if (!ranges.length) return esc(truncate(text, 180));
    const total = chars.length;
    const maxLen = 180;
    let start = 0;
    if (total > maxLen) start = Math.max(0, Math.min(first - 40, total - maxLen));
    const end = Math.min(total, start + maxLen);
    const clipped = ranges.map(r => [Math.max(r[0], start), Math.min(r[1], end)]).filter(r => r[1] > r[0]).sort((a, b) => a[0] - b[0]);
    const merged = [];
    clipped.forEach(r => {
      const lastRun = merged[merged.length - 1];
      if (lastRun && r[0] <= lastRun[1]) lastRun[1] = Math.max(lastRun[1], r[1]);
      else merged.push([r[0], r[1]]);
    });
    let out = '';
    let pos = start;
    merged.forEach(r => {
      out += esc(chars.slice(pos, r[0]).join('')) + '<mark>' + esc(chars.slice(r[0], r[1]).join('')) + '</mark>';
      pos = r[1];
    });
    out += esc(chars.slice(pos, end).join(''));
    return (start > 0 ? '\u2026 ' : '') + out + (end < total ? ' \u2026' : '');
  }
  function searchStartHtml() {
    return '<div class="state fill"><div class="state-icon">' + ic('search', 40) + '</div>' +
      '<p>Search for a word or phrase</p>' +
      '<p class="state-sub">Sample text only: Psalms 23 and 119, Matthew 11, John 3, Romans 8, Philippians 4, and more in KJV.</p></div>';
  }
  function searchErrorHtml() {
    return '<div class="state fill"><p>Could not search. Try again.</p><button class="btn btn-tonal" type="button" data-retry>Try again</button></div>';
  }

  function searchScreen(params) {
    const initialQ = params.get('q') || '';
    const state = { q: initialQ, scope: validScope(params.get('scope')), token: 0, timer: null };
    const back = '<button class="iconbtn" type="button" id="searchBack" aria-label="Back">' + ic('arrowLeft') + '</button><h1 class="appbar-title">Search</h1>';
    const html = appbarHtml({ leading: back, chip: 'MVP 2 preview' }) +
      '<div class="content" id="searchContent">' +
      '<div class="search-wrap"><div class="search-field">' + ic('search', 22) +
      '<input id="searchInput" type="search" placeholder="Search for a word or phrase" aria-label="Search the Bible" autocomplete="off" spellcheck="false" enterkeyhint="search" value="' + esc(initialQ) + '">' +
      '<button class="iconbtn" type="button" id="searchClear" aria-label="Clear search"' + (initialQ ? '' : ' hidden') + '>' + ic('close', 20) + '</button></div></div>' +
      '<div class="filters">' +
      '<span class="select-wrap"><select id="scopeSelect" aria-label="Search scope">' + scopeOptions(state.scope) + '</select>' + ic('chevronDown', 20) + '</span>' +
      '<span class="select-wrap"><select id="transSelect" aria-label="Translation">' + transSelectOptions() + '</select>' + ic('chevronDown', 20) + '</span>' +
      '</div>' +
      '<div id="searchResults" class="search-results" aria-live="polite"></div>' +
      '</div>';
    mount(html);
    const input = document.getElementById('searchInput');
    const clearBtn = document.getElementById('searchClear');
    const scopeSel = document.getElementById('scopeSelect');
    const transSel = document.getElementById('transSelect');
    const resultsEl = document.getElementById('searchResults');

    document.getElementById('searchBack').addEventListener('click', () => {
      if (ui.searchReturn) {
        const target = ui.searchReturn.replace(/^#/, '');
        ui.searchReturn = null;
        navigate(target);
      } else if (history.length > 1) {
        history.back();
      } else {
        navigate(readerTarget());
      }
    });

    function syncHash() {
      const qs = new URLSearchParams();
      if (state.q) qs.set('q', state.q);
      if (state.scope !== 'all') qs.set('scope', state.scope);
      const str = qs.toString();
      try { history.replaceState(null, '', '#/search' + (str ? '?' + str : '')); } catch (e) { /* ignore */ }
    }
    function bindResultClicks(container) {
      container.querySelectorAll('.goto').forEach(btn => btn.addEventListener('click', () => {
        const b = +btn.dataset.gotoBook, c = +btn.dataset.gotoChapter;
        const v = btn.dataset.gotoVerse ? +btn.dataset.gotoVerse : null;
        navigate('/read/' + b + '/' + c + (v ? '?verse=' + v : ''));
      }));
      container.querySelectorAll('.result').forEach(btn => btn.addEventListener('click', () => {
        navigate('/read/' + (+btn.dataset.resBook) + '/' + (+btn.dataset.resChapter) + '?verse=' + (+btn.dataset.resVerse));
      }));
    }
    function renderResults() {
      if (!document.getElementById('searchResults')) return;
      const q = state.q.trim();
      if (!q) { resultsEl.innerHTML = searchStartHtml(); return; }
      const ref = parseReference(q);
      let html = '';
      if (ref) {
        const bk = BOOK_BY_ID.get(ref.book);
        const label = bk.name + ' ' + ref.chapter + (ref.verse ? ':' + ref.verse : '');
        html += '<button class="goto" type="button" data-goto-book="' + ref.book + '" data-goto-chapter="' + ref.chapter + '"' + (ref.verse ? ' data-goto-verse="' + ref.verse + '"' : '') + '>' +
          ic('book', 22) + '<span><span>Go to ' + esc(label) + '</span><small>Open the chapter' + (ref.verse ? ' with this verse highlighted' : '') + '</small></span></button>';
      }
      const terms = tokenizeQuery(q);
      const matches = [];
      const chapMap = D.chapters[prefs.translation] || {};
      BOOKS.forEach(b => {
        if (!scopeMatches(state.scope, b.id)) return;
        for (let c = 1; c <= b.chapters; c++) {
          const arr = chapMap[b.id + ':' + c];
          if (!arr) continue;
          for (let v = 1; v < arr.length; v++) {
            const text = arr[v];
            if (!text) continue;
            const nt = normStr(text);
            if (terms.every(t => nt.indexOf(normStr(t)) >= 0)) matches.push({ b: b.id, c: c, v: v, text: text });
          }
        }
      });
      const max = 80;
      if (!ref && !matches.length) {
        resultsEl.innerHTML = '<div class="state"><div class="state-icon">' + ic('search', 40) + '</div><p>No verses found for "' + esc(q) + '".</p></div>';
        return;
      }
      if (matches.length) {
        html += '<div class="search-meta">' + matches.length + ' ' + (matches.length === 1 ? 'verse' : 'verses') + (matches.length > max ? ' (first ' + max + ')' : '') + '</div>';
        matches.slice(0, max).forEach(m => {
          const refLabel = BOOK_BY_ID.get(m.b).name + ' ' + m.c + ':' + m.v;
          html += '<button class="result" type="button" data-res-book="' + m.b + '" data-res-chapter="' + m.c + '" data-res-verse="' + m.v + '">' +
            '<div class="result-ref">' + esc(refLabel) + '</div><div class="result-snip">' + snippetHtml(m.text, terms) + '</div></button>';
        });
      }
      resultsEl.innerHTML = html;
      bindResultClicks(resultsEl);
    }
    function runSearch() {
      const token = ++state.token;
      if (!document.getElementById('searchResults')) return;
      const q = state.q.trim();
      if (!q) { resultsEl.innerHTML = searchStartHtml(); return; }
      if (ui.demo.searchError) {
        ui.demo.searchError = false;
        resultsEl.innerHTML = searchErrorHtml();
        const retry = resultsEl.querySelector('[data-retry]');
        if (retry) retry.addEventListener('click', runSearch);
        return;
      }
      resultsEl.innerHTML = '<div class="state fill" role="status" aria-label="Searching"><div class="spinner"></div></div>';
      later(() => {
        if (token !== state.token) return;
        renderResults();
      }, 200);
    }
    function scheduleSearch(immediate) {
      if (state.timer) { clearTimeout(state.timer); state.timer = null; }
      if (!state.q.trim()) { state.token++; renderResults(); return; }
      if (immediate) { runSearch(); return; }
      state.timer = setTimeout(() => { state.timer = null; runSearch(); }, 250);
      ui.cleanup.push(() => { if (state.timer) clearTimeout(state.timer); });
    }

    input.addEventListener('input', () => {
      state.q = input.value;
      clearBtn.hidden = !state.q;
      syncHash();
      scheduleSearch(false);
    });
    input.addEventListener('keydown', e => {
      if (e.key !== 'Enter') return;
      e.preventDefault();
      if (state.timer) { clearTimeout(state.timer); state.timer = null; }
      syncHash();
      runSearch();
    });
    clearBtn.addEventListener('click', () => {
      input.value = '';
      state.q = '';
      clearBtn.hidden = true;
      if (state.timer) { clearTimeout(state.timer); state.timer = null; }
      state.token++;
      syncHash();
      renderResults();
      input.focus();
    });
    scopeSel.addEventListener('change', () => { state.scope = scopeSel.value; syncHash(); runSearch(); });
    transSel.addEventListener('change', () => { prefs.translation = transSel.value; save(); runSearch(); });

    if (initialQ.trim()) runSearch(); else renderResults();
  }
