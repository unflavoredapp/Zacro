import * as THREE from "three";
import { World } from "./world.js";
import { Player } from "./player.js";
import { MonsterSystem } from "./monsters.js";
import { UI, blockLookName } from "./ui.js";
import { ViewModel } from "./viewmodel.js";
import { emptyInventory, CATALOG_STATS, ITEMS } from "./blocks.js";
import { unifyItemDefinitions } from "./item-catalog.js";
import { ConstructionProjects } from "./construction-projects.js";
import { XP } from "./leveling.js";
import { getMode } from "./modes.js";
import { hasSave, loadSave, writeSave, clearSave } from "./save.js";
import { getBlockAtlas } from "./textures.js";
import { AtmosphereFX } from "./fx.js";

// One item def feeds craft / inventory / storage / building / drops / worldgen
unifyItemDefinitions();
// Warm grit atlas once (CMZ-inspired procedural tops — original art)
getBlockAtlas();

const canvas = document.getElementById("game");
const isCoarsePointer = window.matchMedia?.("(pointer: coarse)")?.matches
  || "ontouchstart" in window
  || /iPhone|iPad|iPod|Android/i.test(navigator.userAgent || "");
// Phones (esp. WKWebView) report DPR 2–3; keep fill-rate low to avoid hitching
const PIXEL_RATIO_CAP = isCoarsePointer ? 1.0 : 1.5;
const renderer = new THREE.WebGLRenderer({ canvas, antialias: false, powerPreference: "high-performance" });
renderer.setPixelRatio(Math.min(window.devicePixelRatio || 1, PIXEL_RATIO_CAP));
renderer.setSize(window.innerWidth, window.innerHeight, false);
renderer.outputColorSpace = THREE.SRGBColorSpace;

const scene = new THREE.Scene();
// Sky slightly distinct from fog so fading ground doesn't read as empty void
scene.background = new THREE.Color(0x7aa7bc);
// Soft volumetric-feel fog — near enough for forest depth, far enough that load ring holds turf
scene.fog = new THREE.Fog(0x7a9e8e, 38, isCoarsePointer ? 96 : 118);

const camera = new THREE.PerspectiveCamera(70, window.innerWidth / window.innerHeight, 0.08, isCoarsePointer ? 108 : 130);
camera.rotation.order = "YXZ";
scene.add(camera); // required so FPS viewmodel children render
const hemi = new THREE.HemisphereLight(0xc5d8e4, 0x4a3a28, 1.05);
scene.add(hemi);
const sun = new THREE.DirectionalLight(0xffe6c4, 1.2);
sun.position.set(40, 70, 20);
scene.add(sun);
const fill = new THREE.AmbientLight(0x6a7580, 0.38);
scene.add(fill);
const moon = new THREE.DirectionalLight(0x8aa4d0, 0.0);
moon.position.set(-30, 40, -20);
scene.add(moon);
const flash = new THREE.AmbientLight(0xffffff, 0);
scene.add(flash);
// Soft cool rim light for night silhouettes (intensity driven in applySky)
const nightRim = new THREE.DirectionalLight(0x3a4a78, 0.0);
nightRim.position.set(15, 8, -35);
scene.add(nightRim);

const world = new World(scene);
const atmosphere = new AtmosphereFX(scene);
const player = new Player(camera, world);
player.fx = atmosphere;
const monsters = new MonsterSystem(scene, world);
const zombies = monsters; // alias for fire/melee call sites
const projects = new ConstructionProjects();
const ui = new UI(player, projects);
const viewmodel = new ViewModel(camera);

let playing = false;
let dayTime = 0.22; // 0..1
let wasNight = false;
let saveAcc = 0;
let pointerLocked = false;

const lookState = { active: false, id: null, x: 0, y: 0, touch: false };
const joy = {
  active: false,
  id: null,
  ox: 0,
  oy: 0,
  dx: 0,
  dy: 0,
};
/** Last time the player touched look/stick — used to defer chunk hitch while aiming */
let lastInputAt = 0;
function markInput() {
  lastInputAt = performance.now();
}

