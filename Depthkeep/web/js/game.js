import * as THREE from '../vendor/three.module.js';
import { World } from './world.js';
import { Horde } from './enemies.js';
import { Input } from './input.js';
import { UI } from './ui.js';
import { BLOCK, BLOCK_META, TOOLS } from './blocks.js';
import { createAtlasTexture } from './textures.js';
import { ViewModel } from './viewmodel.js';
import { hasSave, loadSave, writeSave } from './save.js';

const DAY_LEN = 120; // seconds full cycle
const NIGHT_START = 0.55;
const NIGHT_END = 0.92;

export class Game {
  constructor(canvas) {
    this.canvas = canvas;
    this.hp = 100;
    this.energy = 100;
    this.fps = 60;
    this.time = 0.15; // 0-1 day cycle
    this.isNight = false;
    this.wavePending = 1;
    this.running = false;
    this.targetName = '';
    this.mineProgress = 0;
    this.ammo = 120;
    this.distanceMin = 0;
    this.distanceMax = 8;
    this.hotIndex = 0;
    this.hotbar = [
      { kind: 'tool', id: 'stone_pick', count: 1 },
      { kind: 'tool', id: 'pistol', count: 1 },
      { kind: 'block', id: BLOCK.TORCH, count: 16 },
      { kind: 'block', id: BLOCK.PLANK, count: 32 },
      { kind: 'block', id: BLOCK.BRICK, count: 24 },
      { kind: 'block', id: BLOCK.COBBLE, count: 16 },
    ];
    this.inventory = [
      { kind: 'block', id: BLOCK.WOOD, count: 12 },
      { kind: 'block', id: BLOCK.STONE, count: 20 },
      { kind: 'block', id: BLOCK.PLANK, count: 16 },
      { kind: 'block', id: BLOCK.DIRT, count: 16 },
      { kind: 'block', id: BLOCK.IRON, count: 6 },
      { kind: 'block', id: BLOCK.SAND, count: 8 },
    ];
    this.pos = new THREE.Vector3(8, 20, 18);
    this.velY = 0;
    this.yaw = Math.PI;
    this.pitch = 0.1;
    this.onGround = false;

    this.renderer = new THREE.WebGLRenderer({ canvas, antialias: true });
    this.renderer.setPixelRatio(Math.min(devicePixelRatio, 2));
    this.renderer.setSize(innerWidth, innerHeight, false);
    this.renderer.outputColorSpace = THREE.SRGBColorSpace;
    this.renderer.toneMapping = THREE.ACESFilmicToneMapping;
    this.renderer.toneMappingExposure = 1.25;
    this.renderer.setClearColor(0x5a6f88);

    this.scene = new THREE.Scene();
    this.scene.fog = new THREE.FogExp2(0x5a6f88, 0.012);

    this.camera = new THREE.PerspectiveCamera(72, innerWidth / innerHeight, 0.05, 220);
    this.scene.add(this.camera);

    this.sun = new THREE.DirectionalLight(0xffe2c4, 1.35);
    this.sun.position.set(60, 70, 30);
    this.scene.add(this.sun);
    this.hemi = new THREE.HemisphereLight(0x9eb6d8, 0x4a3a28, 0.7);
    this.scene.add(this.hemi);
    this.ambient = new THREE.AmbientLight(0x6a7a90, 0.55);
    this.scene.add(this.ambient);
    this.lantern = new THREE.PointLight(0xffcc88, 0.9, 14);
    this.camera.add(this.lantern);
    this.scene.add(this.camera);

    this.atlas = createAtlasTexture(THREE);
    this.world = new World(this.scene, 1337, this.atlas.texture);
    this.horde = new Horde(this.scene, this.world);
    this.view = new ViewModel(this.camera);
    this.input = new Input();
    this.ui = new UI(this);
    this.input.requestPointerLock(canvas);

    this._frames = 0;
    this._fpsT = 0;
    this._playerHitAcc = 0;
    this._keepHitAcc = 0;

    window.addEventListener('resize', () => this._resize());
    document.getElementById('btnPlay').addEventListener('click', () => this.startNew());
    document.getElementById('btnContinue').addEventListener('click', () => this.continueSave());
    document.getElementById('btnCloseMenu').addEventListener('click', () => this.ui.toggleMenu(false));
    document.getElementById('btnSave').addEventListener('click', () => {
      this.save();
      this.ui.toast('Saved');
    });

    this.ui.showTitle(hasSave());
  }

