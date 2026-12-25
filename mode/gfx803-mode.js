// strata-gfx803: the Performance / Normal choice in the top bar. Kept outside Strata's own page code.
(() => {
  const MODES = {
    performance: ['Performance', 'Our RX 580 kernels are on. Prompts are read faster. Some answers can be worded slightly differently.'],
    normal: ['Normal', 'Stock Strata, without our kernels. Prompts take longer to read.'],
  };
  const css = `
  #gfx803{position:fixed;top:23px;left:50%;transform:translateX(-50%);z-index:30;font-size:13px;font-weight:500;line-height:1.45;color:var(--st-ink)}
  #gfx803 button{font:inherit;color:inherit;cursor:pointer}
  #gfx803 button:focus-visible{outline:2px solid var(--st-focus,#10b981);outline-offset:2px}
  #gfx803 .pill{display:flex;align-items:center;gap:7px;min-height:36px;padding:0 14px;border-radius:999px;border:1px solid color-mix(in srgb,var(--st-ink) 16%,transparent);background:var(--st-surface)}
  #gfx803 .pill svg{width:14px;height:14px}
  #gfx803 .panel{position:absolute;top:44px;left:50%;transform:translateX(-50%);width:min(340px,calc(100vw - 32px));padding:14px;border-radius:16px;border:1px solid color-mix(in srgb,var(--st-ink) 14%,transparent);background:var(--st-surface);box-shadow:0 14px 40px rgb(0 0 0/.3)}
  #gfx803 .panel[hidden]{display:none}
  #gfx803 h2{margin:0 0 10px;font-size:14px}
  #gfx803 .opt{display:block;width:100%;text-align:left;margin:0 0 8px;padding:11px 13px;border-radius:12px;border:1px solid color-mix(in srgb,var(--st-ink) 16%,transparent);background:transparent}
  #gfx803 .opt[aria-checked=true]{border-color:#10b981;background:color-mix(in srgb,#10b981 14%,transparent)}
  #gfx803 .opt b{display:block;font-size:14px}
  #gfx803 .opt span,#gfx803 p{font-weight:400;opacity:.82}
  #gfx803 p{margin:4px 2px 0;font-size:12px}
  @media(max-width:760px){#gfx803{top:13px}}`;
  const el = (tag, props = {}, ...kids) => { const n = Object.assign(document.createElement(tag), props); n.append(...kids); return n; };
  const token = () => document.querySelector('meta[name="strata-token"]')?.content ?? '';
  let state = { mode: 'performance', locked: false };

  const label = el('span');
  const pill = el('button', { type: 'button', className: 'pill' });
  pill.innerHTML = '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M13 2 4 14h7l-1 8 9-12h-7z"/></svg>';
  pill.append(label); pill.setAttribute('aria-haspopup', 'true'); pill.setAttribute('aria-expanded', 'false');
  const note = el('p'); note.setAttribute('role', 'status');
  const NOTE = 'For Qwen 4. A change applies the next time you load the model.';
  const list = el('div'); list.setAttribute('role', 'radiogroup'); list.setAttribute('aria-label', 'Speed mode');
  const options = Object.entries(MODES).map(([id, [name, text]]) => {
    const b = el('button', { type: 'button', className: 'opt' }, el('b', { textContent: name }), el('span', { textContent: text }));
    b.setAttribute('role', 'radio'); b.dataset.mode = id; b.onclick = () => choose(id); list.append(b); return b;
  });
  list.addEventListener('keydown', e => {
    if (!['ArrowDown', 'ArrowUp', 'ArrowLeft', 'ArrowRight'].includes(e.key)) return;
    e.preventDefault(); options[(options.indexOf(document.activeElement) + 1) % options.length].focus();
  });
  const panel = el('div', { className: 'panel', hidden: true }, el('h2', { textContent: 'Speed mode for this card' }), list, note);
  const box = el('div', { id: 'gfx803' }, pill, panel);

  const open = yes => { panel.hidden = !yes; pill.setAttribute('aria-expanded', String(yes)); if (yes) { note.textContent = NOTE; options.find(b => b.dataset.mode === state.mode)?.focus(); } };
  const draw = () => {
    label.textContent = MODES[state.mode][0]; pill.setAttribute('aria-label', `Speed mode: ${MODES[state.mode][0]}`);
    for (const b of options) { b.setAttribute('aria-checked', String(b.dataset.mode === state.mode)); b.disabled = state.locked; }
  };
  async function choose(mode) {
    if (mode === state.mode) return;
    try {
      const r = await fetch('/api/gfx803/mode', { method: 'POST', headers: { 'content-type': 'application/json', 'x-strata-token': token() }, body: JSON.stringify({ mode }) });
      if (!r.ok) throw new Error((await r.json().catch(() => ({})))?.error ?? 'refused');
      state = await r.json(); draw();
      note.textContent = `${MODES[state.mode][0]} saved. Load the model again to use it.`;
    } catch (e) { note.textContent = `The choice was not saved: ${e.message}`; }
  }
  pill.onclick = () => open(panel.hidden);
  document.addEventListener('pointerdown', e => { if (!box.contains(e.target)) open(false); });
  document.addEventListener('keydown', e => { if (e.key === 'Escape' && !panel.hidden) { open(false); pill.focus(); } });
  fetch('/api/gfx803/mode').then(r => r.ok ? r.json() : Promise.reject()).then(s => {
    state = s; draw(); document.head.append(el('style', { textContent: css })); document.body.append(box);
  }).catch(() => {});
})();