function resize() {
  const w = window.innerWidth;
  const h = window.innerHeight;
  renderer.setPixelRatio(Math.min(window.devicePixelRatio || 1, PIXEL_RATIO_CAP));
  renderer.setSize(w, h, false);
  camera.aspect = w / h;
  camera.updateProjectionMatrix();
}
window.addEventListener("resize", resize);
window.addEventListener("orientationchange", () => setTimeout(resize, 80));

async function preferLandscape() {
  try {
    const o = screen.orientation;
    if (o?.lock) await o.lock("landscape");
  } catch {
    // Browsers often block lock outside fullscreen; iOS uses Info.plist instead.
  }
}

function isNight() {
  return dayTime > 0.62 || dayTime < 0.18;
}

let lightningT = 0;

function applySky() {
  const night = isNight();
  const dayCol = new THREE.Color(0x6a92a8);
  const fogDay = new THREE.Color(0x7a9e8e);
  const duskCol = new THREE.Color(0xc47a4a);
  const nightCol = new THREE.Color(0x070c14);
  const fogNight = new THREE.Color(0x101828);
  let col = dayCol;
  let fogCol = fogDay;
  if (dayTime > 0.55 && dayTime < 0.7) {
    const t = (dayTime - 0.55) / 0.15;
    col = dayCol.clone().lerp(duskCol, t);
    fogCol = fogDay.clone().lerp(new THREE.Color(0xa86848), t * 0.85);
  } else if (night) {
    // Deep blue-black sky with denser cool fog for forest silhouettes
    col = nightCol;
    fogCol = fogNight;
  }
  scene.background.copy(col);
  scene.fog.color.copy(fogCol);
  // Day: soft haze past mid-distance; night: closer fog for depth + mood
  // Mobile: tighter fog + camera far cuts draw distance without empty voids
  scene.fog.near = night ? (isCoarsePointer ? 14 : 16) : (isCoarsePointer ? 28 : 36);
  scene.fog.far = night ? (isCoarsePointer ? 78 : 92) : (isCoarsePointer ? 100 : 128);
  const nextFar = isCoarsePointer ? (night ? 90 : 108) : 130;
  if (camera.far !== nextFar) {
    camera.far = nextFar;
    camera.updateProjectionMatrix();
  }
  sun.intensity = night ? 0.02 : 1.15;
  sun.color.setHex(night ? 0x334466 : 0xffe6c4);
  moon.intensity = night ? 0.62 : 0.0;
  moon.color.setHex(0x9bb4e0);
  hemi.intensity = night ? 0.28 : 0.95;
  hemi.color.setHex(night ? 0x1a2840 : 0xc5d8e4);
  hemi.groundColor.setHex(night ? 0x1a120e : 0x4a3a28);
  fill.intensity = night ? 0.12 : 0.22;
  fill.color.setHex(night ? 0x2a3548 : 0x6a7580);
  nightRim.intensity = night ? 0.22 : 0.0;
}

function selectedModeId() {
  const el = document.querySelector('input[name="game-mode"]:checked');
  return el?.value || "survival";
}

