/* Elohim va'ani - HTML prototype: note sheet, share sheet, verse card, word study sheet.
   Part of the prototype script. The app-*.js files load in order in index.html.
   Screens and flows follow docs/SCREENS.md. All data is sample data. */
'use strict';

  // ---------------------------------------------------------------- note sheet
  function openNoteSheet(b, c, v, opts) {
    const o = opts || {};
    const host = overlayRoot();
    if (!host || host.querySelector('.scrim')) return;
    const existing = findNote(b, c, v);
    const refLabel = verseRef(b, c, v);
    const vText = verseTextAny(b, c, v);
    const ctl = openSheet('<div class="sheet-grab"></div>' +
      '<div class="sheet-head"><h2 class="sheet-title">Note</h2><button class="iconbtn" type="button" data-close aria-label="Close">' + ic('close') + '</button></div>' +
      '<div class="sheet-body">' +
      '<p class="note-ref">' + esc(refLabel) + '</p>' +
      (vText ? '<p class="note-verse">' + esc(vText) + '</p>' : '') +
      '<textarea id="noteText" class="note-input" placeholder="Write a note..." aria-label="Note for ' + esc(refLabel) + '">' + esc(existing ? existing.text : '') + '</textarea>' +
      '<div class="sheet-actions">' +
      '<button class="btn btn-text btn-danger" type="button" id="deleteNote"' + (existing ? '' : ' hidden') + '>Delete note</button>' +
      '<span class="note-status" id="noteStatus" role="status"></span>' +
      '</div></div>', { label: 'Note', onClose: o.onClose });
    const input = ctl.sheet.querySelector('#noteText');
    const statusEl = ctl.sheet.querySelector('#noteStatus');
    const delBtn = ctl.sheet.querySelector('#deleteNote');
    ctl.sheet.querySelector('[data-close]').addEventListener('click', () => ctl.close());
    let statusTimer = null;
    input.addEventListener('input', () => {
      const text = input.value.trim();
      if (text.length === 0) { removeNote(b, c, v); delBtn.hidden = true; }
      else { setNote(b, c, v, text); delBtn.hidden = false; }
      statusEl.textContent = 'Saved';
      if (statusTimer) clearTimeout(statusTimer);
      statusTimer = setTimeout(() => { if (statusEl.isConnected) statusEl.textContent = ''; }, 1600);
    });
    delBtn.addEventListener('click', () => {
      removeNote(b, c, v);
      input.value = '';
      delBtn.hidden = true;
      statusEl.textContent = 'Note deleted';
      if (statusTimer) clearTimeout(statusTimer);
    });
    if (o.focus) setTimeout(() => { if (input.isConnected) input.focus(); }, 80);
  }

  // ---------------------------------------------------------------- share sheet and verse card
  function wrapCanvasLines(ctx, text, maxWidth) {
    const words = String(text).split(/\s+/);
    const lines = [];
    let line = '';
    words.forEach(w => {
      const test = line ? line + ' ' + w : w;
      if (ctx.measureText(test).width > maxWidth && line) { lines.push(line); line = w; }
      else line = test;
    });
    if (line) lines.push(line);
    return lines;
  }
  function drawVerseCard(canvas, o) {
    const W = 1080;
    const story = o.size === 'story';
    const H = story ? 1920 : 1080;
    canvas.width = W;
    canvas.height = H;
    const ctx = canvas.getContext('2d');
    if (!ctx) return;
    let ink, accent, muted;
    if (o.style === 'parchment') {
      ctx.fillStyle = '#f6efe2';
      ctx.fillRect(0, 0, W, H);
      ctx.strokeStyle = '#d9c9a8';
      ctx.lineWidth = 4;
      ctx.strokeRect(70, 70, W - 140, H - 140);
      ink = '#2b2a26'; accent = '#a9781f'; muted = 'rgba(43, 42, 38, .68)';
      ctx.fillStyle = accent;
      ctx.beginPath();
      ctx.arc(W / 2, story ? 300 : 180, 22, 0, Math.PI * 2);
      ctx.fill();
    } else {
      const g = ctx.createLinearGradient(0, 0, 0, H);
      g.addColorStop(0, '#24456d');
      g.addColorStop(1, '#12253c');
      ctx.fillStyle = g;
      ctx.fillRect(0, 0, W, H);
      ctx.fillStyle = 'rgba(232, 190, 92, .92)';
      ctx.beginPath();
      ctx.arc(W / 2, story ? 300 : 180, 26, 0, Math.PI * 2);
      ctx.fill();
      ink = '#f4f1e8'; accent = '#e8be5c'; muted = 'rgba(244, 241, 232, .72)';
    }
    const padX = 110;
    const maxW = W - padX * 2;
    const topLimit = story ? 430 : 300;
    const bottomLimit = story ? H - 460 : H - 320;
    let fontSize = story ? 64 : 56;
    let lines = [];
    for (;;) {
      ctx.font = '600 ' + fontSize + 'px "Noto Serif", Georgia, serif';
      lines = wrapCanvasLines(ctx, o.text, maxW);
      const lh = fontSize * 1.5;
      if (lines.length * lh <= (bottomLimit - topLimit) || fontSize <= 34) break;
      fontSize -= 4;
    }
    const lh = fontSize * 1.5;
    const blockH = lines.length * lh;
    let y = topLimit + Math.max(0, ((bottomLimit - topLimit) - blockH) / 2);
    ctx.fillStyle = ink;
    ctx.textAlign = 'center';
    ctx.textBaseline = 'top';
    lines.forEach(line => { ctx.fillText(line, W / 2, y); y += lh; });
    ctx.font = '600 ' + (story ? 42 : 38) + 'px -apple-system, "Segoe UI", Roboto, sans-serif';
    ctx.fillStyle = accent;
    ctx.fillText(o.refLabel, W / 2, story ? H - 380 : H - 286);
    ctx.font = '500 ' + (story ? 30 : 28) + 'px -apple-system, "Segoe UI", Roboto, sans-serif';
    ctx.fillStyle = muted;
    ctx.fillText("Elohim va'ani", W / 2, H - (story ? 150 : 90));
  }

  function openShareSheet(b, c, v) {
    const host = overlayRoot();
    if (!host || host.querySelector('.scrim')) return;
    const bt = BOOK_BY_ID.get(b);
    const refLabel = bt.name + ' ' + c + ':' + v;
    const translation = prefs.translation;
    const text = verseText(b, c, v, translation) || verseTextAny(b, c, v);
    const fullLabel = refLabel + ' (' + translation + ')';
    const shareText = text + '\n\u2014 ' + fullLabel;
    const ctl = openSheet('<div class="sheet-grab"></div>' +
      '<div class="sheet-head"><h2 class="sheet-title">Share verse</h2><button class="iconbtn" type="button" data-close aria-label="Close">' + ic('close') + '</button></div>' +
      '<div class="sheet-body tight" id="shareBody"></div>', { label: 'Share verse' });
    const bodyEl = ctl.sheet.querySelector('#shareBody');
    ctl.sheet.querySelector('[data-close]').addEventListener('click', () => ctl.close());
    const state = { size: 'square', style: 'midnight' };

    function renderOptions() {
      bodyEl.innerHTML = '<p class="share-ref">' + esc(fullLabel) + '</p>' +
        '<div class="share-text">' + esc(text || '(This verse is not in the selected translation.)') + '</div>' +
        '<div class="share-options">' +
        '<button class="share-opt" type="button" data-share="text">' + ic('share', 22) + '<span>Share as text<small>Opens the share sheet on your phone.</small></span></button>' +
        '<button class="share-opt" type="button" data-share="image">' + ic('image', 22) + '<span>Share as image<small>Make a verse card. Choose square or story.</small></span></button>' +
        '</div>';
    }
    function renderCard() {
      bodyEl.innerHTML = '<div class="card-preview"><canvas id="verseCard" aria-label="Verse card preview"></canvas></div>' +
        '<div class="card-controls">' +
        '<fieldset><legend>Style</legend><div class="seg" role="radiogroup" aria-label="Card style">' +
        '<button type="button" role="radio" aria-checked="' + (state.style === 'midnight') + '" data-set-style="midnight">Midnight</button>' +
        '<button type="button" role="radio" aria-checked="' + (state.style === 'parchment') + '" data-set-style="parchment">Parchment</button>' +
        '</div></fieldset>' +
        '<fieldset><legend>Size</legend><div class="seg" role="radiogroup" aria-label="Card size">' +
        '<button type="button" role="radio" aria-checked="' + (state.size === 'square') + '" data-set-size="square">Square</button>' +
        '<button type="button" role="radio" aria-checked="' + (state.size === 'story') + '" data-set-size="story">Story</button>' +
        '</div></fieldset></div>' +
        '<div class="sheet-actions">' +
        '<button class="btn btn-text" type="button" data-share-back>Back</button><span style="flex:1"></span>' +
        '<button class="btn btn-filled" type="button" data-share-image>' + ic('share', 20) + '<span>Share image</span></button>' +
        '</div>';
      const canvas = bodyEl.querySelector('#verseCard');
      const draw = () => drawVerseCard(canvas, { size: state.size, style: state.style, text: text || refLabel, refLabel: refLabel + ' \u00b7 ' + translation });
      draw();
      if (document.fonts && document.fonts.ready) document.fonts.ready.then(() => { if (document.body.contains(canvas)) draw(); }).catch(() => {});
    }
    async function doShareText() {
      if (!text) { showSnackbar('Could not open the share sheet.'); return; }
      const ok = await sharePlain(shareText);
      if (ok) ctl.close(); else showSnackbar('Could not open the share sheet.');
    }
    async function doShareImage() {
      const canvas = bodyEl.querySelector('#verseCard');
      if (!canvas) return;
      const fileName = 'verse-' + state.size + '.png';
      let blob = null;
      try { blob = await new Promise(res => canvas.toBlob(res, 'image/png')); } catch (e) { blob = null; }
      if (blob) {
        let file = null;
        try { file = new File([blob], fileName, { type: 'image/png' }); } catch (e) { file = null; }
        if (file && navigator.canShare && navigator.canShare({ files: [file] }) && navigator.share) {
          try { await navigator.share({ files: [file], text: text + '\n\u2014 ' + fullLabel }); return; } catch (err) { if (err && err.name === 'AbortError') return; }
        }
        try {
          const url = URL.createObjectURL(blob);
          const a = document.createElement('a');
          a.href = url; a.download = fileName;
          document.body.appendChild(a); a.click(); a.remove();
          setTimeout(() => URL.revokeObjectURL(url), 3000);
          showSnackbar('Verse image saved.');
          return;
        } catch (e) { /* fall through */ }
      }
      showSnackbar('Could not share the image.');
    }
    renderOptions();
    bodyEl.addEventListener('click', e => {
      if (e.target.closest('[data-share-back]')) { renderOptions(); return; }
      const opt = e.target.closest('[data-share]');
      if (opt) {
        if (opt.dataset.share === 'text') doShareText();
        else if (opt.dataset.share === 'image') renderCard();
        return;
      }
      const sizeBtn = e.target.closest('[data-set-size]');
      if (sizeBtn) { state.size = sizeBtn.dataset.setSize; renderCard(); return; }
      const styleBtn = e.target.closest('[data-set-style]');
      if (styleBtn) { state.style = styleBtn.dataset.setStyle; renderCard(); return; }
      if (e.target.closest('[data-share-image]')) doShareImage();
    });
  }

  // ---------------------------------------------------------------- word study sheet
  function openWordSheet(token, strongs, ctx) {
    const host = overlayRoot();
    if (!host || host.querySelector('.scrim')) return;
    const entry = strongs ? D.lexicon[strongs] : null;
    const b = ctx.b, c = ctx.c, v = ctx.v;
    const ctl = openSheet('<div class="sheet-grab"></div>' +
      '<div class="sheet-head"><h2 class="sheet-title">Word study</h2><button class="iconbtn" type="button" data-close aria-label="Close">' + ic('close') + '</button></div>' +
      '<div class="sheet-body" id="wordBody"></div>', { label: 'Word study' });
    const bodyEl = ctl.sheet.querySelector('#wordBody');
    ctl.sheet.querySelector('[data-close]').addEventListener('click', () => ctl.close());

    function othersList() {
      if (!entry) return [];
      return entry.occurrences.filter(o => !(o[0] === b && o[1] === c && o[2] === v));
    }
    function renderWord() {
      const others = othersList();
      bodyEl.innerHTML = '<p class="word-he" lang="he" dir="rtl">' + esc(token) + '</p>' +
        '<dl class="word-meta">' +
        '<div><dt>Transliteration</dt><dd>' + (entry ? esc(entry.translit) : '\u2014') + '</dd></div>' +
        '<div><dt>Lemma</dt><dd class="he" lang="he" dir="rtl">' + (entry ? esc(entry.lemma) : '\u2014') + '</dd></div>' +
        '<div><dt>Gloss</dt><dd>' + (entry ? esc(entry.gloss) : 'No sample entry for this word.') + '</dd></div>' +
        '<div><dt>Strong\'s number</dt><dd>' + (strongs ? esc(strongs) : '\u2014') + '</dd></div>' +
        '</dl>' +
        '<div class="sheet-actions">' +
        '<button class="btn btn-tonal" type="button" data-word-lexicon' + (entry ? '' : ' disabled') + '>Open lexicon</button>' +
        '<button class="btn btn-outline" type="button" data-word-other' + (others.length ? '' : ' disabled') + '>Other occurrences</button>' +
        '</div>';
    }
    function renderOthers() {
      const others = othersList();
      const rows = others.map(o => {
        const he = verseText(o[0], o[1], o[2], 'WLC');
        const en = verseTextAny(o[0], o[1], o[2]);
        return '<button class="occ-row" type="button" data-occ-book="' + o[0] + '" data-occ-chapter="' + o[1] + '" data-occ-verse="' + o[2] + '">' +
          '<span class="occ-ref">' + esc(verseRef(o[0], o[1], o[2])) + '</span>' +
          '<span class="occ-text" lang="he" dir="rtl">' + esc(truncate(he, 90)) + '</span>' +
          '<span class="occ-text en">' + esc(truncate(en, 90)) + '</span></button>';
      }).join('');
      bodyEl.innerHTML = '<div class="occ-head"><button class="iconbtn" type="button" data-word-back aria-label="Back to word">' + ic('arrowLeft') + '</button>' +
        '<h3>Other occurrences' + (strongs ? ' \u00b7 ' + esc(strongs) : '') + '</h3></div>' +
        (rows || '<div class="state"><p>No other occurrences in the sample.</p></div>');
    }
    renderWord();
    bodyEl.addEventListener('click', e => {
      if (e.target.closest('[data-word-back]')) { renderWord(); return; }
      if (e.target.closest('[data-word-lexicon]')) {
        if (!entry) return;
        ui.lexReturn = location.hash || '#/read/19/23';
        ctl.close(true);
        navigate('/lexicon/' + strongs);
        return;
      }
      if (e.target.closest('[data-word-other]')) { renderOthers(); return; }
      const occ = e.target.closest('[data-occ-verse]');
      if (occ) {
        ctl.close(true);
        navigate('/read/' + (+occ.dataset.occBook) + '/' + (+occ.dataset.occChapter) + '?verse=' + (+occ.dataset.occVerse));
      }
    });
  }
