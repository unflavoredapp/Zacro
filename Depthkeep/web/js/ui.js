import { BLOCK, BLOCK_META, RECIPES, TOOLS, cssColor } from './blocks.js';

export class UI {
  constructor(game) {
    this.game = game;
    this.selectedRecipe = RECIPES[0].id;
    this.toastTimer = 0;

    this.els = {
      hud: document.getElementById('hud'),
      touch: document.getElementById('touch'),
      title: document.getElementById('title'),
      menu: document.getElementById('menu'),
      fps: document.getElementById('fps'),
      hpText: document.getElementById('hpText'),
      enText: document.getElementById('enText'),
      hpSeg: document.getElementById('hpSeg'),
      enSeg: document.getElementById('enSeg'),
      depthText: document.getElementById('depthText'),
      targetName: document.getElementById('targetName'),
      timeLabel: document.getElementById('timeLabel'),
      selectedLabel: document.getElementById('selectedLabel'),
      hotbar: document.getElementById('hotbar'),
      toast: document.getElementById('toast'),
      banner: document.getElementById('banner'),
      craftList: document.getElementById('craftList'),
      craftDetail: document.getElementById('craftDetail'),
      packGrid: document.getElementById('packGrid'),
      waveText: document.getElementById('waveText'),
      keepText: document.getElementById('keepText'),
      btnContinue: document.getElementById('btnContinue'),
    };

    this._buildSegments(this.els.hpSeg, 'health');
    this._buildSegments(this.els.enSeg, 'energy');
    this.renderHotbar();
    this.renderCraft();
  }

  _buildSegments(el, kind) {
    el.innerHTML = '';
    for (let i = 0; i < 10; i++) {
      const s = document.createElement('i');
      s.dataset.kind = kind;
      el.appendChild(s);
    }
  }

  showTitle(hasSave) {
    this.game.input.exitPointerLock();
    this.els.title.classList.remove('hidden');
    this.els.hud.classList.add('hidden');
    this.els.touch.classList.add('hidden');
    this.els.menu.classList.add('hidden');
    this.els.btnContinue.classList.toggle('hidden', !hasSave);
  }

  showGame() {
    this.els.title.classList.add('hidden');
    this.els.hud.classList.remove('hidden');
    this.els.touch.classList.remove('hidden');
  }

  toggleMenu(force) {
    const open = force ?? this.els.menu.classList.contains('hidden');
    this.els.menu.classList.toggle('hidden', !open);
    if (open) {
      // Release mouse capture so Craft & Pack controls are clickable.
      this.game.input.exitPointerLock();
      this.renderCraft();
      this.renderPack();
    }
  }

  menuOpen() {
    return !this.els.menu.classList.contains('hidden');
  }

  toast(msg) {
    this.els.toast.textContent = msg;
    this.els.toast.classList.add('show');
    this.toastTimer = 1.6;
  }

  banner(msg, seconds = 3) {
    this.els.banner.textContent = msg;
    this.els.banner.classList.remove('hidden');
    clearTimeout(this._bannerT);
    this._bannerT = setTimeout(() => this.els.banner.classList.add('hidden'), seconds * 1000);
  }

  update(dt) {
    const g = this.game;
    if (this.toastTimer > 0) {
      this.toastTimer -= dt;
      if (this.toastTimer <= 0) this.els.toast.classList.remove('show');
    }
    this.els.fps.textContent = String(g.fps);
    this.els.hpText.textContent = `${Math.round(g.hp)}%`;
    this.els.enText.textContent = `${Math.round(g.energy)}%`;
    this._fill(this.els.hpSeg, g.hp / 10, 'health');
    this._fill(this.els.enSeg, g.energy / 10, 'energy');
    this.els.depthText.textContent = `${g.distanceMin ?? 0}-${g.distanceMax ?? 8} Max`;
    this.els.targetName.textContent = g.targetName || '';
    this.els.timeLabel.textContent = g.isNight ? `Night · Wave ${g.horde.wave}` : 'Day';
    this.els.selectedLabel.textContent = g.selectedLabel();
    this.els.waveText.textContent = `Wave ${g.horde.wave}`;
    this.els.keepText.textContent = `Keep HP ${Math.round(g.world.keepHp)}/${g.world.keepMax}`;
  }

  _fill(el, filled, kind) {
    [...el.children].forEach((c, i) => {
      c.className = i < filled ? `on ${kind}` : '';
    });
  }