function startNew() {
  clearSave();
  const modeId = selectedModeId();
  const mode = getMode(modeId);
  const playBtn = document.getElementById("btn-play");
  playBtn.disabled = true;
  playBtn.textContent = "Carving world…";
  // Yield so the button label paints before heavy generation
  requestAnimationFrame(() => {
    setTimeout(() => {
      world.generate(Math.floor(Math.random() * 100000));
      player.spawnAt(world.spawn);
      // Prefer spawn facing (inside keep); else look toward origin
      player.yaw =
        world.spawn.yaw ?? Math.atan2(-world.spawn.x, -world.spawn.z);
      player.pitch = world.spawn.pitch ?? -0.08;
      player.syncCamera();
      player.applyGameMode(modeId);
      player.level = 1;
      player.xp = 0;
      player._exploreBands = new Set();
      player._pendingLevelUps = 0;
      player._applyLevelStats?.();
      player._syncStorageCapacity?.();
      player.inventory = emptyInventory();
      if (mode.infiniteItems) {
        for (const k of Object.keys(ITEMS)) {
          if (ITEMS[k].place || ITEMS[k].tool) player.inventory[k] = ITEMS[k].stack || 64;
        }
        player.toolBar = ["pick_bloodstone", "axe_bloodstone", "rifle", "laser_rifle", "compass", "grenade", null, null, null, null].map(
          (k) => (k && ITEMS[k] ? k : null)
        );
        player.blockBar = [
          "timber_support_oak",
          "mine_ladder_oak",
          "tent_canvas",
          "firepit_granite",
          "generator_steel",
          "railing_oak",
          "brick",
          "lantern",
          "door",
          "loot",
        ].map((k) => (k && ITEMS[k] ? k : null));
        player.clips = { pistol: 99, shotgun: 99, rifle: 99, smg: 99, lmg: 99, bolt_rifle: 99, laser_rifle: 99 };
      } else {
        // Lv1 pack — 8/10 bag slots free room for early loot; levels expand storage
        Object.assign(player.inventory, {
          dirt: 8,
          wood: 8,
          plank: 8,
          stone: 8,
          brick: 8,
          pick_wood: 1,
          axe: 1,
          pistol: 1,
          ammo: mode.forceDragon ? 48 : 32,
        });
        player.toolBar = ["pick_wood", "axe", "pistol", "compass", null, null, null, null, null, null];
        player.blockBar = ["brick", "dirt", "stone", "wood", "plank", null, null, null, null, null];
        player.clips = { pistol: 12, shotgun: 0, rifle: 0, smg: 0, lmg: 0, bolt_rifle: 0, laser_rifle: 0 };
      }
      console.info(
        `[MYTHRA] mode=${mode.id} · catalog: ${CATALOG_STATS.blocks} blocks · ${CATALOG_STATS.shapes || "?"} shapes · ${CATALOG_STATS.materials} materials · biomes + projects`
      );
      projects.load([]);
      player.activeRow = "tools";
      player.selected = 0;
      player.energy = 100;
      player.nightsSurvived = 0;
      player.blocksMined = 0;
      zombies.clear();
      dayTime = 0.28;
      playBtn.disabled = false;
      playBtn.textContent = "Drop in";
      enterPlay();
      ui.toast(`${mode.label}: ${mode.blurb}`);
    }, 30);
  });
}

function continueSave() {
  const data = loadSave();
  if (!data) return startNew();
  world.load(data.world || { seed: 1 });
  player.load(data.player);
  if (data.gameMode && !data.player?.gameMode) player.applyGameMode(data.gameMode);
  projects.load(data.projects || []);
  world.ensureRadius(player.pos.x, player.pos.z, 2);
  world.rebuildDirty(99);
  dayTime = data.dayTime ?? 0.22;
  zombies.clear();
  enterPlay();
  const mode = getMode(player.gameMode);
  ui.toast(`Welcome back to MYTHRA · ${mode.label}`);
}

function enterPlay() {
  playing = true;
  document.body.classList.add("playing");
  document.getElementById("title-screen").hidden = true;
  document.getElementById("death-screen").hidden = true;
  preferLandscape();
  resize();
  applySky();
}

function persist() {
  writeSave({
    world: world.serialize(),
    player: player.serialize(),
    dayTime,
    gameMode: player.gameMode,
    projects: projects.serialize(),
  });
}

