/* Elohim va'ani - HTML prototype: settings.
   Part of the prototype script. The app-*.js files load in order in index.html.
   Screens and flows follow docs/SCREENS.md. All data is sample data. */
'use strict';

  // ---------------------------------------------------------------- settings
  function formatTime(hhmm) {
    const m = /^(\d{1,2}):(\d{2})$/.exec(String(hhmm || '08:00'));
    if (!m) return String(hhmm || '');
    let h = parseInt(m[1], 10);
    const min = m[2];
    const ampm = h >= 12 ? 'PM' : 'AM';
    h = h % 12;
    if (h === 0) h = 12;
    return h + ':' + min + ' ' + ampm;
  }
  function settingsScreen() {
    const p = prefs;
    const themeOpts = [['system', 'System', 'device'], ['light', 'Light', 'sun'], ['dark', 'Dark', 'moon']];
    const transRows = TRANS.map(t => {
      const active = p.translation === t.code;
      const chip = t.preview ? ' <span class="chip soft">' + esc(t.preview + (t.sampleNote ? ' \u00b7 ' + t.sampleNote : '')) + '</span>' : '';
      return '<label class="radio-row"><input type="radio" name="translation" value="' + t.code + '"' + (active ? ' checked' : '') + '>' +
        '<span class="rr-text"><span class="rr-name">' + esc(t.name) + '</span><span class="rr-code">' + t.code + chip + '</span></span></label>';
    }).join('');
    const acctSub = p.account ? esc(p.account.email) : 'Sign in to sync bookmarks, highlights and notes.';
    const html = appbarHtml({ title: 'Settings' }) +
      '<div class="content" id="settingsContent"><div class="settings-list">' +
      '<h2 class="section-title">Appearance</h2>' +
      '<div class="segmented" role="radiogroup" aria-label="Appearance">' +
      themeOpts.map(o => '<button type="button" role="radio" aria-checked="' + (p.theme === o[0]) + '" data-theme="' + o[0] + '">' + ic(o[2], 20) + '<span>' + o[1] + '</span></button>').join('') +
      '</div>' +
      '<h2 class="section-title">Text size</h2>' +
      '<div class="slider-row"><input id="textSize" type="range" min="80" max="160" step="10" value="' + p.textScale + '" aria-label="Text size in percent"><span class="pct" id="textPct" aria-hidden="true">' + p.textScale + '%</span></div>' +
      '<div class="preview-box"><p>In the beginning God created the heavens and the earth.</p></div>' +
      '<h2 class="section-title">Translation</h2>' +
      '<div role="radiogroup" aria-label="Translation">' + transRows + '</div>' +
      '<h2 class="section-title">Daily verse</h2>' +
      '<div class="switch-row"><div class="sw-text"><div class="switch-title" id="remindLbl">Daily verse reminder</div><div class="switch-sub">A notification with the verse of the day.</div></div>' +
      '<button class="switch-btn" type="button" role="switch" aria-checked="' + p.reminder + '" aria-labelledby="remindLbl" id="reminderSwitch"><span class="switch"></span></button></div>' +
      '<button class="list-row indent" type="button" id="reminderTimeBtn"' + (p.reminder ? '' : ' disabled aria-disabled="true"') + '>' +
      '<span class="lr-title">Reminder time</span><span class="lr-value">' + esc(formatTime(p.reminderTime)) + '</span><span class="lr-ic">' + ic('clock', 22) + '</span></button>' +
      (p.reminder ? '<button class="text-link" type="button" id="previewNotifBtn">Preview notification</button>' : '') +
      '<h2 class="section-title">Privacy</h2>' +
      '<div class="switch-row"><div class="sw-text"><div class="switch-title" id="crashLbl">Share crash reports</div><div class="switch-sub">Off by default. If you turn it on, anonymous crash details (phone model, system version and what went wrong) are sent to Google Firebase. No name, notes or reading history.</div></div>' +
      '<button class="switch-btn" type="button" role="switch" aria-checked="' + p.crashReports + '" aria-labelledby="crashLbl" id="crashSwitch"><span class="switch"></span></button></div>' +
      (p.crashReports ? '<button class="list-row indent" type="button" id="testCrashBtn"><span class="lr-title">Send a test crash (debug builds only)</span></button>' : '') +
      '<h2 class="section-title">Account</h2>' +
      '<button class="list-row" type="button" data-go="/account"><span class="lr-main"><span class="lr-title">Account</span><span class="lr-sub">' + acctSub + '</span></span>' +
      '<span class="chip soft">Phase 4 preview</span><span class="lr-ic">' + ic('chevronRight', 22) + '</span></button>' +
      '</div></div>';
    mount(html, { nav: 'settings' });
    const contentEl = document.getElementById('settingsContent');
    contentEl.addEventListener('scroll', () => { ui.settingsScroll = contentEl.scrollTop; }, { passive: true });
    if (ui.settingsScroll) contentEl.scrollTop = ui.settingsScroll;

    contentEl.querySelectorAll('[data-theme]').forEach(btn => btn.addEventListener('click', () => {
      prefs.theme = btn.dataset.theme;
      save();
      applyTheme();
      renderRoute();
    }));

    const slider = document.getElementById('textSize');
    const pct = document.getElementById('textPct');
    slider.addEventListener('input', () => {
      prefs.textScale = parseInt(slider.value, 10);
      pct.textContent = prefs.textScale + '%';
      root.style.setProperty('--scale', (prefs.textScale / 100).toFixed(2));
    });
    slider.addEventListener('change', () => { save(); });

    contentEl.querySelectorAll('input[name="translation"]').forEach(radio => radio.addEventListener('change', () => {
      if (!radio.checked) return;
      prefs.translation = radio.value;
      save();
      renderRoute();
    }));

    const reminderSwitch = document.getElementById('reminderSwitch');
    reminderSwitch.addEventListener('click', () => {
      if (prefs.reminder) { prefs.reminder = false; save(); renderRoute(); return; }
      openDialog({
        title: 'Allow notifications?',
        text: "Elohim va'ani would like to send you notifications. Allow them to get the verse of the day reminder.",
        actions: [
          { label: "Don't allow", onClick: () => showSnackbar('Notifications are turned off for this app. Allow them in your phone settings to get the reminder.') },
          { label: 'Allow', primary: true, onClick: () => { prefs.reminder = true; if (!prefs.reminderTime) prefs.reminderTime = '08:00'; save(); renderRoute(); } },
        ],
      });
    });
    const timeBtn = document.getElementById('reminderTimeBtn');
    timeBtn.addEventListener('click', () => { if (prefs.reminder) openTimeSheet(); });
    const notifBtn = document.getElementById('previewNotifBtn');
    if (notifBtn) notifBtn.addEventListener('click', showMockNotification);

    const crashSwitch = document.getElementById('crashSwitch');
    crashSwitch.addEventListener('click', () => { prefs.crashReports = !prefs.crashReports; save(); renderRoute(); });
    const testCrash = document.getElementById('testCrashBtn');
    if (testCrash) testCrash.addEventListener('click', () => showSnackbar('Test crash report sent.'));
  }

  function openTimeSheet() {
    const host = overlayRoot();
    if (!host || host.querySelector('.scrim')) return;
    const ctl = openSheet('<div class="sheet-grab"></div>' +
      '<div class="sheet-head"><h2 class="sheet-title">Reminder time</h2><button class="iconbtn" type="button" data-close aria-label="Close">' + ic('close') + '</button></div>' +
      '<div class="sheet-body">' +
      '<label class="field-label" for="reminderTimeInput" style="display:block;margin-bottom:6px">Time</label>' +
      '<input id="reminderTimeInput" class="text-input" type="time" value="' + esc(prefs.reminderTime) + '" required>' +
      '<div class="sheet-actions"><span style="flex:1"></span>' +
      '<button class="btn btn-text" type="button" data-close>Cancel</button>' +
      '<button class="btn btn-filled" type="button" id="saveReminderTime">Save</button></div>' +
      '</div>', { label: 'Reminder time' });
    ctl.sheet.querySelectorAll('[data-close]').forEach(b => b.addEventListener('click', () => ctl.close()));
    const inp = ctl.sheet.querySelector('#reminderTimeInput');
    ctl.sheet.querySelector('#saveReminderTime').addEventListener('click', () => {
      if (inp.value && /^\d{2}:\d{2}$/.test(inp.value)) { prefs.reminderTime = inp.value; save(); }
      ctl.close(true);
      renderRoute();
    });
  }

  function showMockNotification() {
    const host = overlayRoot();
    if (!host) return;
    const info = dailyPassageInfo();
    if (!info.text) { showSnackbar("Today's verse is not available in this translation."); return; }
    const label = info.refLabel + ' (' + info.translation + ')';
    const btn = document.createElement('button');
    btn.type = 'button';
    btn.className = 'notif';
    btn.setAttribute('aria-label', 'Notification: ' + label + '. Open the verse.');
    btn.innerHTML = '<img src="../assets/branding/icon.png" alt=""><span class="nt-text">' +
      '<span class="nt-app">Elohim va\'ani \u00b7 Verse of the day</span>' +
      '<span class="nt-title">' + esc(label) + '</span>' +
      '<span class="nt-body">' + esc(info.text) + '</span></span>';
    host.appendChild(btn);
    const hideTimer = setTimeout(() => { if (btn.parentNode) btn.remove(); }, 8000);
    btn.addEventListener('click', () => {
      clearTimeout(hideTimer);
      btn.remove();
      navigate('/read/' + info.ref[0] + '/' + info.ref[1] + '?verse=' + info.ref[2]);
    });
  }