  startNew() {
    this._resetSceneWorld(1337 + Math.floor(Math.random() * 9999));
    this.hp = 100;
    this.energy = 100;
    this.time = 0.18;
    this.wavePending = 1;
    this.isNight = false;
    this.hotIndex = 0;
    this.ammo = 120;
    this.hotbar = [
      { kind: 'tool', id: 'stone_pick', count: 1 },
      { kind: 'tool', id: 'pistol', count: 1 },
      { kind: 'block', id: BLOCK.TORCH, count: 16 },
      { kind: 'block', id: BLOCK.PLANK, count: 32 },
      { kind: 'block', id: BLOCK.BRICK, count: 24 },
      { kind: 'block', id: BLOCK.COBBLE, count: 16 },
    ];
    this.inventory = [
      { kind: 'block', id: BLOCK.WOOD, count: 12 },
      { kind: 'block', id: BLOCK.STONE, count: 20 },
      { kind: 'block', id: BLOCK.PLANK, count: 16 },
      { kind: 'block', id: BLOCK.DIRT, count: 16 },
      { kind: 'block', id: BLOCK.IRON, count: 6 },
      { kind: 'block', id: BLOCK.SAND, count: 8 },
    ];
    const k = this.world.keepPos;
    this.world.updateAround(k.x, k.z);
    const sy = this.world.surfaceY(k.x, k.z + 6) + 2;
    this.pos.set(k.x + 0.5, sy, k.z + 6.5);
    this.yaw = Math.PI;
    this.pitch = 0.1;
    this.velY = 0;
    this.running = true;
    this._last = 0;
    this.ui.renderHotbar();
    this.ui.showGame();
    this.ui.banner('Defend the Keep Core. Dig by day. Survive the night.');
    this._loop(performance.now());
  }

  _resetSceneWorld(seed) {
    if (this.world?.root) this.scene.remove(this.world.root);
    if (this.horde?.group) this.scene.remove(this.horde.group);
    this.horde?.clear?.();
    this.world = new World(this.scene, seed, this.atlas.texture);
    this.horde = new Horde(this.scene, this.world);
  }

  continueSave() {
    const data = loadSave();
    if (!data) {
      this.startNew();
      return;
    }
    this._resetSceneWorld(data.seed || 1337);
    this.world.loadChunks(data.chunks);
    this.world.keepPos = data.keepPos || this.world.keepPos;
    this.world.keepHp = data.keepHp ?? 100;
    this.world.keepMax = data.keepMax ?? 100;
    this.horde.load(data.horde);
    this.hp = data.hp ?? 100;
    this.energy = data.energy ?? 100;
    this.time = data.time ?? 0.2;
    this.wavePending = data.wavePending ?? 1;
    this.ammo = data.ammo ?? 120;
    this.hotbar = data.hotbar || this.hotbar;
    this.inventory = data.inventory || this.inventory;
    this.hotIndex = data.hotIndex || 0;
    this.pos.fromArray(data.pos || [8, 20, 18]);
    this.yaw = data.yaw ?? Math.PI;
    this.pitch = data.pitch ?? 0.1;
    this.world.updateAround(this.pos.x, this.pos.z);
    this.running = true;
    this._last = 0;
    this.ui.showGame();
    this.ui.renderHotbar();
    this.ui.banner('Welcome back, keeper.');
    this._loop(performance.now());
  }

  save() {
    writeSave({
      seed: this.world.seed,
      chunks: this.world.serializeChunks(),
      keepPos: this.world.keepPos,
      keepHp: this.world.keepHp,
      keepMax: this.world.keepMax,
      horde: this.horde.serialize(),
      hp: this.hp,
      energy: this.energy,
      time: this.time,
      wavePending: this.wavePending,
      ammo: this.ammo,
      hotbar: this.hotbar,
      inventory: this.inventory,
      hotIndex: this.hotIndex,
      pos: this.pos.toArray(),
      yaw: this.yaw,
      pitch: this.pitch,
    });
  }

  selected() {
    return this.hotbar[this.hotIndex] || null;
  }

  selectedLabel() {
    const s = this.selected();
    if (!s) return 'Bare Hands';
    if (s.kind === 'tool') {
      const t = Object.values(TOOLS).find((x) => x.id === s.id);
      if (!t) return s.id;
      if (t.ammo) return `${t.name} ${Math.min(30, this.ammo)}/${this.ammo}`;
      return t.name;
    }
    return BLOCK_META[s.id]?.name || 'Block';
  }

  toolStats() {
    const s = this.selected();
    if (s?.kind === 'tool') {
      const t = Object.values(TOOLS).find((x) => x.id === s.id);
      if (t) return t;
    }
    return TOOLS.HAND;
  }