// Title buttons + mode picker
const continueBtn = document.getElementById("btn-continue");
if (hasSave()) continueBtn.hidden = false;
document.getElementById("btn-play").addEventListener("click", startNew);
continueBtn.addEventListener("click", continueSave);
const modeBlurb = document.getElementById("mode-blurb");
document.querySelectorAll('input[name="game-mode"]').forEach((input) => {
  input.addEventListener("change", () => {
    if (modeBlurb) modeBlurb.textContent = getMode(input.value).blurb;
  });
});
if (modeBlurb) modeBlurb.textContent = getMode(selectedModeId()).blurb;
document.getElementById("btn-respawn").addEventListener("click", () => {
  player.spawnAt(world.spawn);
  if (world.spawn.yaw != null) player.yaw = world.spawn.yaw;
  if (world.spawn.pitch != null) player.pitch = world.spawn.pitch;
  player.syncCamera();
  player.health = player.maxHealth;
  player.dead = false;
  document.getElementById("death-screen").hidden = true;
  ui.toast("Back to the keep.");
});

// Desktop look / move
const keys = new Set();
window.addEventListener("keydown", (e) => {
  keys.add(e.code);
  if (!playing) return;
  if (e.code === "Escape" && ui.panelOpen) {
    e.preventDefault();
    ui.hidePanel();
    return;
  }
  if (e.code === "KeyE" || e.code === "Tab") {
    e.preventDefault();
    ui.panelOpen && ui.mode === "craft" ? ui.hidePanel() : ui.showPanel("craft");
    return;
  }
  if (e.code === "KeyC") {
    e.preventDefault();
    ui.panelOpen && ui.mode === "inv" ? ui.hidePanel() : ui.showPanel("inv");
    return;
  }
  if (e.code === "KeyF") {
    e.preventDefault();
    if (!ui.panelOpen) ui.handleInteract();
    return;
  }
  if (ui.panelOpen) return;
  if (e.code === "Digit1") player.selected = 0;
  if (e.code === "Digit2") player.selected = 1;
  if (e.code === "Digit3") player.selected = 2;
  if (e.code === "Digit4") player.selected = 3;
  if (e.code === "Digit5") player.selected = 4;
  if (e.code === "Digit6") player.selected = 5;
  if (e.code === "Digit7") player.selected = 6;
  if (e.code === "Digit8") player.selected = 7;
  if (e.code === "Digit9") player.selected = 8;
  if (e.code === "Digit0") player.selected = 9;
  if (e.code === "Space") player.wantJump = true;
  if (e.code === "KeyQ") {
    player.activeRow = player.activeRow === "tools" ? "blocks" : "tools";
  }
  if (e.code === "ShiftLeft" || e.code === "ShiftRight") player._sprint = true;
});
window.addEventListener("keyup", (e) => {
  keys.delete(e.code);
  if (e.code === "ShiftLeft" || e.code === "ShiftRight") player._sprint = false;
});

canvas.addEventListener("click", () => {
  if (!playing || ui.panelOpen) return;
  if (!("ontouchstart" in window)) canvas.requestPointerLock?.();
});
document.addEventListener("pointerlockchange", () => {
  pointerLocked = document.pointerLockElement === canvas;
});
window.addEventListener("mousemove", (e) => {
  if (!playing || ui.panelOpen) return;
  if (pointerLocked) player.lookDelta(e.movementX, e.movementY);
});
window.addEventListener("mousedown", (e) => {
  if (!playing || ui.panelOpen || "ontouchstart" in window) return;
  if (e.button === 0) {
    player.wantMine = true;
    player.wantFire = true;
  }
  if (e.button === 2) player.wantPlace = true;
});
window.addEventListener("mouseup", (e) => {
  if (e.button === 0) {
    player.wantMine = false;
    player.wantFire = false;
  }
});
window.addEventListener("contextmenu", (e) => e.preventDefault());
window.addEventListener("wheel", (e) => {
  if (!playing || ui.panelOpen) return;
  player.selected = (player.selected + (e.deltaY > 0 ? 1 : -1) + 10) % 10;
});

// Touch controls
const joyEl = document.getElementById("joystick");
const knobEl = document.getElementById("joystick-knob");
const btnMine = document.getElementById("btn-mine");
const btnPlace = document.getElementById("btn-place");
const btnJump = document.getElementById("btn-jump");
const btnUse = document.getElementById("btn-use");

