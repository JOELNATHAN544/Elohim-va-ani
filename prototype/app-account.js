/* Elohim va'ani - HTML prototype: account and reading plans.
   Part of the prototype script. The app-*.js files load in order in index.html.
   Screens and flows follow docs/SCREENS.md. All data is sample data. */
'use strict';

  // ---------------------------------------------------------------- account (Phase 4 preview)
  function downloadFile(name, content, type) {
    try {
      const blob = new Blob([content], { type: type || 'application/octet-stream' });
      const url = URL.createObjectURL(blob);
      const a = document.createElement('a');
      a.href = url; a.download = name;
      document.body.appendChild(a); a.click(); a.remove();
      setTimeout(() => URL.revokeObjectURL(url), 3000);
      return true;
    } catch (e) { return false; }
  }
  function accountScreen() {
    const html = backAppbar('/settings', 'Account', 'Phase 4 preview') + '<div class="content" id="accountContent"></div>';
    mount(html);
    renderAccount();
  }
  function renderAccount() {
    const contentEl = document.getElementById('accountContent');
    if (!contentEl) return;
    const account = prefs.account;
    if (!account) {
      contentEl.innerHTML = '<div class="account-wrap">' +
        '<p class="account-note">Sign in to keep bookmarks, highlights and notes on all your devices. The app works without an account.</p>' +
        '<div class="signin-btns">' +
        '<button class="btn btn-filled btn-block" type="button" data-signin="Apple">Sign in with Apple</button>' +
        '<button class="btn btn-tonal btn-block" type="button" data-signin="Google">Sign in with Google</button>' +
        '</div>' +
        '<div class="divider">or</div>' +
        '<form class="email-form" id="emailForm" novalidate>' +
        '<label class="field-label" for="signinEmail">Email address</label>' +
        '<input class="text-input" id="signinEmail" type="email" inputmode="email" autocomplete="email" placeholder="you@example.com">' +
        '<div class="field-error" id="emailError" role="alert" hidden></div>' +
        '<button class="btn btn-outline btn-block" type="submit">Send sign-in link</button>' +
        '</form></div>';
      contentEl.querySelectorAll('[data-signin]').forEach(btn => btn.addEventListener('click', () => {
        prefs.account = { email: 'reader@example.com', provider: btn.dataset.signin, signedInAt: Date.now() };
        save();
        renderAccount();
        showSnackbar('Signed in with ' + btn.dataset.signin + ' (prototype sample account).');
      }));
      const form = contentEl.querySelector('#emailForm');
      form.addEventListener('submit', e => {
        e.preventDefault();
        const inp = contentEl.querySelector('#signinEmail');
        const err = contentEl.querySelector('#emailError');
        const val = inp.value.trim();
        if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(val)) {
          err.textContent = 'Enter a valid email address.';
          err.hidden = false;
          inp.focus();
          return;
        }
        err.hidden = true;
        inp.value = '';
        showSnackbar('Sign-in link sent to ' + val + ' (prototype).');
      });
      return;
    }
    const initial = String(account.email || 'R').charAt(0).toUpperCase();
    contentEl.innerHTML = '<div class="account-wrap">' +
      '<div class="account-card"><div class="avatar" aria-hidden="true">' + esc(initial) + '</div>' +
      '<div><div class="acc-email">' + esc(account.email) + '</div><div class="acc-provider">Signed in with ' + esc(account.provider || 'email') + ' \u00b7 prototype sample account</div></div></div>' +
      '<div class="account-actions">' +
      '<button class="btn btn-tonal btn-block" type="button" id="syncBtn">Sync now</button>' +
      '<button class="btn btn-outline btn-block" type="button" id="signoutBtn">Sign out</button>' +
      '<button class="btn btn-text btn-block" type="button" id="exportBtn">Export my data</button>' +
      '<button class="btn btn-text btn-block btn-danger" type="button" id="deleteBtn">Delete account</button>' +
      '</div></div>';
    contentEl.querySelector('#syncBtn').addEventListener('click', () => {
      const btn = contentEl.querySelector('#syncBtn');
      if (!btn) return;
      btn.disabled = true;
      btn.textContent = 'Syncing\u2026';
      const id = setTimeout(() => {
        if (!document.getElementById('syncBtn')) return;
        showSnackbar('Sync complete (prototype).');
        renderAccount();
      }, 700);
      ui.cleanup.push(() => clearTimeout(id));
    });
    contentEl.querySelector('#signoutBtn').addEventListener('click', () => {
      prefs.account = null;
      save();
      renderAccount();
      showSnackbar('Signed out.');
    });
    contentEl.querySelector('#exportBtn').addEventListener('click', () => {
      const settingsCopy = Object.assign({}, prefs);
      delete settingsCopy.account;
      const payload = { exportedAt: new Date().toISOString(), prototype: true, settings: settingsCopy, data: user };
      const ok = downloadFile('elohim-va-ani-data.json', JSON.stringify(payload, null, 2), 'application/json');
      showSnackbar(ok ? 'Data exported.' : 'Could not export data.');
    });
    contentEl.querySelector('#deleteBtn').addEventListener('click', () => {
      openDialog({
        title: 'Delete account?',
        text: 'This deletes your account and the sample bookmarks, highlights and notes saved in this prototype. This cannot be undone.',
        actions: [
          { label: 'Cancel' },
          { label: 'Delete', danger: true, onClick: () => {
            prefs.account = null;
            prefs.planProgress = {};
            user = { bookmarks: [], highlights: [], notes: [] };
            save();
            renderAccount();
            showSnackbar('Account deleted (prototype).');
          } },
        ],
      });
    });
  }

  // ---------------------------------------------------------------- reading plans (Phase 4 preview)
  function plansScreen() {
    let cards = '';
    D.plans.forEach(plan => {
      const done = (prefs.planProgress[plan.id] || []).length;
      const total = plan.days.length;
      const pct = total ? Math.round(done / total * 100) : 0;
      cards += '<button class="plan-row" type="button" data-go="/plans/' + esc(plan.id) + '">' +
        '<span class="plan-row-top"><span class="plan-row-name">' + esc(plan.name) + '</span><span class="chip soft">' + plan.totalDays + ' days</span></span>' +
        '<span class="plan-row-desc">' + esc(plan.description) + '</span>' +
        '<span class="plan-progress" role="progressbar" aria-valuemin="0" aria-valuemax="' + total + '" aria-valuenow="' + done + '" aria-label="' + esc(plan.name) + ' progress"><i style="width:' + pct + '%"></i></span>' +
        '<span class="plan-progress-label">' + done + ' of ' + total + ' sample days complete</span></button>';
    });
    mount(backAppbar('/daily', 'Reading plans', 'Phase 4 preview') + '<div class="content"><div class="plans-wrap">' + cards + '</div></div>');
  }
  function planDetailScreen(id) {
    const plan = D.plans.find(p => p.id === id);
    if (!plan) { notFoundScreen(); return; }
    const doneArr = prefs.planProgress[plan.id] || [];
    const done = new Set(doneArr);
    const total = plan.days.length;
    const doneCount = plan.days.filter(d => done.has(d.day)).length;
    const pct = total ? Math.round(doneCount / total * 100) : 0;
    const today = plan.days.find(d => !done.has(d.day)) || null;
    const readingLabel = r => BOOK_BY_ID.get(r[0]).name + ' ' + r[1];
    const todayHtml = today
      ? today.readings.map(r => '<button class="plan-day" type="button" data-today-book="' + r[0] + '" data-today-chapter="' + r[1] + '" data-today-day="' + today.day + '">' +
        '<span class="day-num">Day ' + today.day + '</span><span class="day-label">' + esc(readingLabel(r)) + '</span>' + ic('chevronRight', 22) + '</button>').join('')
      : '<p class="plan-note">All sample readings are complete.</p>';
    const allHtml = plan.days.map(d => {
      const isDone = done.has(d.day);
      const first = d.readings[0];
      return '<button class="plan-day' + (isDone ? ' complete' : '') + '" type="button" data-all-book="' + first[0] + '" data-all-chapter="' + first[1] + '">' +
        '<span class="day-num">Day ' + d.day + '</span><span class="day-label">' + esc(d.readings.map(readingLabel).join(', ')) + '</span>' +
        (isDone ? '<span class="done-ic" aria-label="Complete">' + ic('check', 20) + '</span>' : '') + '</button>';
    }).join('');
    const html = backAppbar('/plans', plan.name, 'Phase 4 preview') + '<div class="content"><div class="plan-wrap">' +
      '<p class="plan-desc">' + esc(plan.description) + '</p>' +
      '<div class="plan-progress-wrap"><div class="plan-progress" role="progressbar" aria-valuemin="0" aria-valuemax="' + total + '" aria-valuenow="' + doneCount + '" aria-label="Plan progress"><i style="width:' + pct + '%"></i></div>' +
      '<div class="plan-progress-label">' + doneCount + ' of ' + total + ' sample days complete</div></div>' +
      '<h2 class="section-title">Today\'s reading</h2>' + todayHtml +
      '<h2 class="section-title">All readings</h2>' + allHtml +
      (plan.totalDays > total ? '<p class="plan-note">Prototype sample: the full plan has ' + plan.totalDays + ' days.</p>' : '') +
      '</div></div>';
    mount(html);
    root.querySelectorAll('[data-today-book]').forEach(btn => btn.addEventListener('click', () => {
      const day = +btn.dataset.todayDay;
      const arr = prefs.planProgress[plan.id] || (prefs.planProgress[plan.id] = []);
      if (arr.indexOf(day) < 0) { arr.push(day); save(); }
      navigate('/read/' + (+btn.dataset.todayBook) + '/' + (+btn.dataset.todayChapter));
    }));
    root.querySelectorAll('[data-all-book]').forEach(btn => btn.addEventListener('click', () => {
      navigate('/read/' + (+btn.dataset.allBook) + '/' + (+btn.dataset.allChapter));
    }));
  }