  countItem(cost) {
    if (cost.type === 'block') {
      let n = 0;
      for (const it of this.inventory) if (it.kind === 'block' && it.id === cost.id) n += it.count;
      for (const it of this.hotbar) if (it?.kind === 'block' && it.id === cost.id) n += it.count;
      return n;
    }
    return 0;
  }

  consumeCost(cost) {
    let need = cost.count;
    const pools = [this.inventory, this.hotbar];
    for (const pool of pools) {
      for (let i = pool.length - 1; i >= 0 && need > 0; i--) {
        const it = pool[i];
        if (!it || it.kind !== 'block' || it.id !== cost.id) continue;
        const take = Math.min(need, it.count);
        it.count -= take;
        need -= take;
        if (it.count <= 0) {
          if (pool === this.hotbar) pool[i] = null;
          else pool.splice(i, 1);
        }
      }
    }
    this.hotbar = this.hotbar.map((x) => x); // keep length
    while (this.hotbar.length < 6) this.hotbar.push(null);
    this.ui.renderHotbar();
    return need <= 0;
  }

  addItem(item) {
    if (item.kind === 'tool') {
      this.inventory.push({ ...item });
      // equip to first empty / replace hand
      const empty = this.hotbar.findIndex((s) => !s || (s.kind === 'tool' && s.id === 'hand'));
      if (empty >= 0) this.hotbar[empty] = { ...item };
      return;
    }
    const stack = this.inventory.find((x) => x.kind === 'block' && x.id === item.id);
    if (stack) stack.count += item.count;
    else this.inventory.push({ ...item });
    const h = this.hotbar.find((x) => x?.kind === 'block' && x.id === item.id);
    if (h) h.count += item.count;
    else {
      const empty = this.hotbar.findIndex((s) => !s);
      if (empty >= 0) this.hotbar[empty] = { ...item };
    }
  }

  canCraft(recipe) {
    return recipe.cost.every((c) => this.countItem(c) >= c.count);
  }

  craft(recipe) {
    if (!this.canCraft(recipe)) return false;
    for (const c of recipe.cost) this.consumeCost(c);
    if (recipe.result.type === 'keepHeal') {
      this.world.keepHp = Math.min(this.world.keepMax, this.world.keepHp + recipe.result.count);
    } else if (recipe.result.type === 'tool') {
      this.addItem({ kind: 'tool', id: recipe.result.id, count: 1 });
    } else {
      this.addItem({ kind: 'block', id: recipe.result.id, count: recipe.result.count });
    }
    return true;
  }

  _resize() {
    const w = innerWidth;
    const h = innerHeight;
    this.camera.aspect = w / h;
    this.camera.updateProjectionMatrix();
    this.renderer.setSize(w, h, false);
  }

  _forward() {
    const v = new THREE.Vector3(
      -Math.sin(this.yaw) * Math.cos(this.pitch),
      -Math.sin(this.pitch),
      -Math.cos(this.yaw) * Math.cos(this.pitch),
    );
    return v;
  }

  _right() {
    return new THREE.Vector3(Math.cos(this.yaw), 0, -Math.sin(this.yaw));
  }

  _loop = (now) => {
    if (!this.running) return;
    const last = this._last || now;
    const dt = Math.min(0.05, (now - last) / 1000);
    this._last = now;
    this.update(dt);
    this.renderer.render(this.scene, this.camera);
    requestAnimationFrame(this._loop);
  };