function joyReset(e) {
  if (e && joy.id != null && e.pointerId !== joy.id) return;
  joy.active = false;
  joy.id = null;
  joy.dx = 0;
  joy.dy = 0;
  knobEl.style.transform = "translate(0,0)";
}

function joyOriginFromEvent(e) {
  const rect = joyEl.getBoundingClientRect();
  // Prefer the on-screen stick center; if the finger is far, use touch point as origin
  const cx = rect.left + rect.width / 2;
  const cy = rect.top + rect.height / 2;
  const dist = Math.hypot(e.clientX - cx, e.clientY - cy);
  if (dist <= rect.width * 0.85) {
    joy.ox = cx;
    joy.oy = cy;
  } else {
    joy.ox = e.clientX;
    joy.oy = e.clientY;
  }
}

function applyJoyStick(clientX, clientY) {
  let dx = clientX - joy.ox;
  let dy = clientY - joy.oy;
  const max = 56;
  const len = Math.hypot(dx, dy) || 1;
  if (len > max) {
    dx = (dx / len) * max;
    dy = (dy / len) * max;
  }
  let nx = dx / max;
  let ny = dy / max;
  // Deadzone so tiny finger jitter doesn't crawl the player
  const dead = 0.14;
  const mag = Math.hypot(nx, ny);
  if (mag < dead) {
    nx = 0;
    ny = 0;
  } else {
    const scale = (mag - dead) / (1 - dead);
    nx = (nx / mag) * scale;
    ny = (ny / mag) * scale;
  }
  // Screen up is negative dy → forward (move.z+). Right → strafe right (move.x+).
  joy.dx = nx;
  joy.dy = ny;
  // Visual knob stays relative to the HUD joystick even when origin is the finger
  const rect = joyEl.getBoundingClientRect();
  const kx = Math.max(-max, Math.min(max, clientX - (rect.left + rect.width / 2)));
  const ky = Math.max(-max, Math.min(max, clientY - (rect.top + rect.height / 2)));
  knobEl.style.transform = `translate(${kx}px,${ky}px)`;
}

function capturePointer(e) {
  const el = canvas || document.documentElement;
  try {
    el.setPointerCapture?.(e.pointerId);
  } catch {
    try {
      joyEl.setPointerCapture?.(e.pointerId);
    } catch {
      /* older WebKit */
    }
  }
}

function startJoy(e) {
  e.preventDefault();
  e.stopPropagation();
  markInput();
  // Don't let a leftover look drag steal this finger
  if (lookState.id === e.pointerId) {
    lookState.active = false;
    lookState.id = null;
  }
  joy.active = true;
  joy.id = e.pointerId;
  joyOriginFromEvent(e);
  applyJoyStick(e.clientX, e.clientY);
  capturePointer(e);
}

const ptrOpts = { passive: false };
joyEl.addEventListener("pointerdown", startJoy, ptrOpts);
joyEl.addEventListener(
  "pointermove",
  (e) => {
    if (!joy.active || e.pointerId !== joy.id) return;
    e.preventDefault();
    markInput();
    applyJoyStick(e.clientX, e.clientY);
  },
  ptrOpts
);
joyEl.addEventListener("pointerup", joyReset);
joyEl.addEventListener("pointercancel", joyReset);
joyEl.addEventListener("lostpointercapture", joyReset);

btnMine.addEventListener("pointerdown", (e) => {
  e.preventDefault();
  markInput();
  player.wantMine = true;
  player.wantFire = true;
}, ptrOpts);
btnMine.addEventListener("pointerup", () => {
  player.wantMine = false;
  player.wantFire = false;
});
btnMine.addEventListener("pointercancel", () => {
  player.wantMine = false;
  player.wantFire = false;
});
btnPlace.addEventListener("pointerdown", (e) => {
  e.preventDefault();
  markInput();
  player.wantPlace = true;
}, ptrOpts);
btnJump.addEventListener("pointerdown", (e) => {
  e.preventDefault();
  markInput();
  player.wantJump = true;
}, ptrOpts);
btnUse?.addEventListener("pointerdown", (e) => {
  e.preventDefault();
  markInput();
  if (playing && !ui.panelOpen && !player.dead) ui.handleInteract();
}, ptrOpts);

