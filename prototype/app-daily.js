/* Elohim va'ani - HTML prototype: daily verse.
   Part of the prototype script. The app-*.js files load in order in index.html.
   Screens and flows follow docs/SCREENS.md. All data is sample data. */
'use strict';

  // ---------------------------------------------------------------- daily verse
  function daysSinceEpoch(d) {
    return Math.floor(Date.UTC(d.getFullYear(), d.getMonth(), d.getDate()) / 86400000);
  }
  function dailyRefForDate(d) {
    const list = D.dailyRefs;
    const i = ((daysSinceEpoch(d) % list.length) + list.length) % list.length;
    return list[i];
  }
  function dailyPassageInfo() {
    const ref = dailyRefForDate(new Date());
    const bt = BOOK_BY_ID.get(ref[0]);
    const lastV = ref[3] != null ? ref[3] : ref[2];
    const refLabel = bt.name + ' ' + ref[1] + ':' + ref[2] + (lastV > ref[2] ? '-' + lastV : '');
    const arr = (D.chapters[prefs.translation] || {})[ref[0] + ':' + ref[1]];
    const parts = [];
    if (arr) for (let v = ref[2]; v <= lastV; v++) if (arr[v]) parts.push(arr[v]);
    return { ref: ref, bt: bt, refLabel: refLabel, text: parts.join(' '), translation: prefs.translation };
  }
  function dailyScreen() {
    mount(appbarHtml({ title: 'Verse of the day' }) + '<div class="content" id="dailyContent"></div>', { nav: 'daily' });
    const contentEl = document.getElementById('dailyContent');
    function load() {
      contentEl.innerHTML = '<div class="state fill" role="status" aria-label="Loading"><div class="spinner"></div></div>';
      const slow = ui.demo.slowDaily;
      if (slow) ui.demo.slowDaily = false;
      later(() => {
        if (!document.getElementById('dailyContent')) return;
        if (ui.demo.dailyError) {
          ui.demo.dailyError = false;
          contentEl.innerHTML = '<div class="state fill"><p>Could not load the verse.</p><button class="btn btn-tonal" type="button" data-retry>Try again</button></div>';
          const btn = contentEl.querySelector('[data-retry]');
          if (btn) btn.addEventListener('click', load);
          return;
        }
        renderDailyPassage(contentEl);
      }, slow ? 2400 : 220);
    }
    load();
    const now = new Date();
    const next = new Date(now.getFullYear(), now.getMonth(), now.getDate() + 1, 0, 0, 1);
    later(() => {
      const seg = parseHash().seg;
      if (seg[0] === 'daily' && seg.length === 1) renderRoute();
    }, Math.max(1000, next.getTime() - now.getTime()));
    const onVis = () => {
      if (document.hidden) return;
      const seg = parseHash().seg;
      if (seg[0] === 'daily' && seg.length === 1) renderRoute();
    };
    document.addEventListener('visibilitychange', onVis);
    ui.cleanup.push(() => document.removeEventListener('visibilitychange', onVis));
  }
  function renderDailyPassage(container) {
    const info = dailyPassageInfo();
    if (!info.text) {
      const alt = ['KJV', 'OEB'].find(t => {
        if (t === prefs.translation) return false;
        const arr = (D.chapters[t] || {})[info.ref[0] + ':' + info.ref[1]];
        if (!arr) return false;
        const lastV = info.ref[3] != null ? info.ref[3] : info.ref[2];
        for (let v = info.ref[2]; v <= lastV; v++) if (arr[v]) return true;
        return false;
      });
      container.innerHTML = '<div class="state fill"><p>Today\'s verse is not available in this translation.</p>' +
        (alt ? '<p class="state-sub">Prototype sample: this translation has no text for this verse.</p>' +
          '<button class="btn btn-tonal" type="button" id="dailyAlt">Open in ' + alt + '</button>' : '') + '</div>';
      const btn = container.querySelector('#dailyAlt');
      if (btn) btn.addEventListener('click', () => { prefs.translation = alt; save(); renderRoute(); });
      return;
    }
    const label = info.refLabel + ' (' + info.translation + ')';
    const last = prefs.lastRead;
    const lastBook = last && BOOK_BY_ID.get(last.book);
    const lastValid = !!(last && lastBook && last.chapter >= 1 && last.chapter <= lastBook.chapters);
    container.innerHTML = '<div class="daily-wrap"><div class="daily-col">' +
      '<p class="daily-text">' + esc(info.text) + '</p>' +
      '<p class="daily-ref">' + esc(label) + '</p>' +
      '<div class="daily-actions">' +
      '<button class="btn btn-tonal" type="button" id="dailyCopy">' + ic('copy', 20) + '<span>Copy</span></button>' +
      '<button class="btn btn-tonal" type="button" id="dailyShare">' + ic('share', 20) + '<span>Share</span></button>' +
      '</div>' +
      '<div class="daily-links">' +
      '<button class="btn btn-text" type="button" id="dailyContext">Read in context</button>' +
      (lastValid ? '<button class="btn btn-text" type="button" id="dailyContinue">Continue reading ' + esc(lastBook.name + ' ' + last.chapter) + '</button>' : '') +
      '</div>' +
      '<button class="plan-card" type="button" id="dailyPlans">' +
      '<span class="pc-icon">' + ic('calendar', 22) + '</span>' +
      '<span class="pc-text"><span class="pc-title">Reading plans</span><span class="pc-sub">Starter plans to guide your reading.</span></span>' +
      '<span class="chip soft">Phase 4 preview</span>' +
      '<span class="ic pc-chev" aria-hidden="true">' + ic('chevronRight', 22) + '</span>' +
      '</button>' +
      '</div></div>';
    const shareText = info.text + '\n\u2014 ' + label;
    container.querySelector('#dailyCopy').addEventListener('click', () => copyText(shareText, 'Copied'));
    container.querySelector('#dailyShare').addEventListener('click', async () => {
      const ok = await sharePlain(shareText);
      if (!ok) showSnackbar('Could not open the share sheet.');
    });
    container.querySelector('#dailyContext').addEventListener('click', () => {
      navigate('/read/' + info.ref[0] + '/' + info.ref[1] + '?verse=' + info.ref[2]);
    });
    const cont = container.querySelector('#dailyContinue');
    if (cont) cont.addEventListener('click', () => navigate('/read/' + last.book + '/' + last.chapter + '?resume=1'));
    container.querySelector('#dailyPlans').addEventListener('click', () => navigate('/plans'));
  }
