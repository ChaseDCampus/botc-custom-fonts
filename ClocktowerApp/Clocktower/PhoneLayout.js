// Clocktower phone layout — injected into botc.app by the iPhone app.
//
// In portrait it pins the seating circle to the top of the screen and docks the
// game's own side panels (Text chat, Voice rooms, Characters, Night order, Bluffs)
// into the space below it. The app's bottom bar opens and closes them by tapping
// the game's own panel labels, so the game keeps working exactly as normal.
(() => {
  if (window.__ct) return;

  const CSS = `
  html.ct-phone, html.ct-phone body { overflow: hidden !important; overscroll-behavior: none; }

  /* Under the circle: the game's own background with a dark tint. Panels use the same
     tinted texture, so they match and nothing behind them shows through. */
  html.ct-phone {
    --ct-tint: rgba(0, 0, 0, .62);
    --ct-panel-bg: linear-gradient(var(--ct-tint), var(--ct-tint)), var(--ct-texture, #0c0814) center / cover no-repeat, #0c0814;
  }
  #ct-tray-tint { display: none; }
  html.ct-phone #ct-tray-tint {
    display: block; position: fixed; inset: var(--ct-dock) 0 0 0; z-index: 0;
    background: var(--ct-tint); pointer-events: none;
  }
  html.ct-phone #version { z-index: 2; }
  /* Chat and Voice: drop the game's own black box so the tinted texture shows evenly. */
  html.ct-phone #tab-text, html.ct-phone #tab-chat,
  html.ct-phone #tab-text > section, html.ct-phone #tab-chat > section { background: transparent !important; }

  /* 1. Circle: give it only the top part of the screen instead of the whole height. */
  html.ct-phone #app:not(.hook-reveal-grimoire) #grimoire #center {
    height: var(--ct-top) !important; min-height: 0 !important; max-height: none !important;
    top: 0 !important;
  }

  /* 2. Hide the game's sideways tab labels; the app's bottom bar replaces them. */
  /* Hide only the closed tabs on the left; the Storyteller box (top left) stays. */
  html.ct-phone #left > aside.tab:not(.open):not(.ct-strip) { visibility: hidden !important; }
  /* The circle sits higher now, so make the Storyteller box smaller to clear the seats. */
  html.ct-phone #left ul.storytellers { zoom: .7; }
  html.ct-phone #grimoire > aside:not(.open):not(.character-open) { visibility: hidden !important; }
  html.ct-phone #grimoire > aside:not(.tab) { display: none !important; }
  html.ct-phone aside.tab > .label { display: none !important; }

  /* 3. Dock whichever panel is open into the space below the circle. */
  html.ct-phone #left aside.tab.open:not(.ct-strip),
  html.ct-phone #grimoire > aside.character.character-open,
  html.ct-phone #grimoire > aside.night-order.open {
    visibility: visible !important;
    position: fixed !important; inset: var(--ct-dock) 0 0 0 !important;
    width: auto !important; height: auto !important; max-height: none !important;
    transition: none !important; z-index: 70 !important; transform: none !important;
    display: block !important;
    background: var(--ct-panel-bg);
    border-top: 2px solid rgba(173, 127, 225, .55);
    box-shadow: 0 -6px 18px rgba(0, 0, 0, .6);
  }
  html.ct-phone #left aside.tab.open:not(.ct-strip) > .container,
  html.ct-phone #grimoire > aside.character.character-open > .container,
  html.ct-phone #grimoire > aside.night-order.open > .container {
    position: absolute !important; inset: 0 !important;
    left: 0 !important; top: 0 !important; width: 100% !important; height: 100% !important;
    max-width: none !important; max-height: none !important;
    transform: none !important; margin: 0 !important; border-radius: 0 !important;
    display: flex !important; flex-direction: column !important;
    overflow: hidden !important; container-type: normal !important;
  }
  html.ct-phone #left aside.tab.open:not(.ct-strip) > .container > section,
  html.ct-phone #grimoire > aside.character.character-open > .container > section,
  html.ct-phone #grimoire > aside.night-order.open > .container > section {
    flex: 1 1 auto !important; min-height: 0 !important; max-height: none !important;
    height: auto !important; width: 100% !important;
    overflow-y: auto !important; -webkit-overflow-scrolling: touch;
  }
  html.ct-phone aside.open > .container > footer,
  html.ct-phone aside.character-open > .container > footer { flex: 0 0 auto !important; }

  /* Text chat: thread tabs on top, messages fill the middle, typing box at the bottom. */
  html.ct-phone #tab-text > section {
    display: flex !important; flex-direction: column !important; overflow: hidden !important;
  }
  html.ct-phone #tab-text .messages { flex: 1 1 auto !important; min-height: 0 !important; max-height: none !important; overflow-y: auto !important; }
  html.ct-phone #tab-text .spacer { display: none !important; }
  /* Who you're messaging: a row of labelled chips (Public, Storyteller, neighbours…). */
  html.ct-phone #tab-text ul.tabs {
    flex: 0 0 auto !important; justify-content: flex-start !important; gap: 6px;
    overflow-x: auto !important; overflow-y: hidden !important; padding: 8px 8px 8px !important;
    border-bottom: 1px solid rgba(255,255,255,.12) !important; scrollbar-width: none;
  }
  html.ct-phone #tab-text ul.tabs::-webkit-scrollbar { display: none; }
  html.ct-phone #tab-text ul.tabs li {
    flex: 0 0 auto !important; max-width: none !important; border: 0 !important;
    align-items: center; gap: 6px; padding: 7px 12px !important; border-radius: 999px;
    background: rgba(255,255,255,.08); color: #eee; font-size: 15px; line-height: 1;
  }
  html.ct-phone #tab-text ul.tabs li.active { background: rgba(255,173,0,.2) !important; color: #ffad00 !important; box-shadow: inset 0 0 0 1px #ffad00; }
  html.ct-phone #tab-text ul.tabs li span,
  html.ct-phone #tab-text ul.tabs li span.system { max-width: 140px !important; padding: 0 !important; }
  html.ct-phone #tab-text ul.tabs li em { width: auto !important; padding: 0 !important; text-shadow: none !important;
    background: #e33; color: #fff !important; border-radius: 999px; min-width: 18px; font-size: 12px !important; text-align: center; }
  html.ct-phone #tab-text ul.tabs li em:empty { display: none !important; }
  html.ct-phone #tab-text .messages { padding: 8px 12px !important; font-size: 16px; }
  html.ct-phone #tab-text .messages label { margin: 0 0 6px; }
  html.ct-phone #tab-text form.prompt { padding: 8px !important; gap: 8px; }
  html.ct-phone #tab-text form.prompt { flex: 0 0 auto !important; }
  html.ct-phone #tab-text input[name=message] { font-size: 16px !important; } /* stops iOS zooming in */

  /* NPCs and Bluffs sit in the space under the circle (NPCs, then Bluffs below them).
     Opening Chat, Voice or any other panel slides over them; close it to see them again. */
  html.ct-phone #left aside.tab.ct-strip {
    visibility: visible !important; position: fixed !important;
    left: 0 !important; right: 0 !important; width: auto !important;
    height: var(--ct-strip-h) !important; max-height: none !important;
    transform: none !important; transition: none !important; z-index: 65 !important;
    display: flex !important; align-items: center !important; justify-content: center !important;
    padding: 0 !important; line-height: 1 !important; box-sizing: border-box !important;
    background: none !important;
  }
  html.ct-phone #left aside.tab.ct-strip-npcs { top: var(--ct-npcs-top) !important; }
  html.ct-phone #left aside.tab.ct-strip-bluffs { top: var(--ct-bluffs-top) !important; }
  html.ct-phone #left aside.tab.ct-strip > .container {
    position: static !important; left: auto !important; top: auto !important;
    width: auto !important; height: 100% !important; flex: 1 1 auto !important;
    transform: none !important; margin: 0 !important; padding: 0 !important;
    background: none !important; border: 0 !important; box-shadow: none !important;
    display: flex !important; align-items: center !important; container-type: normal !important;
  }
  html.ct-phone #left aside.tab.ct-strip > .container > section { padding: 0 !important; margin: 0 !important; height: auto !important; }
  html.ct-phone #left aside.tab.ct-strip > .container > section > ul {
    display: flex !important; flex-direction: row !important; flex-wrap: nowrap !important;
    gap: 8px !important; align-items: center !important; margin: 0 !important; padding: 0 !important;
  }
  html.ct-phone #left aside.tab.ct-strip > .container > section > ul > li {
    flex: 0 0 auto !important; width: var(--ct-token) !important;
    height: var(--ct-token) !important; padding: 0 !important; margin: 0 !important;
  }
  html.ct-phone #left aside.tab.ct-strip > .container > section > ul > li > .token { width: 100% !important; height: 100% !important; }
  /* A token's own menu (e.g. "Remove Fabled") opens above everything else. */
  html.ct-phone #left aside.tab.ct-strip:has(li.menu-open) { z-index: 66 !important; }
  html.ct-phone #left aside.tab.ct-strip li.menu-open > ul.menu { background: rgba(0,0,0,.92) !important; font-size: 16px; z-index: 5; }

  /* Top-right controls (sound, mic, users, cog menu): hidden up top on phones and shown
     in the panel area when you tap Settings in the app's bar. Game notifications stay. */
  html.ct-phone:not(.ct-settings) #controls > :not(#notifications) { display: none !important; }
  html.ct-phone:not(.ct-settings) #controls { padding-right: 0 !important; }
  html.ct-phone.ct-settings #controls {
    position: fixed !important; inset: var(--ct-dock) 0 0 0 !important;
    z-index: 70 !important; display: flex !important; flex-wrap: wrap !important;
    align-content: flex-start !important; justify-content: flex-start !important;
    gap: 10px !important; padding: 12px 12px 16px !important; min-height: 0 !important;
    overflow-y: auto !important; text-align: left !important;
    background: var(--ct-panel-bg);
    border-top: 2px solid rgba(173, 127, 225, .55);
    box-shadow: 0 -6px 18px rgba(0, 0, 0, .6);
    font-size: 17px;
  }
  /* Sound / mic / user list become big round buttons in a row. */
  html.ct-phone.ct-settings #controls > .icon:not(#notifications) {
    min-height: 48px; padding: 0 16px !important; gap: 18px !important;
    border-radius: 999px; background: rgba(255,255,255,.08); font-size: 22px;
  }
  html.ct-phone.ct-settings #controls > .icon svg { width: 26px; height: 26px; }
  html.ct-phone.ct-settings #controls > .icon.chat:empty { display: none !important; }
  /* The cog's menu, always open, full width underneath. */
  html.ct-phone.ct-settings #controls > .menu {
    position: static !important; transform: none !important; transition: none !important;
    width: 100% !important; flex: 1 0 100% !important; pointer-events: all !important; order: 10;
  }
  html.ct-phone.ct-settings #controls > .menu > svg { display: none !important; }
  html.ct-phone.ct-settings #controls > .menu ul { border-radius: 12px !important; }
  html.ct-phone.ct-settings #controls > .menu ul li:not(.tabs) { padding: 10px 12px !important; font-size: 17px; }
  html.ct-phone.ct-settings #controls > .menu ul li.tabs svg { height: 30px !important; padding: 8px 0 !important; }
  html.ct-phone.ct-settings #controls > .menu ul li em { display: none !important; } /* keyboard shortcuts */

  /* The game-status box sits at the bottom right; hide it while a panel is docked. */
  html.ct-phone.ct-docked #version { display: none !important; }
  `;

  const style = document.createElement('style');
  style.id = 'ct-phone-layout';
  style.textContent = CSS;
  const addStyle = () => { if (!style.isConnected) (document.head || document.documentElement).appendChild(style); };
  addStyle();

  // ----- Panels -----
  const PANELS = {
    text:       () => document.getElementById('tab-text')?.closest('aside'),
    voice:      () => document.getElementById('tab-chat')?.closest('aside'),
    character:  () => document.getElementById('tab-character')?.closest('aside'),
    firstnight: () => document.getElementById('tab-firstnight')?.closest('aside'),
    othernight: () => document.getElementById('tab-othernight')?.closest('aside'),
  };
  // Shown as fixed strips under the circle instead of in the panel area.
  const STRIPS = {
    npcs:   () => document.getElementById('tab-npcs')?.closest('aside'),
    bluffs: () => document.getElementById('tab-bluffs')?.closest('aside'),
  };
  const STRIP_H = 72;
  const isOpen = (name, aside = PANELS[name]()) =>
    !!aside && (aside.classList.contains('open') || aside.classList.contains('character-open'));
  const openPanel = () => document.documentElement.classList.contains('ct-settings')
    ? 'settings' : (Object.keys(PANELS).find(n => isOpen(n)) || null);
  const clickLabel = aside => aside?.querySelector(':scope > .label')?.click();

  // Night 1 and Day 1 use the First Night sheet; from Night 2 on, Other Nights.
  const nightSheet = () => {
    try {
      const g = JSON.parse(localStorage.getItem('game') || '{}');
      if (g.isRunning && (g.phase || 0) >= 3) return 'othernight';
    } catch (e) {}
    return 'firstnight';
  };

  const wait = ms => new Promise(r => setTimeout(r, ms));
  // The game focuses the chat box whenever the chat opens, which pops the keyboard up.
  // Undo that for a moment after the app opens a panel, unless you tapped the box yourself.
  let suppressUntil = 0, lastTouch = 0;
  const blurTyping = () => {
    suppressUntil = Date.now() + 1200;
    const a = document.activeElement;
    if (a && /INPUT|TEXTAREA/.test(a.tagName)) a.blur();
  };
  document.addEventListener('touchstart', () => { lastTouch = Date.now(); }, true);
  document.addEventListener('focusin', e => {
    if (Date.now() < suppressUntil && Date.now() - lastTouch > 600 && /INPUT|TEXTAREA/.test(e.target.tagName)) {
      e.target.blur();
    }
  }, true);

  // The game's right-hand sheets step closed → peek → open on each tap of their label,
  // so tap until the panel is in the state we want.
  const isPeek = aside => !!aside && (aside.classList.contains('mid') || aside.classList.contains('character-mid'));
  async function setOpen(name, want) {
    for (let i = 0; i < 3; i++) {
      const aside = PANELS[name]();
      if (!aside) return;
      const open = isOpen(name, aside);
      if (want ? open : (!open && !isPeek(aside))) return;
      clickLabel(aside);
      await wait(70);
    }
  }

  const root = document.documentElement;
  const settingsOpen = () => root.classList.contains('ct-settings');

  async function show(name) {
    if (name === 'night') name = isOpen('firstnight') || isOpen('othernight') ? null : nightSheet();
    if (name === 'night-swap') name = isOpen('firstnight') ? 'othernight' : 'firstnight';
    const current = openPanel();
    blurTyping();
    if (current === 'settings') root.classList.remove('ct-settings');
    else if (current) await setOpen(current, false);
    if (name === 'settings' && current !== 'settings') {
      root.classList.add('ct-settings');
    } else if (name && name !== current) {
      await setOpen(name, true);
      if (name === 'text') blurTyping(); // don't pop the keyboard up until you tap the box
    }
    try { localStorage.setItem('ct-last-panel', openPanel() || 'none'); } catch (e) {}
    report();
    return openPanel() || '';
  }

  // When you arrive at a table, fill the space under the circle with the panel you
  // used last time (Chat the first time), so it's never just empty.
  let restored = false;
  function restoreOnce() {
    if (restored || !document.documentElement.classList.contains('ct-phone') || !PANELS.text()) return;
    restored = true;
    if (openPanel()) return;
    let want = 'text';
    try { want = localStorage.getItem('ct-last-panel') || 'text'; } catch (e) {}
    if (want === 'firstnight' || want === 'othernight') want = 'night';
    if (want === 'settings' || want === 'bluffs') want = 'text';
    if (want !== 'none') setTimeout(() => { if (!openPanel()) show(want); }, 400);
  }

  // The page's background texture, so docked panels can reuse it.
  function syncTexture() {
    const tint = document.getElementById('ct-tray-tint') || Object.assign(document.createElement('div'), { id: 'ct-tray-tint' });
    if (!tint.isConnected && document.body) document.body.appendChild(tint);
    const img = document.body && getComputedStyle(document.body).backgroundImage;
    if (img && img !== 'none') document.documentElement.style.setProperty('--ct-texture', img);
  }

  // ----- Sizes -----
  let sizedWidth = 0, tallest = 0, stripKey = '';
  function layout() {
    const phone = matchMedia('(orientation: portrait)').matches && innerWidth < 700;
    const root = document.documentElement;
    root.classList.toggle('ct-phone', phone);
    if (!phone) return;
    const w = innerWidth, h = innerHeight;
    // Size the circle from the full screen height, not the shorter one while the keyboard
    // is up, so it keeps its shape (the panel just covers its lower half while you type).
    if (w !== sizedWidth) { sizedWidth = w; tallest = 0; }
    tallest = Math.max(tallest, h);
    // The circle needs roughly a square the width of the screen.
    const top = Math.round(Math.min(w + 24, tallest * 0.62));
    // With the keyboard up the screen gets short: let the panel cover the lower circle.
    // NPCs and Bluffs: one row each, stacked under the circle, behind any open panel.
    const strips = Object.keys(STRIPS).filter(n => STRIPS[n]());
    let y = top + 6;
    let most = 1;
    for (const n of strips) {
      root.style.setProperty('--ct-' + n + '-top', y + 'px');
      y += STRIP_H;
      most = Math.max(most, STRIPS[n]().querySelectorAll('section > ul > li').length);
    }
    // Tokens shrink if a row has a lot of them, so they always fit across the screen.
    const token = Math.min(STRIP_H - 8, Math.floor((w - 20) / most) - 8);
    root.style.setProperty('--ct-token', token + 'px');
    root.style.setProperty('--ct-strip-h', STRIP_H + 'px');
    stripKey = strips.join(',') + ':' + strips.reduce((a, n) => a + Math.max(1, STRIPS[n]().querySelectorAll('section > ul > li').length), 0);
    // Panels start right under the circle (covering the NPCs/Bluffs while open). With the
    // keyboard up the screen is short, so the panel may also cover the lower circle.
    const dock = Math.max(0, Math.min(top, h - 200));
    root.style.setProperty('--ct-top', top + 'px');
    root.style.setProperty('--ct-dock', dock + 'px');
    if (scrollY || scrollX) scrollTo(0, 0);
  }

  // ----- Tell the app what's open (for the bottom bar) -----
  // botc.app treats a swipe up/down anywhere as "raise/lower hand". Its own panels stop
  // the swipe from reaching the page; do the same for the controls we moved into the
  // Settings panel, so scrolling it doesn't raise your hand.
  const stop = e => e.stopPropagation();
  function guardSwipes() {
    const c = document.getElementById('controls');
    if (c && !c.__ctGuarded) {
      c.__ctGuarded = true;
      c.addEventListener('touchstart', stop, { passive: true });
      c.addEventListener('touchend', stop, { passive: true });
    }
  }

  // In the strips, iOS's delayed "click" after a tap can land on the board behind (the game
  // reshuffles the bluffs panel on hover). So a tap on a token or token menu clicks it directly.
  function directTaps(aside) {
    if (aside.__ctTaps) return;
    aside.__ctTaps = true;
    let sx = 0, sy = 0;
    aside.addEventListener('touchstart', e => {
      const t = e.touches[0]; sx = t.clientX; sy = t.clientY;
    }, { capture: true, passive: true });
    aside.addEventListener('touchend', e => {
      const t = e.changedTouches[0];
      if (!t || Math.hypot(t.clientX - sx, t.clientY - sy) > 10) return; // a drag, not a tap
      const target = e.target.closest('ul.menu li, .token');
      if (!target) return;
      e.preventDefault();
      target.dispatchEvent(new MouseEvent('click', { bubbles: true, cancelable: true, view: window }));
    }, { capture: true, passive: false });
  }

  let last = '';
  function report() {
    addStyle();
    guardSwipes();
    syncTexture();
    for (const n of Object.keys(STRIPS)) {
      const aside = STRIPS[n]();
      if (aside && !aside.classList.contains('ct-strip')) aside.classList.add('ct-strip', 'ct-strip-' + n);
      if (aside) directTaps(aside);
    }
    const ss = Object.keys(STRIPS).filter(n => STRIPS[n]());
    const key = ss.join(',') + ':' + ss.reduce((a, n) => a + Math.max(1, STRIPS[n]().querySelectorAll('section > ul > li').length), 0);
    if (key !== stripKey) layout();
    if (settingsOpen() && Object.keys(PANELS).some(n => isOpen(n))) root.classList.remove('ct-settings');
    const open = openPanel();
    document.documentElement.classList.toggle('ct-docked', !!open);
    const textAside = PANELS.text();
    const unread = textAside
      ? [...textAside.querySelectorAll(':scope > .label em')].reduce((s, e) => s + (parseInt(e.textContent, 10) || 0), 0)
      : 0;
    const available = Object.keys(PANELS).filter(n => PANELS[n]());
    const state = JSON.stringify({ open, unread, available, inGame: !!document.getElementById('grimoire') });
    restoreOnce();
    if (state !== last) {
      last = state;
      window.webkit?.messageHandlers?.ctState?.postMessage(state);
    }
  }

  let queued = false;
  const observer = new MutationObserver(() => {
    if (queued) return;
    queued = true;
    requestAnimationFrame(() => { queued = false; report(); });
  });
  const start = () => {
    observer.observe(document.body, { subtree: true, childList: true, attributes: true, attributeFilter: ['class'], characterData: true });
    layout(); report();
  };
  if (document.body) start(); else addEventListener('DOMContentLoaded', start);
  addEventListener('resize', layout);
  visualViewport?.addEventListener('resize', layout);
  document.addEventListener('focusin', () => setTimeout(layout, 50));
  document.addEventListener('focusout', () => setTimeout(layout, 50));

  window.__ct = { show, layout, report, openPanel };
})();
