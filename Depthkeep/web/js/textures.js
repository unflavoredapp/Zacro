/**
 * Procedural texture atlas — gritty voxel faces (cracked stone, ores, loot, etc.)
 * Layout: 4 columns × 4 rows of 64px tiles → 256×256 atlas.
 */
export const TILE = 64;
export const ATLAS_COLS = 4;

/** UV tile indices matching BLOCK atlas slots */
export const ATLAS = {
  grassTop: 0,
  grassSide: 1,
  dirt: 2,
  stone: 3,
  sand: 4,
  woodSide: 5,
  woodTop: 6,
  leaves: 7,
  plank: 8,
  brick: 9,
  cobble: 10,
  glass: 11,
  iron: 12,
  gold: 13,
  bedrock: 14,
  keep: 15,
  // extras packed by remapping in getTile — torch/loot reuse keep+iron slots via tint
  loot: 12,
  lucky: 13,
  hell: 3,
};

function mulberry32(a) {
  return function () {
    let t = (a += 0x6d2b79f5);
    t = Math.imul(t ^ (t >>> 15), t | 1);
    t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}

function noise2(rng, x, y) {
  return rng() * 0.5 + ((Math.sin(x * 12.9898 + y * 78.233) * 43758.5453) % 1) * 0.5;
}

function shade(c, f) {
  return [
    Math.max(0, Math.min(255, c[0] * f)),
    Math.max(0, Math.min(255, c[1] * f)),
    Math.max(0, Math.min(255, c[2] * f)),
  ];
}

function fillBase(ctx, x0, y0, base, rng) {
  for (let y = 0; y < TILE; y++) {
    for (let x = 0; x < TILE; x++) {
      const n = 0.85 + noise2(rng, x, y) * 0.3;
      const c = shade(base, n);
      ctx.fillStyle = `rgb(${c[0]|0},${c[1]|0},${c[2]|0})`;
      ctx.fillRect(x0 + x, y0 + y, 1, 1);
    }
  }
}

function cracks(ctx, x0, y0, rng, count = 18) {
  ctx.strokeStyle = 'rgba(0,0,0,0.45)';
  ctx.lineWidth = 1;
  for (let i = 0; i < count; i++) {
    let x = x0 + rng() * TILE;
    let y = y0 + rng() * TILE;
    ctx.beginPath();
    ctx.moveTo(x, y);
    for (let s = 0; s < 4; s++) {
      x += (rng() - 0.5) * 10;
      y += (rng() - 0.5) * 10;
      ctx.lineTo(x, y);
    }
    ctx.stroke();
  }
}

function oreVeins(ctx, x0, y0, color, rng, amount = 14) {
  for (let i = 0; i < amount; i++) {
    const x = x0 + 4 + rng() * (TILE - 8);
    const y = y0 + 4 + rng() * (TILE - 8);
    const r = 1.5 + rng() * 2.5;
    const g = ctx.createRadialGradient(x, y, 0, x, y, r);
    g.addColorStop(0, `rgba(${color[0]},${color[1]},${color[2]},0.95)`);
    g.addColorStop(1, `rgba(${color[0]},${color[1]},${color[2]},0)`);
    ctx.fillStyle = g;
    ctx.fillRect(x - r, y - r, r * 2, r * 2);
  }
}

function drawTile(ctx, index, painter) {
  const col = index % ATLAS_COLS;
  const row = (index / ATLAS_COLS) | 0;
  const x0 = col * TILE;
  const y0 = row * TILE;
  painter(ctx, x0, y0, mulberry32(1000 + index * 97));
}

export function createAtlasTexture(THREE) {
  const size = TILE * ATLAS_COLS;
  const canvas = document.createElement('canvas');
  canvas.width = size;
  canvas.height = size;
  const ctx = canvas.getContext('2d');
  ctx.imageSmoothingEnabled = false;
  ctx.fillStyle = '#222';
  ctx.fillRect(0, 0, size, size);

  drawTile(ctx, ATLAS.grassTop, (c, x, y, rng) => {
    fillBase(c, x, y, [58, 140, 52], rng);
    for (let i = 0; i < 100; i++) {
      c.fillStyle = `rgba(${30 + rng() * 40},${100 + rng() * 60},${30 + rng() * 20},${0.35 + rng() * 0.4})`;
      c.fillRect(x + rng() * TILE, y + rng() * TILE, 1, 2 + rng() * 3);
    }
  });
  drawTile(ctx, ATLAS.grassSide, (c, x, y, rng) => {
    fillBase(c, x, y, [110, 72, 40], rng);
    c.fillStyle = '#4a9a3a';
    c.fillRect(x, y, TILE, 12);
    for (let i = 0; i < 40; i++) {
      c.fillStyle = `rgba(40,120,40,${0.4 + rng() * 0.4})`;
      c.fillRect(x + rng() * TILE, y + rng() * 12, 1, 2);
    }
    cracks(c, x, y + 12, rng, 8);
  });
  drawTile(ctx, ATLAS.dirt, (c, x, y, rng) => {
    fillBase(c, x, y, [92, 58, 32], rng);
    cracks(c, x, y, rng, 10);
  });
  drawTile(ctx, ATLAS.stone, (c, x, y, rng) => {
    fillBase(c, x, y, [95, 95, 102], rng);
    cracks(c, x, y, rng, 22);
  });
  drawTile(ctx, ATLAS.sand, (c, x, y, rng) => {
    fillBase(c, x, y, [210, 190, 120], rng);
    for (let i = 0; i < 40; i++) {
      c.fillStyle = 'rgba(160,140,80,0.35)';
      c.fillRect(x + rng() * TILE, y + rng() * TILE, 2, 1);
    }
  });
  drawTile(ctx, ATLAS.woodSide, (c, x, y, rng) => {
    fillBase(c, x, y, [86, 52, 24], rng);
    for (let i = 0; i < 6; i++) {
      c.strokeStyle = `rgba(40,20,8,${0.3 + rng() * 0.3})`;
      c.beginPath();
      c.moveTo(x + 4 + i * 10, y);
      c.lineTo(x + 6 + i * 10, y + TILE);
      c.stroke();
    }
  });
  drawTile(ctx, ATLAS.woodTop, (c, x, y, rng) => {
    fillBase(c, x, y, [140, 100, 55], rng);
    c.strokeStyle = 'rgba(60,35,15,0.5)';
    for (let r = 6; r < 28; r += 5) {
      c.beginPath();
      c.arc(x + TILE / 2, y + TILE / 2, r, 0, Math.PI * 2);
      c.stroke();
    }
  });
  drawTile(ctx, ATLAS.leaves, (c, x, y, rng) => {
    fillBase(c, x, y, [36, 95, 40], rng);
    for (let i = 0; i < 50; i++) {
      c.fillStyle = `rgba(10,40,10,${0.2 + rng() * 0.5})`;
      c.fillRect(x + rng() * TILE, y + rng() * TILE, 3, 3);
    }
  });
  drawTile(ctx, ATLAS.plank, (c, x, y, rng) => {
    fillBase(c, x, y, [170, 125, 65], rng);
    c.strokeStyle = 'rgba(80,45,15,0.55)';
    for (let i = 0; i < 4; i++) {
      c.beginPath();
      c.moveTo(x, y + 8 + i * 14);
      c.lineTo(x + TILE, y + 8 + i * 14);
      c.stroke();
    }
  });
  drawTile(ctx, ATLAS.brick, (c, x, y, rng) => {
    fillBase(c, x, y, [150, 55, 42], rng);
    c.strokeStyle = 'rgba(40,15,10,0.7)';
    c.lineWidth = 2;
    for (let row = 0; row < 4; row++) {
      const yy = y + row * 16;
      c.strokeRect(x, yy, TILE, 16);
      c.beginPath();
      c.moveTo(x + (row % 2 ? 16 : 32), yy);
      c.lineTo(x + (row % 2 ? 16 : 32), yy + 16);
      c.stroke();
    }
  });
  drawTile(ctx, ATLAS.cobble, (c, x, y, rng) => {
    fillBase(c, x, y, [78, 78, 84], rng);
    for (let i = 0; i < 20; i++) {
      const bx = x + rng() * (TILE - 10);
      const by = y + rng() * (TILE - 10);
      c.strokeStyle = 'rgba(0,0,0,0.4)';
      c.strokeRect(bx, by, 6 + rng() * 8, 5 + rng() * 7);
    }
  });
  drawTile(ctx, ATLAS.glass, (c, x, y, rng) => {
    c.fillStyle = 'rgba(140,190,220,0.35)';
    c.fillRect(x, y, TILE, TILE);
    c.strokeStyle = 'rgba(200,230,255,0.5)';
    c.strokeRect(x + 2, y + 2, TILE - 4, TILE - 4);
  });
  drawTile(ctx, ATLAS.iron, (c, x, y, rng) => {
    fillBase(c, x, y, [90, 92, 98], rng);
    cracks(c, x, y, rng, 12);
    oreVeins(c, x, y, [180, 190, 205], rng, 16);
  });
  drawTile(ctx, ATLAS.gold, (c, x, y, rng) => {
    fillBase(c, x, y, [90, 92, 98], rng);
    cracks(c, x, y, rng, 10);
    oreVeins(c, x, y, [240, 190, 50], rng, 16);
  });
  drawTile(ctx, ATLAS.bedrock, (c, x, y, rng) => {
    fillBase(c, x, y, [28, 28, 32], rng);
    cracks(c, x, y, rng, 30);
  });
  drawTile(ctx, ATLAS.keep, (c, x, y, rng) => {
    fillBase(c, x, y, [200, 155, 40], rng);
    c.fillStyle = 'rgba(255,230,120,0.5)';
    c.fillRect(x + 18, y + 18, 28, 28);
    c.strokeStyle = 'rgba(80,40,0,0.7)';
    c.lineWidth = 3;
    c.strokeRect(x + 8, y + 8, TILE - 16, TILE - 16);
  });

  const tex = new THREE.CanvasTexture(canvas);
  tex.magFilter = THREE.NearestFilter;
  tex.minFilter = THREE.NearestFilter;
  tex.colorSpace = THREE.SRGBColorSpace;
  tex.needsUpdate = true;
  return { texture: tex, canvas };
}

export function tileUV(index) {
  const col = index % ATLAS_COLS;
  const row = (index / ATLAS_COLS) | 0;
  const u0 = col / ATLAS_COLS;
  const v0 = 1 - (row + 1) / ATLAS_COLS;
  const u1 = (col + 1) / ATLAS_COLS;
  const v1 = 1 - row / ATLAS_COLS;
  // slight inset to avoid bleeding
  const pad = 0.002;
  return [u0 + pad, v0 + pad, u1 - pad, v1 - pad];
}
