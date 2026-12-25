/* Elohim va'ani - HTML prototype: saved tab.
   Part of the prototype script. The app-*.js files load in order in index.html.
   Screens and flows follow docs/SCREENS.md. All data is sample data. */
'use strict';

  // ---------------------------------------------------------------- saved tab (MVP 2 preview)
  function savedScreen(params) {
    const tabParam = params.get('tab');
    const tab = ['bookmarks', 'highlights', 'notes'].indexOf(tabParam) >= 0 ? tabParam : 'bookmarks';
    ui.notesQuery = '';
    const tabs = '<div class="tabs" role="tablist" aria-label="Saved items">' +
      [['bookmarks', 'Bookmarks'], ['highlights', 'Highlights'], ['notes', 'Notes']].map(t =>
        '<button class="tab" type="button" role="tab" id="tab-' + t[0] + '" aria-selected="' + (tab === t[0]) + '" data-tab="' + t[0] + '">' + t[1] + '</button>'
      ).join('') + '</div>';
    mount(appbarHtml({ title: 'Saved', chip: 'MVP 2 preview' }) + tabs + '<div class="content" id="savedContent"></div>', { nav: 'saved' });
    const contentEl = document.getElementById('savedContent');
    root.querySelectorAll('[data-tab]').forEach(b => b.addEventListener('click', () => {
      if (b.dataset.tab !== tab) navigate('/saved?tab=' + b.dataset.tab);
    }));

    function savedRowHtml(kind, item) {
      const refLabel = verseRef(item.book, item.chapter, item.verse);
      const snippet = verseTextAny(item.book, item.chapter, item.verse);
      let inner;
      if (kind === 'bookmarks') {
        inner = '<span class="sr-top"><span class="sr-ref">' + esc(refLabel) + '</span>' +
          (item.label ? '<span class="label-chip">' + esc(item.label) + '</span>' : '') + '</span>' +
          '<span class="sr-snippet">' + esc(snippet || '(not in this translation)') + '</span>';
      } else if (kind === 'highlights') {
        inner = '<span class="sr-top"><span class="hl-dot hl-' + esc(item.color) + '"></span><span class="sr-ref">' + esc(refLabel) + '</span></span>' +
          '<span class="sr-snippet">' + esc(snippet || '(not in this translation)') + '</span>';
      } else {
        inner = '<span class="sr-top"><span class="sr-ref">' + esc(refLabel) + '</span></span>' +
          '<span class="sr-note">' + esc(truncate(item.text, 150)) + '</span>' +
          '<span class="sr-snippet">' + esc(snippet || '(not in this translation)') + '</span>';
      }
      const noun = kind === 'notes' ? 'note' : kind === 'bookmarks' ? 'bookmark' : 'highlight';
      return '<div class="saved-row" data-kind="' + kind + '" data-id="' + esc(item.id) + '">' +
        '<button class="saved-main" type="button" data-open>' + inner + '</button>' +
        '<button class="iconbtn delete-btn" type="button" data-delete aria-label="Delete ' + noun + ' for ' + esc(refLabel) + '">' + ic('trash', 20) + '</button></div>';
    }

    function deleteItem(kind, id) {
      const arr = user[kind];
      const idx = arr.findIndex(x => x.id === id);
      if (idx < 0) return;
      const item = arr.splice(idx, 1)[0];
      save();
      renderList();
      const noun = kind === 'bookmarks' ? 'Bookmark' : kind === 'highlights' ? 'Highlight' : 'Note';
      showSnackbar(noun + ' deleted', {
        action: 'Undo', duration: 5000,
        onAction: () => {
          if (!user[kind].some(x => x.id === id)) {
            const at = Math.min(idx, user[kind].length);
            user[kind].splice(at, 0, item);
            save();
          }
          renderList();
        },
      });
    }

    function renderList() {
      const listEl = document.getElementById('savedList');
      if (!listEl) return;
      if (tab === 'bookmarks') {
        const items = user.bookmarks.slice();
        if (ui.savedSort === 'recent') items.sort((a, b) => (b.addedAt || 0) - (a.addedAt || 0));
        else items.sort((a, b) => a.book - b.book || a.chapter - b.chapter || a.verse - b.verse);
        const tools = '<div class="saved-tools"><button class="sort-btn" type="button" id="sortToggle" aria-label="Change bookmark sort order">' + ic('sort', 18) +
          '<span>Sort: ' + (ui.savedSort === 'recent' ? 'recent first' : 'canon order') + '</span></button></div>';
        const rows = items.length ? items.map(it => savedRowHtml('bookmarks', it)).join('') : '<div class="state"><p>No bookmarks yet. Select a verse and tap Bookmark.</p></div>';
        listEl.innerHTML = tools + rows;
      } else if (tab === 'highlights') {
        const items = user.highlights.slice().sort((a, b) => a.book - b.book || a.chapter - b.chapter || a.verse - b.verse || (a.addedAt || 0) - (b.addedAt || 0));
        listEl.innerHTML = items.length ? items.map(it => savedRowHtml('highlights', it)).join('') : '<div class="state"><p>No highlights yet. Select a verse and tap Highlight.</p></div>';
      } else {
        const q = ui.notesQuery.trim().toLowerCase();
        let items = user.notes.slice().sort((a, b) => (b.updatedAt || 0) - (a.updatedAt || 0));
        if (q) items = items.filter(n => String(n.text || '').toLowerCase().indexOf(q) >= 0);
        let empty = '';
        if (!user.notes.length) empty = '<div class="state"><p>No notes yet. Select a verse and tap Note.</p></div>';
        else if (!items.length) empty = '<div class="state"><p>No notes match "' + esc(ui.notesQuery.trim()) + '".</p></div>';
        listEl.innerHTML = items.length ? items.map(it => savedRowHtml('notes', it)).join('') : empty;
      }
      bindList(listEl);
    }

    function bindList(listEl) {
      const sortBtn = listEl.querySelector('#sortToggle');
      if (sortBtn) sortBtn.addEventListener('click', () => {
        ui.savedSort = ui.savedSort === 'canon' ? 'recent' : 'canon';
        renderList();
      });
      listEl.querySelectorAll('.saved-row').forEach(row => {
        const kind = row.dataset.kind;
        const id = row.dataset.id;
        const item = (user[kind] || []).find(x => x.id === id);
        if (!item) return;
        row.querySelector('[data-open]').addEventListener('click', () => {
          if (row.dataset.dragged === '1') return;
          navigate('/read/' + item.book + '/' + item.chapter + '?verse=' + item.verse + (kind === 'notes' ? '&note=1' : ''));
        });
        row.querySelector('[data-delete]').addEventListener('click', () => deleteItem(kind, id));
        // swipe left to delete
        let start = null, dx = 0, dragging = false;
        row.addEventListener('pointerdown', e => {
          if (e.pointerType === 'mouse' && e.button !== 0) return;
          if (e.target.closest('[data-delete]')) return;
          start = { x: e.clientX, y: e.clientY, id: e.pointerId };
          dx = 0; dragging = false;
        });
        row.addEventListener('pointermove', e => {
          if (!start) return;
          const ddx = e.clientX - start.x, ddy = e.clientY - start.y;
          if (!dragging) {
            if (Math.abs(ddx) > 10 && Math.abs(ddx) > Math.abs(ddy) * 1.3) {
              dragging = true;
              try { row.setPointerCapture(start.id); } catch (err) { /* ignore */ }
            } else if (Math.abs(ddy) > 10) { start = null; return; }
          }
          if (dragging) {
            dx = Math.min(0, Math.max(-110, ddx));
            row.style.transform = 'translateX(' + dx + 'px)';
            row.dataset.dragged = '1';
            setTimeout(() => { delete row.dataset.dragged; }, 90);
          }
        });
        const end = () => {
          if (!start) return;
          start = null;
          row.style.transform = '';
          if (dragging && dx <= -72) { dragging = false; dx = 0; deleteItem(kind, id); return; }
          dragging = false; dx = 0;
        };
        row.addEventListener('pointerup', end);
        row.addEventListener('pointercancel', end);
      });
    }

    if (tab === 'notes') {
      contentEl.innerHTML = '<div class="search-wrap" style="padding-top:8px"><div class="search-field">' + ic('search', 22) +
        '<input id="noteSearch" type="search" placeholder="Search notes" aria-label="Search notes" value="' + esc(ui.notesQuery) + '">' +
        '<button class="iconbtn" type="button" id="noteSearchClear" aria-label="Clear note search"' + (ui.notesQuery ? '' : ' hidden') + '>' + ic('close', 20) + '</button></div></div>' +
        '<div class="saved-list" id="savedList"></div>';
      const inp = document.getElementById('noteSearch');
      const clearBtn = document.getElementById('noteSearchClear');
      const apply = () => {
        ui.notesQuery = inp.value;
        clearBtn.hidden = !inp.value;
        renderList();
      };
      inp.addEventListener('input', apply);
      clearBtn.addEventListener('click', () => { inp.value = ''; apply(); inp.focus(); });
    } else {
      contentEl.innerHTML = '<div class="saved-list" id="savedList"></div>';
    }
    renderList();
  }