  update(dt) {
    if (this.input.menuPressed) {
      this.input.menuPressed = false;
      this.ui.toggleMenu();
    }
    if (this.input.hotbarKey >= 0) {
      this.hotIndex = this.input.hotbarKey;
      this.input.hotbarKey = -1;
      this.ui.renderHotbar();
    }

    if (!this.ui.menuOpen()) this._control(dt);

    // day/night
    this.time = (this.time + dt / DAY_LEN) % 1;
    const wasNight = this.isNight;
    this.isNight = this.time >= NIGHT_START && this.time <= NIGHT_END;
    if (this.isNight && !wasNight) {
      this.horde.beginNight(this.wavePending);
      this.ui.banner(`NIGHT FALLS — Wave ${this.wavePending}`);
    }
    if (!this.isNight && wasNight) {
      this.horde.endNight();
      this.wavePending += 1;
      this.ui.banner('Dawn. The horde retreats.');
      this.hp = Math.min(100, this.hp + 15);
      this.save();
    }

    // Atmospheric lighting — readable grit by day, moody night
    const dayWave = Math.sin(this.time * Math.PI * 2);
    this.sun.intensity = this.isNight ? 0.12 : 1.1 + dayWave * 0.25;
    this.ambient.intensity = this.isNight ? 0.18 : 0.55;
    this.hemi.intensity = this.isNight ? 0.2 : 0.7;
    const sky = this.isNight ? 0x0a0e18 : 0x5a6f88;
    this.renderer.setClearColor(sky);
    this.scene.fog.color.setHex(sky);
    this.scene.fog.density = this.isNight ? 0.022 : 0.011;
    this.lantern.intensity = this.isNight ? 1.5 : 0.55;
    this.renderer.toneMappingExposure = this.isNight ? 1.05 : 1.3;
    this.view.setTool(this.toolStats());
    const mv = this.input.sampleMove();
    this.view.update(dt, Math.hypot(mv.x, mv.y) > 0.1, this.input.mineHeld && !this.ui.menuOpen());

    this.horde.update(
      dt,
      this.pos,
      (dps, d) => {
        this._playerHitAcc += dps * d;
        if (this._playerHitAcc >= 1) {
          this.hp -= this._playerHitAcc;
          this._playerHitAcc = 0;
        }
      },
      (dps, d) => {
        this._keepHitAcc += dps * d;
        if (this._keepHitAcc >= 1) {
          this.world.keepHp -= this._keepHitAcc;
          this._keepHitAcc = 0;
        }
      },
    );

    if (this.energy < 100) this.energy = Math.min(100, this.energy + dt * 5);
    if (this.hp < 100 && !this.isNight) this.hp = Math.min(100, this.hp + dt * 2);

    if (this.hp <= 0 || this.world.keepHp <= 0) {
      this.running = false;
      this.ui.banner(this.world.keepHp <= 0 ? 'The Keep has fallen.' : 'You were overwhelmed.', 5);
      setTimeout(() => {
        this.ui.showTitle(hasSave());
      }, 2500);
      return;
    }

    this.world.updateAround(this.pos.x, this.pos.z);
    this._updateTarget();
    this.ui.update(dt);

    this._frames++;
    this._fpsT += dt;
    if (this._fpsT >= 0.5) {
      this.fps = Math.round(this._frames / this._fpsT);
      this._frames = 0;
      this._fpsT = 0;
    }

    // autosave periodically
    this._saveT = (this._saveT || 0) + dt;
    if (this._saveT > 20) {
      this._saveT = 0;
      this.save();
    }
  }