  renderHotbar() {
    const g = this.game;
    const bar = this.els.hotbar;
    bar.innerHTML = '';
    for (let i = 0; i < 6; i++) {
      const slot = document.createElement('button');
      slot.type = 'button';
      slot.className = 'slot' + (i === g.hotIndex ? ' active' : '');
      const item = g.hotbar[i];
      if (item) {
        const sw = document.createElement('div');
        sw.className = 'swatch';
        if (item.kind === 'block') sw.style.background = cssColor(item.id);
        else if (item.id.includes('pick')) sw.style.background = '#9ca3af';
        else if (item.id.includes('sword') || item.id.includes('blade')) sw.style.background = '#cbd5e1';
        else if (item.id === 'laser') sw.style.background = 'linear-gradient(135deg,#e8e8e8,#ff6a1a)';
        else if (item.id === 'assault' || item.id === 'smg' || item.id === 'pistol') sw.style.background = '#3f4650';
        else sw.style.background = '#a16207';
        slot.appendChild(sw);
        if (item.kind === 'block') {
          const q = document.createElement('span');
          q.className = 'qty';
          q.textContent = String(item.count);
          slot.appendChild(q);
        }
      }
      slot.addEventListener('click', () => {
        g.hotIndex = i;
        this.renderHotbar();
      });
      bar.appendChild(slot);
    }
  }

  renderPack() {
    const g = this.game;
    const grid = this.els.packGrid;
    grid.innerHTML = '';
    for (const item of g.inventory) {
      const slot = document.createElement('div');
      slot.className = 'slot';
      const sw = document.createElement('div');
      sw.className = 'swatch';
      sw.style.background = item.kind === 'block' ? cssColor(item.id) : '#64748b';
      slot.appendChild(sw);
      const q = document.createElement('span');
      q.className = 'qty';
      q.textContent = item.kind === 'tool' ? 'T' : String(item.count);
      slot.title = item.kind === 'tool' ? (TOOLS[item.id.toUpperCase()]?.name || item.id) : BLOCK_META[item.id]?.name;
      slot.appendChild(q);
      grid.appendChild(slot);
    }
  }

  renderCraft() {
    const g = this.game;
    const list = this.els.craftList;
    list.innerHTML = '';
    const cats = ['materials', 'tools', 'weapons', 'structures'];
    if (!this.craftCat) this.craftCat = 'materials';
    const tabs = document.createElement('div');
    tabs.className = 'craft-tabs';
    for (const cat of cats) {
      const b = document.createElement('button');
      b.type = 'button';
      b.textContent = cat;
      b.className = 'craft-tab' + (this.craftCat === cat ? ' active' : '');
      b.addEventListener('click', () => {
        this.craftCat = cat;
        const first = RECIPES.find((r) => r.category === cat);
        if (first) this.selectedRecipe = first.id;
        this.renderCraft();
      });
      tabs.appendChild(b);
    }
    list.appendChild(tabs);
    for (const r of RECIPES.filter((x) => x.category === this.craftCat)) {
      const row = document.createElement('div');
      row.className = 'craft-item' + (r.id === this.selectedRecipe ? ' active' : '');
      const sw = document.createElement('div');
      sw.className = 'swatch-sm';
      if (r.result.type === 'block') sw.style.background = cssColor(r.result.id);
      else if (r.result.type === 'keepHeal') sw.style.background = '#e0b84a';
      else sw.style.background = '#94a3b8';
      row.appendChild(sw);
      const name = document.createElement('span');
      name.textContent = r.name;
      row.appendChild(name);
      row.addEventListener('click', () => {
        this.selectedRecipe = r.id;
        this.renderCraft();
      });
      list.appendChild(row);
    }

    const recipe = RECIPES.find((x) => x.id === this.selectedRecipe) || RECIPES[0];
    const detail = this.els.craftDetail;
    const can = g.canCraft(recipe);
    detail.innerHTML = `
      <h3>${recipe.name}</h3>
      <p style="color:var(--muted);font-size:13px">${recipe.blurb}</p>
      ${recipe.cost.map((c) => {
        const have = g.countItem(c);
        const label = c.type === 'block' ? BLOCK_META[c.id].name : c.id;
        return `<div class="req ${have >= c.count ? 'ok' : 'bad'}"><span>${label}</span><span>${have}/${c.count}</span></div>`;
      }).join('')}
      <button type="button" class="primary" id="btnCraftNow" style="margin-top:12px;width:100%;padding:10px;font-size:14px" ${can ? '' : 'disabled'}>
        ${can ? 'Craft' : 'Need materials'}
      </button>
    `;
    detail.querySelector('#btnCraftNow')?.addEventListener('click', () => {
      if (g.craft(recipe)) {
        this.toast(`Crafted ${recipe.name}`);
        this.renderCraft();
        this.renderPack();
        this.renderHotbar();
      }
    });
  }
}