// Look: right-side drag — capture + preventDefault so iOS doesn't delay / gesture-steal
// Left ~45% of the screen is a virtual move pad (not only the small joystick graphic).
function onLookStart(e) {
  if (!playing || ui.panelOpen) return;
  if (e.target.closest?.("#joystick, #action-pad, #hotbar, #menu-rail, .sheet, .xp-footer")) return;
  const touchLike = e.pointerType === "touch" || isCoarsePointer;
  if (touchLike && e.clientX < window.innerWidth * 0.45) {
    // Whole left side drives movement so you aren't stuck needing a tiny hit target
    startJoy(e);
    return;
  }
  e.preventDefault();
  markInput();
  // Don't let a leftover stick claim steal look
  if (joy.id === e.pointerId) joyReset(e);
  lookState.active = true;
  lookState.id = e.pointerId;
  lookState.touch = touchLike;
  lookState.x = e.clientX;
  lookState.y = e.clientY;
  capturePointer(e);
}
function onLookMove(e) {
  // Virtual left-pad stick
  if (joy.active && e.pointerId === joy.id) {
    e.preventDefault();
    markInput();
    applyJoyStick(e.clientX, e.clientY);
    return;
  }
  if (!lookState.active || e.pointerId !== lookState.id) return;
  e.preventDefault();
  markInput();
  const dx = e.clientX - lookState.x;
  const dy = e.clientY - lookState.y;
  lookState.x = e.clientX;
  lookState.y = e.clientY;
  if (dx === 0 && dy === 0) return;
  // Same axes as desktop pointer-lock: right/down positive → look right/down
  player.lookDelta(dx, dy, lookState.touch);
}
function onLookEnd(e) {
  if (joy.active && e.pointerId === joy.id) {
    joyReset(e);
    return;
  }
  if (e.pointerId === lookState.id) {
    lookState.active = false;
    lookState.id = null;
  }
}
window.addEventListener("pointerdown", onLookStart, ptrOpts);
window.addEventListener("pointermove", onLookMove, ptrOpts);
window.addEventListener("pointerup", onLookEnd);
window.addEventListener("pointercancel", onLookEnd);

// Extra iOS insurance: raw touches with preventDefault (passive:false)
window.addEventListener(
  "touchstart",
  (e) => {
    if (!playing || ui.panelOpen) return;
    if (e.target.closest?.("#joystick, #action-pad, #hotbar, #menu-rail, .sheet")) return;
    e.preventDefault();
  },
  { passive: false, capture: true }
);