  _control(dt) {
    const look = this.input.consumeLook();
    this.yaw -= look.x;
    this.pitch = Math.max(-1.2, Math.min(1.2, this.pitch + look.y));

    const mv = this.input.sampleMove();
    const forward = this._forward();
    const right = this._right();
    const speed = 6.2;
    const wish = new THREE.Vector3(
      (forward.x * mv.y + right.x * mv.x) * speed * dt,
      0,
      (forward.z * mv.y + right.z * mv.x) * speed * dt,
    );

    const tryMove = (dx, dz) => {
      const nx = this.pos.x + dx;
      const nz = this.pos.z + dz;
      const feet = Math.floor(this.pos.y - 0.05);
      const body = Math.floor(this.pos.y + 0.9);
      const solid = (x, y, z) => BLOCK_META[this.world.get(Math.floor(x), y, Math.floor(z))]?.solid;
      if (!solid(nx, feet, this.pos.z) && !solid(nx, body, this.pos.z)) this.pos.x = nx;
      if (!solid(this.pos.x, feet, nz) && !solid(this.pos.x, body, nz)) this.pos.z = nz;
    };
    tryMove(wish.x, 0);
    tryMove(0, wish.z);

    if (this.input.jumpPressed) {
      this.input.jumpPressed = false;
      if (this.onGround) {
        this.velY = 7.5;
        this.onGround = false;
        this.energy = Math.max(0, this.energy - 3);
      }
    }
    this.velY -= 22 * dt;
    this.pos.y += this.velY * dt;
    const ground = this.world.surfaceY(Math.floor(this.pos.x), Math.floor(this.pos.z)) + 1;
    if (this.pos.y <= ground) {
      this.pos.y = ground;
      this.velY = 0;
      this.onGround = true;
    }

    this.camera.position.set(this.pos.x, this.pos.y + 1.6, this.pos.z);
    this.camera.rotation.order = 'YXZ';
    this.camera.rotation.y = this.yaw;
    this.camera.rotation.x = this.pitch;

    // mine / melee / shoot
    if (this.input.mineHeld) {
      const eye = this.camera.position;
      const dir = this._forward();
      const tool = this.toolStats();
      const gun = !!tool.ammo;
      if (gun) {
        if (this.ammo > 0) {
          this._gunCd = (this._gunCd || 0) - dt;
          if (this._gunCd <= 0) {
            this._gunCd = tool.id === 'smg' ? 0.08 : tool.id === 'laser' ? 0.12 : 0.18;
            this.ammo -= 1;
            if (this.horde.tryHit(eye, dir, tool.damage)) {
              this.ui.toast('Hit!');
            }
            // Shoot loot blocks open
            const hit = this.world.raycast(eye, dir, 40);
            if (hit && (hit.id === BLOCK.LOOT || hit.id === BLOCK.LUCKY)) {
              this.world.set(hit.hit.x, hit.hit.y, hit.hit.z, BLOCK.AIR);
              const drops = hit.id === BLOCK.LUCKY
                ? [BLOCK.GOLD, BLOCK.IRON, BLOCK.BRICK]
                : [BLOCK.IRON, BLOCK.COBBLE, BLOCK.PLANK];
              const d = drops[(Math.random() * drops.length) | 0];
              this.addItem({ kind: 'block', id: d, count: 2 + ((Math.random() * 5) | 0) });
              this.ammo += hit.id === BLOCK.LUCKY ? 25 : 10;
              this.ui.toast(`Looted ${BLOCK_META[d].name}!`);
              this.ui.renderHotbar();
            }
          }
        }
      } else if (this.horde.tryHit(eye, dir, tool.damage * dt * 4)) {
        this.energy = Math.max(0, this.energy - dt * 8);
      } else {
        const hit = this.world.raycast(eye, dir, 8);
        if (hit && hit.id !== BLOCK.BEDROCK) {
          this.mineProgress += tool.mine * dt;
          const need = BLOCK_META[hit.id].hard;
          if (this.mineProgress >= need) {
            this.mineProgress = 0;
            if (hit.id === BLOCK.LOOT || hit.id === BLOCK.LUCKY) {
              this.world.set(hit.hit.x, hit.hit.y, hit.hit.z, BLOCK.AIR);
              const d = hit.id === BLOCK.LUCKY ? BLOCK.GOLD : BLOCK.IRON;
              this.addItem({ kind: 'block', id: d, count: 3 + ((Math.random() * 4) | 0) });
              this.ammo += 15;
              this.ui.toast(`Opened ${BLOCK_META[hit.id].name}`);
            } else if (hit.id !== BLOCK.KEEP) {
              const drop = hit.id === BLOCK.GRASS ? BLOCK.DIRT : hit.id;
              this.world.set(hit.hit.x, hit.hit.y, hit.hit.z, BLOCK.AIR);
              if (drop !== BLOCK.LEAVES) this.addItem({ kind: 'block', id: drop, count: 1 });
            } else {
              this.world.keepHp = Math.max(0, this.world.keepHp - 5);
              this.ui.toast('Stop! That is the Keep Core!');
            }
            this.energy = Math.max(0, this.energy - 2);
            this.ui.renderHotbar();
          }
        } else {
          this.mineProgress = 0;
        }
      }
    } else {
      this.mineProgress = 0;
    }

    if (this.input.placePressed) {
      this.input.placePressed = false;
      const s = this.selected();
      if (s?.kind === 'block' && s.count > 0) {
        const hit = this.world.raycast(this.camera.position, this._forward(), 8);
        if (hit) {
          const p = hit.place;
          const blocked =
            Math.floor(this.pos.x) === p.x &&
            (Math.floor(this.pos.y) === p.y || Math.floor(this.pos.y + 1) === p.y) &&
            Math.floor(this.pos.z) === p.z;
          if (!blocked && this.world.set(p.x, p.y, p.z, s.id)) {
            s.count -= 1;
            if (s.count <= 0) this.hotbar[this.hotIndex] = null;
            this.ui.renderHotbar();
            this.energy = Math.max(0, this.energy - 1);
          }
        }
      } else {
        this.ui.toast('Select a block to place');
      }
    }
  }

  _updateTarget() {
    const hit = this.world.raycast(this.camera.position, this._forward(), 8);
    this.targetName = hit ? BLOCK_META[hit.id]?.name || '' : '';
    if (hit) {
      const d = Math.abs(hit.hit.x - Math.floor(this.pos.x))
        + Math.abs(hit.hit.z - Math.floor(this.pos.z));
      this.distanceMin = d;
      this.distanceMax = Math.max(8, d + 4);
    } else {
      this.distanceMin = 0;
      this.distanceMax = 8;
    }
  }
}
