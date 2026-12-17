/* Retro FPS Arcade portal UI. No framework, no inline handlers (CSP: script-src 'self'). */
(() => {
  'use strict';

  // ------------------------------------------------------------------ i18n
  const DEFAULT_LANG = 'da'; // flip to 'en' to follow the photobooth default
  const T = {
    da: {
      menu: 'Menu', cancel: 'Annuller', logout: 'Log ud',
      'nav.games': 'Spil', 'nav.sessions': 'Sessioner', 'nav.servers': 'Servere', 'nav.docs': 'Dokumenter', 'nav.admin': 'Admin',
      'login.title': 'Retro FPS Arcade', 'login.password': 'Adgangskode', 'login.button': 'Log ind', 'login.wrong': 'Forkert adgangskode.',
      'login.wait': 'For mange forsøg. Vent et par minutter.',
      'games.eyebrow': 'Spilbibliotek', 'games.title': 'Spil', 'games.lead': 'Vælg et spil og en spiller. Spillet starter i spillerens browsersession.',
      'games.search': 'Søg i spil', 'games.all': 'Alle', 'games.fav': 'Favoritter', 'games.none': 'Ingen spil matcher.',
      'cat.arena': 'Arena', 'cat.classic': 'Klassikere', 'cat.tactical': 'Taktisk', 'cat.action': 'Action', 'cat.space': 'Rumkamp',
      'status.planned': 'Planlagt', 'status.installed': 'Installeret', 'status.tested': 'Testet', 'status.failed': 'Fejlet',
      'mp.none': 'Singleplayer', 'mp.planned': 'Multiplayer planlagt', 'mp.lan': 'LAN multiplayer', 'mp.tested': 'Multiplayer testet',
      'start': 'Start', 'start.unavailable': 'Kan ikke startes endnu', 'start.disabled': 'Start fra portalen er slået fra',
      'pick.title': 'Hvem spiller?', 'pick.sub': 'Spillet startes i den valgte spillers session.',
      'sessions.eyebrow': 'Gaming-sessioner', 'sessions.title': 'Sessioner', 'sessions.lead': 'Hver spiller har sin egen browserstream og sit eget input.',
      'sessions.open': 'Åbn session', 'sessions.stop': 'Stop spil',
      'servers.eyebrow': 'Multiplayer', 'servers.title': 'Servere', 'servers.lead': 'Status på dedikerede spilservere på LAN.',
      'servers.none': 'Ingen servere i kataloget.', 'servers.map': 'Bane', 'servers.players': 'Spillere', 'servers.join': 'Forbind til', 'servers.copy': 'Kopiér adresse',
      'state.online': 'Online', 'state.offline': 'Ikke svar', 'state.unknown': 'Ukendt (probing er slået fra)',
      'docs.eyebrow': 'Projektdokumenter', 'docs.title': 'Dokumenter', 'docs.lead': 'Review, kravspecifikation og driftsvejledning.',
      'admin.eyebrow': 'Administration', 'admin.title': 'Admin', 'admin.lead': 'Katalog, konfiguration og systemstatus.',
      'admin.catalog': 'Katalog', 'admin.valid': 'Kataloget er gyldigt', 'admin.invalid': 'Kataloget har fejl', 'admin.games': 'Spil i kataloget',
      'admin.path': 'Fil', 'admin.launch': 'Start fra portal', 'admin.probe': 'Statusprobing', 'admin.version': 'Version', 'admin.on': 'Til', 'admin.off': 'Fra',
      'nav.files': 'Filer', 'req.eyebrow': 'Spilfiler', 'req.title': 'Hvad skal ligge hvor', 'req.lead': 'Søg et spil og se, hvilke filer der mangler, og hvilken mappe de skal i.',
      'req.search': 'Søg spil, motor eller fil', 'req.all': 'Alle', 'req.missing': 'Mangler filer', 'req.complete': 'Komplet', 'req.s.complete': 'Komplet', 'req.s.missing': 'Mangler', 'req.s.info': 'Se note',
      'req.s.unknown': 'Kan ikke tjekkes', 'req.s.none': 'Ingen oplysninger', 'req.present': 'Findes', 'req.absent': 'Mangler', 'req.unknown': 'Ukendt', 'req.optional': 'valgfri', 'req.auto': 'hentes automatisk',
      'req.folder': 'Mappe', 'req.source': 'Hvor fra', 'req.none': 'Ingen spil matcher.', 'req.upload': 'Læg filer ind via Admin → Spilfiler eller Samba-delingen.', 'req.count': 'spil',
      'files.title': 'Spilfiler', 'files.off': 'Upload er slået fra. Sæt UPLOAD_MODE=rw på portal-stacken og redeploy for at kunne lægge spilfiler ind her (eller brug Samba-delingen).',
      'files.target': 'Område', 'files.games': 'Spil (games)', 'files.engines': 'Motorer (engines)', 'files.installers': 'Installationsfiler (installers)',
      'files.upload': 'Vælg filer', 'files.overwrite': 'Overskriv eksisterende', 'files.mkdir': 'Ny mappe', 'files.create': 'Opret', 'files.free': 'Ledig plads',
      'files.empty': 'Mappen er tom', 'files.extract': 'Pak ud', 'files.delete': 'Slet', 'files.confirm': 'Slet denne fil/mappe? (mapper skal være tomme)', 'files.badname': 'Ugyldigt navn (bogstaver, tal, mellemrum og . _ - + ( ))',
      'files.done': 'Færdig', 'files.failed': 'Fejlede', 'files.up': 'Op', 'files.name': 'Navn', 'files.size': 'Størrelse',
      'admin.hint': 'Tilføj spil ved at redigere catalog.json. Ændringer læses ved næste sideindlæsning.',
      'copied': 'Kopieret', 'queued': 'Sendt til spiller', 'err': 'Noget gik galt', 'fav': 'Favorit',
    },
    en: {
      menu: 'Menu', cancel: 'Cancel', logout: 'Log out',
      'nav.games': 'Games', 'nav.sessions': 'Sessions', 'nav.servers': 'Servers', 'nav.docs': 'Documents', 'nav.admin': 'Admin',
      'login.title': 'Retro FPS Arcade', 'login.password': 'Password', 'login.button': 'Log in', 'login.wrong': 'Wrong password.',
      'login.wait': 'Too many attempts. Wait a few minutes.',
      'games.eyebrow': 'Game library', 'games.title': 'Games', 'games.lead': 'Pick a game and a player. The game starts in that player\'s browser session.',
      'games.search': 'Search games', 'games.all': 'All', 'games.fav': 'Favorites', 'games.none': 'No games match.',
      'cat.arena': 'Arena', 'cat.classic': 'Classics', 'cat.tactical': 'Tactical', 'cat.action': 'Action', 'cat.space': 'Space combat',
      'status.planned': 'Planned', 'status.installed': 'Installed', 'status.tested': 'Tested', 'status.failed': 'Failed',
      'mp.none': 'Single player', 'mp.planned': 'Multiplayer planned', 'mp.lan': 'LAN multiplayer', 'mp.tested': 'Multiplayer tested',
      'start': 'Start', 'start.unavailable': 'Not launchable yet', 'start.disabled': 'Launching from the portal is switched off',
      'pick.title': 'Who is playing?', 'pick.sub': 'The game starts in the selected player\'s session.',
      'sessions.eyebrow': 'Gaming sessions', 'sessions.title': 'Sessions', 'sessions.lead': 'Each player has their own browser stream and input.',
      'sessions.open': 'Open session', 'sessions.stop': 'Stop game',
      'servers.eyebrow': 'Multiplayer', 'servers.title': 'Servers', 'servers.lead': 'Status of dedicated game servers on the LAN.',
      'servers.none': 'No servers in the catalog.', 'servers.map': 'Map', 'servers.players': 'Players', 'servers.join': 'Connect to', 'servers.copy': 'Copy address',
      'state.online': 'Online', 'state.offline': 'No response', 'state.unknown': 'Unknown (probing is off)',
      'docs.eyebrow': 'Project documents', 'docs.title': 'Documents', 'docs.lead': 'Review, requirements specification and runbook.',
      'admin.eyebrow': 'Administration', 'admin.title': 'Admin', 'admin.lead': 'Catalog, configuration and system status.',
      'admin.catalog': 'Catalog', 'admin.valid': 'Catalog is valid', 'admin.invalid': 'Catalog has errors', 'admin.games': 'Games in catalog',
      'admin.path': 'File', 'admin.launch': 'Launch from portal', 'admin.probe': 'Status probing', 'admin.version': 'Version', 'admin.on': 'On', 'admin.off': 'Off',
      'nav.files': 'Files', 'req.eyebrow': 'Game files', 'req.title': 'What goes where', 'req.lead': 'Search a game to see which files are missing and which folder they belong in.',
      'req.search': 'Search game, engine or file', 'req.all': 'All', 'req.missing': 'Missing files', 'req.complete': 'Complete', 'req.s.complete': 'Complete', 'req.s.missing': 'Missing', 'req.s.info': 'See note',
      'req.s.unknown': 'Cannot check', 'req.s.none': 'No information', 'req.present': 'Present', 'req.absent': 'Missing', 'req.unknown': 'Unknown', 'req.optional': 'optional', 'req.auto': 'downloaded automatically',
      'req.folder': 'Folder', 'req.source': 'Source', 'req.none': 'No games match.', 'req.upload': 'Add files via Admin → Game files or the Samba share.', 'req.count': 'games',
      'files.title': 'Game files', 'files.off': 'Upload is off. Set UPLOAD_MODE=rw on the portal stack and redeploy to add game files here (or use the Samba share).',
      'files.target': 'Area', 'files.games': 'Games (games)', 'files.engines': 'Engines (engines)', 'files.installers': 'Installers (installers)',
      'files.upload': 'Choose files', 'files.overwrite': 'Overwrite existing', 'files.mkdir': 'New folder', 'files.create': 'Create', 'files.free': 'Free space',
      'files.empty': 'Folder is empty', 'files.extract': 'Extract', 'files.delete': 'Delete', 'files.confirm': 'Delete this file/folder? (folders must be empty)', 'files.badname': 'Invalid name (letters, digits, spaces and . _ - + ( ))',
      'files.done': 'Done', 'files.failed': 'Failed', 'files.up': 'Up', 'files.name': 'Name', 'files.size': 'Size',
      'admin.hint': 'Add games by editing catalog.json. Changes are picked up on the next page load.',
      'copied': 'Copied', 'queued': 'Sent to player', 'err': 'Something went wrong', 'fav': 'Favorite',
    },
  };

  const store = {
    get(k, d) { try { const v = localStorage.getItem(k); return v === null ? d : v; } catch { return d; } },
    set(k, v) { try { localStorage.setItem(k, v); } catch { /* storage unavailable */ } },
  };
  let lang = store.get('arcade.lang', DEFAULT_LANG);
  const t = (k) => (T[lang] && T[lang][k]) || T.en[k] || k;

  // ------------------------------------------------------------------ helpers
  const $ = (s, r = document) => r.querySelector(s);
  const el = (tag, attrs = {}, ...kids) => {
    const n = document.createElement(tag);
    for (const [k, v] of Object.entries(attrs)) {
      if (v === false || v == null) continue;
      if (k === 'class') n.className = v;
      else if (k === 'text') n.textContent = v;
      else if (k.startsWith('on')) n.addEventListener(k.slice(2), v);
      else n.setAttribute(k, v === true ? '' : v);
    }
    for (const kid of kids.flat()) if (kid != null) n.append(kid.nodeType ? kid : document.createTextNode(kid));
    return n;
  };
  const api = async (path, opts = {}) => {
    const res = await fetch(path, { credentials: 'same-origin', ...opts,
      headers: opts.body ? { 'Content-Type': 'application/json' } : undefined });
    let data = {};
    try { data = await res.json(); } catch { /* empty body */ }
    if (!res.ok) { const e = new Error(data.error || res.statusText); e.status = res.status; throw e; }
    return data;
  };
  const post = (p, body) => api(p, { method: 'POST', body: JSON.stringify(body || {}) });
  let toastTimer;
  const toast = (msg, isErr) => {
    const n = $('#toast'); n.textContent = msg; n.hidden = false; n.classList.toggle('toast--err', !!isErr);
    clearTimeout(toastTimer); toastTimer = setTimeout(() => { n.hidden = true; }, 3500);
  };
  const ICON = { arena: 'maal', classic: 'ur', tactical: 'sikkerhed', action: 'risiko', space: 'maal' };
  const icon = (name) => el('img', { src: `/assets/icons/ikon_${name}.svg`, alt: '', width: 48, height: 48 });
  const PLAY_SVG = () => {
    const s = document.createElementNS('http://www.w3.org/2000/svg', 'svg');
    s.setAttribute('viewBox', '0 0 24 24'); s.setAttribute('aria-hidden', 'true');
    const p = document.createElementNS('http://www.w3.org/2000/svg', 'path'); p.setAttribute('d', 'M6 3.5v17l14-8.5z'); s.append(p); return s;
  };

  // ------------------------------------------------------------------ state
  const S = { role: null, catalog: null, status: null, route: 'games', filter: { q: '', cat: 'all', fav: false },
    favs: new Set(JSON.parse(store.get('arcade.favs', '[]') || '[]')) };
  const ROUTES = { games: viewGames, sessions: viewSessions, servers: viewServers, docs: viewDocs, files: viewFilesReq, admin: viewAdmin };
  const ADMIN_ONLY = new Set(['docs', 'files', 'admin']);

  function hero(eyebrow, title, lead) {
    return el('section', { class: 'hero' }, el('div', { class: 'hero__inner' },
      el('div', { class: 'eyebrow', text: t(eyebrow) }),
      el('h1', { text: t(title) }),
      el('img', { class: 'rule', src: '/assets/img/understreg.svg', alt: '', width: 200, height: 14 }),
      el('p', { text: t(lead) })));
  }
  const page = (heroEl, ...body) => [heroEl, el('div', { class: 'wrap' }, ...body)];

  // ------------------------------------------------------------------ views
  function viewGames() {
    const c = S.catalog;
    const cats = ['all', ...new Set(c.games.map((g) => g.category))];
    const search = el('input', { class: 'search', type: 'search', placeholder: t('games.search'), 'aria-label': t('games.search'),
      value: S.filter.q, oninput: (e) => { S.filter.q = e.target.value; renderGrid(); } });
    const chipRow = el('div', { class: 'toolbar', role: 'group', 'aria-label': 'Filter' });
    cats.forEach((k) => chipRow.append(el('button', { class: 'chip', type: 'button', 'aria-pressed': String(S.filter.cat === k),
      text: k === 'all' ? t('games.all') : t('cat.' + k), onclick: () => { S.filter.cat = k; render(); } })));
    chipRow.append(el('button', { class: 'chip', type: 'button', 'aria-pressed': String(S.filter.fav), text: '★ ' + t('games.fav'),
      onclick: () => { S.filter.fav = !S.filter.fav; render(); } }));
    const grid = el('div', { class: 'grid', id: 'grid' });
    function renderGrid() {
      const q = S.filter.q.trim().toLowerCase();
      const list = c.games.filter((g) => (!q || `${g.title} ${g.engine} ${g.genre}`.toLowerCase().includes(q))
        && (S.filter.cat === 'all' || g.category === S.filter.cat) && (!S.filter.fav || S.favs.has(g.id)));
      grid.replaceChildren(...(list.length ? list.map(gameCard) : [el('div', { class: 'empty', text: t('games.none') })]));
    }
    renderGrid();
    return page(hero('games.eyebrow', 'games.title', 'games.lead'), el('div', { class: 'toolbar' }, search), chipRow, grid);
  }

  function gameCard(g) {
    const launchable = !!g.launcher && g.test_status !== 'planned';
    const canStart = launchable && S.status && S.status.launch;
    const tone = { tested: 'ok', installed: 'warn', failed: 'bad', planned: '' }[g.test_status];
    const favBtn = el('button', { class: 'fav', type: 'button', 'aria-pressed': String(S.favs.has(g.id)),
      'aria-label': `${t('fav')}: ${g.title}`, text: '★', onclick: () => {
        S.favs.has(g.id) ? S.favs.delete(g.id) : S.favs.add(g.id);
        store.set('arcade.favs', JSON.stringify([...S.favs])); render();
      } });
    const why = !launchable ? t('start.unavailable') : (!canStart ? t('start.disabled') : t('start'));
    const start = el('button', { class: 'round', type: 'button', disabled: !canStart, title: why, 'aria-label': `${t('start')}: ${g.title}. ${canStart ? '' : why}`,
      onclick: () => pickPlayer(g) }, PLAY_SVG());
    return el('article', { class: 'card' }, favBtn,
      el('div', { class: 'card__head' }, el('div', { class: 'card__icon' }, icon(ICON[g.category] || 'maal')),
        el('div', {}, el('h3', { text: g.title }), el('div', { class: 'meta', text: `${g.genre} · ${g.engine}${g.year ? ' · ' + g.year : ''}` }))),
      el('p', { text: (g.description && (g.description[lang] || g.description.en)) || '' }),
      el('div', { class: 'card__foot' },
        el('div', { class: 'badges' },
          el('span', { class: 'badge' + (tone ? ' badge--' + tone : ''), text: t('status.' + g.test_status) }),
          el('span', { class: 'badge', text: t('mp.' + g.multiplayer.status) })),
        start));
  }

  function pickPlayer(g) {
    const dlg = $('#picker');
    $('#picker-title').textContent = `${t('pick.title')} · ${g.title}`;
    $('#picker-sub').textContent = t('pick.sub');
    const box = $('#picker-buttons'); box.replaceChildren();
    S.catalog.players.forEach((p) => box.append(el('button', { class: 'btn btn--navy', type: 'button', onclick: async () => {
      dlg.close();
      try { await post('/api/launch', { player: p.id, game: g.id }); toast(`${t('queued')} ${p.name}: ${g.title}`); }
      catch (e) { toast(e.message, true); }
    } }, el('span', { text: p.name }), el('span', { 'aria-hidden': 'true', text: '→' }))));
    dlg.showModal();
  }

  function stateLine(v) {
    if (!S.status || !S.status.probe) return el('span', {}, el('i', { class: 'dot' }), t('state.unknown'));
    return v ? el('span', {}, el('i', { class: 'dot dot--on' }), t('state.online')) : el('span', {}, el('i', { class: 'dot dot--off' }), t('state.offline'));
  }

  function viewSessions() {
    const cards = S.catalog.players.map((p) => el('article', { class: 'card' },
      el('div', { class: 'card__head' }, el('div', { class: 'card__icon' }, icon('team')), el('div', {}, el('h3', { text: p.name }),
        el('div', { class: 'meta' }, stateLine(S.status && S.status.players[p.id])))),
      el('div', { class: 'card__foot' },
        el('a', { class: 'btn btn--gold', href: p.url, target: '_blank', rel: 'noopener noreferrer', text: t('sessions.open') }),
        S.status && S.status.launch ? el('button', { class: 'btn btn--line', type: 'button', text: t('sessions.stop'), onclick: async () => {
          try { await post('/api/stop', { player: p.id }); toast(`${t('queued')} ${p.name}`); } catch (e) { toast(e.message, true); }
        } }) : null)));
    return page(hero('sessions.eyebrow', 'sessions.title', 'sessions.lead'), el('div', { class: 'grid' }, cards));
  }

  function viewServers() {
    const list = S.catalog.servers;
    const cards = list.map((s) => {
      const st = S.status && S.status.servers[s.id];
      const kv = el('dl', { class: 'kv' });
      if (st && typeof st === 'object') {
        kv.append(el('dt', { text: t('servers.map') }), el('dd', { text: st.map || '–' }),
          el('dt', { text: t('servers.players') }), el('dd', { text: `${st.players}/${st.max || '?'}` }));
      }
      kv.append(el('dt', { text: t('servers.join') }), el('dd', { text: s.join }));
      return el('article', { class: 'card' },
        el('div', { class: 'card__head' }, el('div', { class: 'card__icon' }, icon('globus')), el('div', {}, el('h3', { text: s.name }),
          el('div', { class: 'meta' }, stateLine(st)))), kv,
        el('div', { class: 'card__foot' }, el('button', { class: 'btn btn--line', type: 'button', text: t('servers.copy'), onclick: async () => {
          try { await navigator.clipboard.writeText(s.join); toast(t('copied')); } catch { toast(s.join); }
        } })));
    });
    return page(hero('servers.eyebrow', 'servers.title', 'servers.lead'),
      cards.length ? el('div', { class: 'grid' }, cards) : el('div', { class: 'empty', text: t('servers.none') }));
  }

  function viewDocs() {
    const list = el('ul', { class: 'doclist' });
    const pane = el('article', { class: 'prose' });
    async function open(name, btn) {
      list.querySelectorAll('button').forEach((b) => b.removeAttribute('aria-current'));
      btn.setAttribute('aria-current', 'true');
      try { const d = await api('/api/docs/' + encodeURIComponent(name)); pane.innerHTML = d.html; pane.focus?.(); }
      catch (e) { pane.textContent = e.message; }
    }
    api('/api/docs').then(({ docs }) => {
      docs.forEach((d, i) => { const b = el('button', { type: 'button', text: d.title, onclick: () => open(d.name, b) }); list.append(el('li', {}, b)); if (i === 0) open(d.name, b); });
    }).catch((e) => toast(e.message, true));
    return page(hero('docs.eyebrow', 'docs.title', 'docs.lead'), el('div', { class: 'docs' }, list, pane));
  }


  // ---- admin: game files (upload, folders, unzip, delete)
  const NAME_OK = /^[A-Za-z0-9][A-Za-z0-9._ +()\-]{0,120}$/;
  const fmtBytes = (n) => (n >= 1073741824 ? (n / 1073741824).toFixed(1) + ' GB' : n >= 1048576 ? (n / 1048576).toFixed(1) + ' MB' : Math.max(1, Math.round(n / 1024)) + ' KB');
  function filesCard() {
    const card = el('article', { class: 'card card--wide files' }, el('h3', { text: t('files.title') }));
    if (!S.status.upload) { card.append(el('p', { class: 'muted', text: t('files.off') })); return card; }
    const st = { target: 'games', path: '' };
    const sel = el('select', { 'aria-label': t('files.target'), onchange: () => { st.target = sel.value; st.path = ''; load(); } },
      ['games', 'engines', 'installers'].map((k) => el('option', { value: k, text: t('files.' + k) })));
    const crumb = el('p', { class: 'muted files__crumb' });
    const body = el('div', { class: 'files__list' });
    const prog = el('div', { class: 'files__prog' });
    const over = el('input', { type: 'checkbox', id: 'f-over' });
    const pick = el('input', { type: 'file', multiple: true, id: 'f-pick', onchange: () => { upload([...pick.files]); pick.value = ''; } });
    const mk = el('input', { type: 'text', placeholder: t('files.mkdir'), maxlength: 120, 'aria-label': t('files.mkdir') });
    const q = () => `target=${encodeURIComponent(st.target)}&path=${encodeURIComponent(st.path)}`;
    const j = (p, b) => post(p, Object.assign({ target: st.target }, b));
    const join = (n) => (st.path ? st.path + '/' : '') + n;
    function load() {
      api('/api/admin/files?' + q()).then((r) => {
        crumb.textContent = `/${st.target}/${r.path}  ·  ${t('files.free')}: ${fmtBytes(r.free)}`;
        const rows = [];
        if (st.path) rows.push(el('tr', {}, el('td', { colspan: 3 }, el('button', { class: 'chip', type: 'button', text: '← ' + t('files.up'), onclick: () => { st.path = st.path.split('/').slice(0, -1).join('/'); load(); } }))));
        r.entries.forEach((e) => rows.push(el('tr', {},
          el('td', {}, e.dir ? el('button', { class: 'chip', type: 'button', text: e.name + '/', onclick: () => { st.path = join(e.name); load(); } }) : e.name),
          el('td', { class: 'files__size', text: e.dir ? '' : fmtBytes(e.size) }),
          el('td', { class: 'files__act' },
            /\.zip$/i.test(e.name) ? el('button', { class: 'chip', type: 'button', text: t('files.extract'), onclick: () => j('/api/admin/files/extract', { path: join(e.name), dest: join(e.name.replace(/\.zip$/i, '')) }).then((x) => { toast(`${t('files.done')}: ${x.files}`); load(); }).catch((x) => toast(x.message, true)) }) : null,
            el('button', { class: 'chip', type: 'button', text: t('files.delete'), onclick: () => { if (confirm(t('files.confirm'))) j('/api/admin/files/delete', { path: join(e.name) }).then(load).catch((x) => toast(x.message, true)); } })))));
        body.replaceChildren(rows.length ? el('table', { class: 'files__tbl' }, el('thead', {}, el('tr', {}, el('th', { text: t('files.name') }), el('th', { text: t('files.size') }), el('th'))), el('tbody', {}, rows)) : el('p', { class: 'muted', text: t('files.empty') }));
      }).catch((e) => toast(e.message, true));
    }
    function upload(files) {
      files.forEach((f) => {
        if (!NAME_OK.test(f.name)) { toast(`${f.name}: ${t('files.badname')}`, true); return; }
        const bar = el('progress', { max: 100, value: 0 }); const lbl = el('span', { text: f.name });
        const row = el('div', { class: 'files__row' }, lbl, bar); prog.append(row);
        const xhr = new XMLHttpRequest();
        xhr.open('PUT', `/api/admin/files?${q()}&name=${encodeURIComponent(f.name)}&overwrite=${over.checked ? 1 : 0}`);
        xhr.setRequestHeader('X-Requested-With', 'arcade');
        xhr.upload.onprogress = (e) => { if (e.lengthComputable) bar.value = Math.round((e.loaded / e.total) * 100); };
        xhr.onload = () => {
          let msg = ''; try { msg = JSON.parse(xhr.responseText).error || ''; } catch { /* no body */ }
          if (xhr.status === 200) { bar.value = 100; lbl.textContent = `${f.name} · ${t('files.done')}`; load(); }
          else { lbl.textContent = `${f.name} · ${t('files.failed')}: ${msg || xhr.status}`; row.classList.add('files__row--err'); }
        };
        xhr.onerror = () => { lbl.textContent = `${f.name} · ${t('files.failed')}`; row.classList.add('files__row--err'); };
        xhr.send(f);
      });
    }
    const mkBtn = el('button', { class: 'btn btn--navy', type: 'button', text: t('files.create'), onclick: () => {
      if (!NAME_OK.test(mk.value)) { toast(t('files.badname'), true); return; }
      j('/api/admin/files/mkdir', { path: st.path, name: mk.value }).then(() => { mk.value = ''; load(); }).catch((x) => toast(x.message, true)); } });
    card.append(el('label', { text: t('files.target') }), sel, crumb, body,
      el('div', { class: 'files__tools' }, el('label', { class: 'btn btn--gold', for: 'f-pick', text: t('files.upload') }), pick,
        el('label', { class: 'files__over' }, over, ' ' + t('files.overwrite'))),
      prog, el('div', { class: 'files__tools' }, mk, mkBtn));
    load();
    return card;
  }


  // ---- admin: which files does each game need, and are they there?
  function viewFilesReq() {
    const st = { q: '', f: 'all', data: [] };
    const list = el('div', { class: 'req' });
    const count = el('span', { class: 'muted' });
    const q = el('input', { class: 'search', type: 'search', placeholder: t('req.search'), 'aria-label': t('req.search'), oninput: () => { st.q = q.value.toLowerCase(); draw(); } });
    const chips = [['all', 'req.all'], ['missing', 'req.missing'], ['complete', 'req.complete']].map(([k, lbl]) =>
      el('button', { class: 'chip', type: 'button', 'aria-pressed': k === 'all' ? 'true' : 'false', text: t(lbl), onclick: (e) => { st.f = k; chips.forEach((c) => c.setAttribute('aria-pressed', String(c === e.currentTarget))); draw(); } }));
    const L = (o) => (o && (o[lang] || o.da || o.en)) || '';
    const badge = { complete: 'ok', missing: 'bad', info: 'warn', unknown: 'warn', none: '' };
    function draw() {
      const hit = st.data.filter((g) => (st.f === 'all' || g.status === st.f) &&
        (!st.q || [g.title, g.id, g.engine, ...g.files.map((x) => `${x.label} ${x.dir} ${L(x.source)}`)].join(' ').toLowerCase().includes(st.q)));
      count.textContent = `${hit.length} ${t('req.count')}`;
      list.replaceChildren(...(hit.length ? hit.map((g) => el('article', { class: 'card req__game' },
        el('div', { class: 'req__head' }, el('h3', { text: g.title }),
          el('span', { class: 'badge badge--' + (badge[g.status] || 'ok') + (badge[g.status] ? '' : ''), text: t('req.s.' + g.status) + (g.status === 'missing' ? ` (${g.missing})` : '') })),
        g.engine ? el('p', { class: 'muted', text: g.engine }) : null,
        g.files.length ? el('table', { class: 'files__tbl' },
          el('thead', {}, el('tr', {}, el('th', { text: '' }), el('th', { text: t('files.name') }), el('th', { text: t('req.folder') }), el('th', { text: t('req.source') }))),
          el('tbody', {}, g.files.map((x) => el('tr', {},
            el('td', {}, el('span', { class: 'dot ' + (x.state === 'present' ? 'dot--ok' : x.state === 'missing' ? 'dot--bad' : ''), title: t(x.state === 'present' ? 'req.present' : x.state === 'missing' ? 'req.absent' : 'req.unknown') }),
              el('span', { class: 'sr', text: t(x.state === 'present' ? 'req.present' : x.state === 'missing' ? 'req.absent' : 'req.unknown') })),
            el('td', { text: x.label + (x.required ? '' : ` (${t('req.optional')})`) + (x.size ? ` · ${fmtBytes(x.size)}` : '') }),
            el('td', {}, el('code', { text: `/${x.target}/${x.dir}/` })),
            el('td', { text: L(x.source) + (x.auto ? ` · ${t('req.auto')}` : '') }))))) : el('p', { class: 'muted', text: t('req.s.none') })))
        : [el('p', { class: 'muted', text: t('req.none') })]));
    }
    api('/api/admin/requirements').then((r) => { st.data = r.games; draw(); }).catch((e) => toast(e.message, true));
    return page(hero('req.eyebrow', 'req.title', 'req.lead'), el('div', { class: 'toolbar' }, q, ...chips, count), list, el('p', { class: 'notice', text: t('req.upload') }));
  }

  function viewAdmin() {
    const box = el('div', { class: 'grid' });
    api('/api/admin/catalog-check').then((r) => {
      const ok = r.errors.length === 0;
      box.append(
        el('article', { class: 'card' }, el('h3', { text: t('admin.catalog') }),
          el('div', {}, el('span', { class: 'badge ' + (ok ? 'badge--ok' : 'badge--bad'), text: ok ? t('admin.valid') : t('admin.invalid') })),
          el('dl', { class: 'kv' }, el('dt', { text: t('admin.games') }), el('dd', { text: String(r.games) }), el('dt', { text: t('admin.path') }), el('dd', { text: r.path })),
          ok ? null : el('ul', {}, r.errors.map((e) => el('li', { text: e })))),
        el('article', { class: 'card' }, el('h3', { text: 'Runtime' }),
          el('dl', { class: 'kv' },
            el('dt', { text: t('admin.version') }), el('dd', { text: S.catalog.version }),
            el('dt', { text: t('admin.launch') }), el('dd', { text: S.status.launch ? t('admin.on') : t('admin.off') }),
            el('dt', { text: t('admin.probe') }), el('dd', { text: S.status.probe ? t('admin.on') : t('admin.off') }))));
    }).catch((e) => toast(e.message, true));
    box.append(filesCard());
    return page(hero('admin.eyebrow', 'admin.title', 'admin.lead'), el('p', { class: 'notice', text: t('admin.hint') }), box);
  }

  // ------------------------------------------------------------------ shell / routing
  function viewLogin() {
    const err = el('div', { class: 'login__err', role: 'alert' });
    const pw = el('input', { id: 'pw', type: 'password', autocomplete: 'current-password', required: true, autofocus: true });
    const form = el('form', { class: 'login__box' },
      el('img', { class: 'logo', src: '/assets/img/SAEM_logo_reverse.svg', alt: 'SAEM' }),
      el('h1', { text: t('login.title') }),
      el('label', { for: 'pw', text: t('login.password') }), pw,
      el('button', { class: 'btn btn--gold', type: 'submit', text: t('login.button') }), err);
    form.addEventListener('submit', async (e) => {
      e.preventDefault(); err.textContent = '';
      try { await post('/api/login', { password: pw.value }); await boot(); }
      catch (x) { err.textContent = x.status === 429 ? t('login.wait') : t('login.wrong'); pw.select(); }
    });
    const langBtn = el('button', { class: 'chip chip--ghost login__lang', type: 'button', text: 'DA | EN', onclick: toggleLang });
    return el('div', { class: 'login' }, langBtn, form);
  }

  function currentRoute() {
    const r = (location.hash.replace(/^#\/?/, '') || 'games').split('/')[0];
    return ROUTES[r] && (!ADMIN_ONLY.has(r) || S.role === 'admin') ? r : 'games';
  }

  function render() {
    const view = $('#view');
    if (!S.role) { $('#bar').hidden = true; view.replaceChildren(viewLogin()); return; }
    $('#bar').hidden = false;
    S.route = currentRoute();
    document.querySelectorAll('[data-role="admin"]').forEach((n) => { n.hidden = S.role !== 'admin'; });
    document.querySelectorAll('[data-route]').forEach((a) => {
      a.getAttribute('data-route') === S.route ? a.setAttribute('aria-current', 'page') : a.removeAttribute('aria-current');
    });
    document.querySelectorAll('[data-i18n]').forEach((n) => { n.textContent = t(n.getAttribute('data-i18n')); });
    document.documentElement.lang = lang;
    document.title = `${t('nav.' + S.route)} · SAEM Retro FPS Arcade`;
    view.replaceChildren(...[].concat(ROUTES[S.route]()));
  }

  function toggleLang() { lang = lang === 'da' ? 'en' : 'da'; store.set('arcade.lang', lang); render(); }

  async function refreshStatus() {
    try { S.status = await api('/api/status'); } catch { /* keep last */ }
    if (S.role && (S.route === 'sessions' || S.route === 'servers')) render();
  }

  async function boot() {
    fetch('/api/version').then(r => r.json()).then(v => { document.getElementById('ver').textContent = 'Retro FPS Arcade v' + v.version; }).catch(() => {});
    try {
      const me = await api('/api/me'); S.role = me.role;
      if (!S.role) { render(); return; }
      [S.catalog, S.status] = await Promise.all([api('/api/catalog'), api('/api/status')]);
    } catch (e) { S.role = null; }
    render();
  }

  function setMenu(open) {
    $('#menu').classList.toggle('is-open', open);
    $('#burger').setAttribute('aria-expanded', String(open));
  }

  document.addEventListener('DOMContentLoaded', () => {
    $('#burger').addEventListener('click', () => setMenu($('#burger').getAttribute('aria-expanded') !== 'true'));
    $('#menu').addEventListener('click', (e) => { if (e.target.closest('a')) setMenu(false); });
    document.addEventListener('keydown', (e) => { if (e.key === 'Escape') setMenu(false); });
    $('#lang').addEventListener('click', toggleLang);
    $('#logout').addEventListener('click', async () => { try { await post('/api/logout'); } catch { /* ignore */ } S.role = null; render(); });
    $('#picker-cancel').addEventListener('click', () => $('#picker').close());
    window.addEventListener('hashchange', () => { setMenu(false); render(); $('#view').focus(); });
    setInterval(refreshStatus, 10000);
    boot();
  });
})();