let last = performance.now();
function frame(now) {
  const dt = Math.min(0.05, (now - last) / 1000);
  last = now;

  if (playing && !ui.panelOpen && !player.dead) {
    // keyboard / stick move — stick up (screen -y) → forward (+z wish via -joy.dy)
    let mx = 0;
    let mz = 0;
    if (keys.has("KeyW") || keys.has("ArrowUp")) mz += 1;
    if (keys.has("KeyS") || keys.has("ArrowDown")) mz -= 1;
    if (keys.has("KeyA") || keys.has("ArrowLeft")) mx -= 1;
    if (keys.has("KeyD") || keys.has("ArrowRight")) mx += 1;
    if (joy.active) {
      mx += joy.dx;
      mz += -joy.dy;
    }
    player.move.x = mx;
    player.move.z = mz;

    const moving = Math.hypot(mx, mz) > 0.08 || joy.active;
    const looking = lookState.active;
    const inputBusy = looking || moving || performance.now() - lastInputAt < 80;

    // Stand ring first so physics never waits on outer mesh (cuts look/move hitch)
    world.ensureRadius(player.pos.x, player.pos.z, 1, true);
    player.syncCamera();
    player.update(dt);
    player.updateGrenades(dt, monsters);

    // Stream world after physics. Always stream while walking; while only looking,
    // skip outer mesh so turn input stays immediate.
    if (moving || !looking) {
      world.updateChunks(player.pos.x, player.pos.z, player.loadRadius?.() ?? 2);
    }

    dayTime = (dayTime + dt / 180) % 1; // ~3 min full cycle
    const night = isNight();
    if (night && !wasNight) ui.toast("Night falls. Zombies, skeletons, worse…");
    if (!night && wasNight) {
      player.nightsSurvived += 1;
      player.gainXp?.(XP.nightSurvived);
      ui.toast(`Dawn. Nights endured: ${player.nightsSurvived}`);
      player.health = Math.min(player.maxHealth, player.health + 20);
    }
    wasNight = night;
    // Sky/lighting every other frame while turning keeps GPU free for presents
    if (!looking || (frame._skyTick = !frame._skyTick)) applySky();
    player.noteExploreDistance?.();

    // Storm flashes at night
    if (night) {
      lightningT -= dt;
      if (lightningT <= 0) {
        flash.intensity = 1.8;
        lightningT = 4 + Math.random() * 8;
      }
      flash.intensity = Math.max(0, flash.intensity - dt * 6);
    } else {
      flash.intensity = 0;
    }

    if ((player.wantFire || player.wantMine) && (player.holdingGun() || player.holdingExplosive())) {
      if (player.tryFire(monsters)) viewmodel.pulseFire();
    }

    viewmodel.setMode(player.viewMode());
    viewmodel.update(dt, moving, player.yaw);

    // Defer AI / atmosphere slightly while the player is mid-look so turns stay snappy
    if (!looking || !inputBusy) {
      atmosphere.update(dt, player, world);
      monsters.update(dt, player, night);
    } else if ((frame._aiTick = !frame._aiTick)) {
      atmosphere.update(dt, player, world);
      monsters.update(dt, player, night);
    }

    // Look-at label is a no-op in UI today — skip the raycast while turning
    if (!looking) {
      const origin = camera.position;
      const dir = new THREE.Vector3(0, 0, -1).applyQuaternion(camera.quaternion);
      const aim = world.raycast(origin, dir, 7);
      ui.setLookAt(aim ? blockLookName(world.get(aim.x, aim.y, aim.z)) : "");
    }
    ui.update(dt);

    saveAcc += dt;
    if (saveAcc > 8) {
      saveAcc = 0;
      persist();
    }

    if (player.dead) {
      document.getElementById("death-screen").hidden = false;
      document.getElementById("death-msg").textContent =
        `Lv ${player.level} · Distance ${player.distanceFromOrigin()} · nights ${player.nightsSurvived}`;
      persist();
    }
  } else if (playing) {
    // Menu open: keep HUD alive, skip world/AI/physics so craft UI stays smooth
    ui.update(dt);
  }

  // While menus are open, drop to half-rate presents — less GPU fight with DOM
  if (playing && ui.panelOpen) {
    if (!frame._menuSkip) {
      frame._menuSkip = true;
      renderer.render(scene, camera);
    } else {
      frame._menuSkip = false;
    }
  } else {
    frame._menuSkip = false;
    renderer.render(scene, camera);
  }
  requestAnimationFrame(frame);
}

// Lightweight probe for streaming tests / Safari remote debug
window.__mythra = {
  world,
  player,
  projects,
  atmosphere,
  chunkCount: () => world.chunks.size,
  genQueued: () => world._genQueue.length,
  meshQueued: () => world._meshQueue.length,
  gainXp: (n) => player.gainXp(n),
};
window.__depthkeep = window.__mythra;

resize();
requestAnimationFrame(frame);
