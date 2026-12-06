import * as THREE from '../vendor/three.module.js';
import { BLOCK, BLOCK_META } from './blocks.js';

export const CHUNK = 16;
export const HEIGHT = 40;
const VIEW = 3;

function hash(x, z, seed) {
  let n = (x * 374761393 + z * 668265263 + seed * 1274126177) | 0;
  n = (n ^ (n >>> 13)) * 1274126177;
  return ((n >>> 0) & 0xffff) / 0xffff;
}

function smooth(t) {
  return t * t * (3 - 2 * t);
}

function valueNoise(x, z, seed) {
  const x0 = Math.floor(x);
  const z0 = Math.floor(z);
  const xf = smooth(x - x0);
  const zf = smooth(z - z0);
  const v00 = hash(x0, z0, seed);
  const v10 = hash(x0 + 1, z0, seed);
  const v01 = hash(x0, z0 + 1, seed);
  const v11 = hash(x0 + 1, z0 + 1, seed);
  const a = v00 + (v10 - v00) * xf;
  const b = v01 + (v11 - v01) * xf;
  return a + (b - a) * zf;
}

function fbm(x, z, seed, oct = 4) {
  let amp = 1;
  let freq = 1;
  let sum = 0;
  let norm = 0;
  for (let i = 0; i < oct; i++) {
    sum += valueNoise(x * freq, z * freq, seed + i * 1013) * amp;
    norm += amp;
    amp *= 0.5;
    freq *= 2;
  }
  return sum / norm;
}

const FACES = [
  { n: [0, 1, 0], c: [[0,1,0],[1,1,0],[1,1,1],[0,1,1]], d: [0, 1, 0], shade: 1 },
  { n: [0,-1,0], c: [[0,0,1],[1,0,1],[1,0,0],[0,0,0]], d: [0,-1,0], shade: 0.55 },
  { n: [0,0,1], c: [[0,0,1],[0,1,1],[1,1,1],[1,0,1]], d: [0,0,1], shade: 0.75 },
  { n: [0,0,-1], c: [[1,0,0],[1,1,0],[0,1,0],[0,0,0]], d: [0,0,-1], shade: 0.7 },
  { n: [1,0,0], c: [[1,0,1],[1,1,1],[1,1,0],[1,0,0]], d: [1,0,0], shade: 0.85 },
  { n: [-1,0,0], c: [[0,0,0],[0,1,0],[0,1,1],[0,0,1]], d: [-1,0,0], shade: 0.8 },
];

export class World {
  constructor(scene, seed = 1337) {
    this.scene = scene;
    this.seed = seed;
    this.chunks = new Map();
    this.root = new THREE.Group();
    this.root.name = 'world';
    scene.add(this.root);
    this.keepPos = { x: 8, y: 0, z: 8 };
    this.keepHp = 100;
    this.keepMax = 100;
  }

  key(cx, cz) {
    return `${cx},${cz}`;
  }

  chunkCoord(x, z) {
    return [Math.floor(x / CHUNK), Math.floor(z / CHUNK)];
  }

  ensureChunk(cx, cz) {
    const k = this.key(cx, cz);
    let ch = this.chunks.get(k);
    if (ch) return ch;
    ch = {
      cx, cz,
      blocks: new Uint8Array(CHUNK * HEIGHT * CHUNK),
      mesh: null,
      dirty: true,
    };
    this.generate(ch);
    this.chunks.set(k, ch);
    return ch;
  }

  idx(x, y, z) {
    return (y * CHUNK + z) * CHUNK + x;
  }

  get(x, y, z) {
    if (y < 0 || y >= HEIGHT) return BLOCK.AIR;
    const [cx, cz] = this.chunkCoord(x, z);
    const ch = this.chunks.get(this.key(cx, cz));
    if (!ch) return BLOCK.AIR;
    const lx = ((x % CHUNK) + CHUNK) % CHUNK;
    const lz = ((z % CHUNK) + CHUNK) % CHUNK;
    return ch.blocks[this.idx(lx, y, lz)];
  }

  set(x, y, z, id) {
    if (y <= 0 || y >= HEIGHT - 1) return false;
    if (this.get(x, y, z) === BLOCK.BEDROCK) return false;
    const [cx, cz] = this.chunkCoord(x, z);
    const ch = this.ensureChunk(cx, cz);
    const lx = ((x % CHUNK) + CHUNK) % CHUNK;
    const lz = ((z % CHUNK) + CHUNK) % CHUNK;
    if (ch.blocks[this.idx(lx, y, lz)] === BLOCK.BEDROCK) return false;
    const prev = ch.blocks[this.idx(lx, y, lz)];
    if (prev === BLOCK.KEEP && id === BLOCK.AIR) {
      // damaging keep by mining it
      this.keepHp = Math.max(0, this.keepHp - 15);
    }
    ch.blocks[this.idx(lx, y, lz)] = id;
    ch.dirty = true;
    this.rebuild(cx, cz);
    if (lx === 0) this.rebuild(cx - 1, cz);
    if (lx === CHUNK - 1) this.rebuild(cx + 1, cz);
    if (lz === 0) this.rebuild(cx, cz - 1);
    if (lz === CHUNK - 1) this.rebuild(cx, cz + 1);
    return true;
  }

  surfaceY(x, z) {
    for (let y = HEIGHT - 1; y >= 0; y--) {
      if (BLOCK_META[this.get(x, y, z)]?.solid) return y;
    }
    return 8;
  }

  updateAround(px, pz) {
    const pcx = Math.floor(px / CHUNK);
    const pcz = Math.floor(pz / CHUNK);
    const needed = new Set();
    for (let dz = -VIEW; dz <= VIEW; dz++) {
      for (let dx = -VIEW; dx <= VIEW; dx++) {
        const cx = pcx + dx;
        const cz = pcz + dz;
        needed.add(this.key(cx, cz));
        const ch = this.ensureChunk(cx, cz);
        if (ch.dirty || !ch.mesh) this.rebuild(cx, cz);
      }
    }
    for (const [k, ch] of this.chunks) {
      if (!needed.has(k) && ch.mesh) {
        this.root.remove(ch.mesh);
        ch.mesh.geometry.dispose();
        ch.mesh = null;
      }
    }
  }

  generate(ch) {
    const ox = ch.cx * CHUNK;
    const oz = ch.cz * CHUNK;
    for (let z = 0; z < CHUNK; z++) {
      for (let x = 0; x < CHUNK; x++) {
        const wx = ox + x;
        const wz = oz + z;
        const n = fbm(wx * 0.03, wz * 0.03, this.seed);
        const h = Math.floor(10 + n * 12);
        const desert = fbm(wx * 0.01 + 40, wz * 0.01 + 40, this.seed + 7) > 0.62;
        for (let y = 0; y < HEIGHT; y++) {
          let id = BLOCK.AIR;
          if (y === 0) id = BLOCK.BEDROCK;
          else if (y < h - 4) {
            id = BLOCK.STONE;
            if (hash(wx + y * 3, wz, this.seed) < 0.025) id = BLOCK.IRON;
            if (hash(wx, wz + y * 5, this.seed + 3) < 0.01) id = BLOCK.GOLD;
          } else if (y < h) {
            id = desert ? BLOCK.SAND : (y === h - 1 ? BLOCK.GRASS : BLOCK.DIRT);
          }
          ch.blocks[this.idx(x, y, z)] = id;
        }
        if (!desert && h > 8 && hash(wx, wz, this.seed + 21) < 0.028) {
          const th = 3 + Math.floor(hash(wx, wz, this.seed + 22) * 3);
          for (let t = 0; t < th; t++) {
            if (h + t < HEIGHT) ch.blocks[this.idx(x, yClamp(h + t), z)] = BLOCK.WOOD;
          }
          const top = h + th;
          for (let ly = -1; ly <= 1; ly++) {
            for (let lz = -1; lz <= 1; lz++) {
              for (let lx = -1; lx <= 1; lx++) {
                const ax = x + lx;
                const az = z + lz;
                const ay = top + ly;
                if (ax >= 0 && ax < CHUNK && az >= 0 && az < CHUNK && ay >= 0 && ay < HEIGHT) {
                  if (ch.blocks[this.idx(ax, ay, az)] === BLOCK.AIR) {
                    ch.blocks[this.idx(ax, ay, az)] = BLOCK.LEAVES;
                  }
                }
              }
            }
          }
        }
      }
    }
    // Spawn keep core near origin chunk
    if (ch.cx === 0 && ch.cz === 0) {
      const sx = 8;
      const sz = 8;
      let sy = 1;
      for (let y = HEIGHT - 1; y >= 0; y--) {
        if (BLOCK_META[ch.blocks[this.idx(sx, y, sz)]]?.solid) {
          sy = y + 1;
          break;
        }
      }
      this.keepPos = { x: sx, y: sy, z: sz };
      for (let dy = 0; dy < 3; dy++) {
        for (let dx = -1; dx <= 1; dx++) {
          for (let dz = -1; dz <= 1; dz++) {
            const ax = sx + dx;
            const ay = sy + dy;
            const az = sz + dz;
            if (ax < 0 || ax >= CHUNK || az < 0 || az >= CHUNK || ay >= HEIGHT) continue;
            if (dx === 0 && dz === 0 && dy === 1) {
              ch.blocks[this.idx(ax, ay, az)] = BLOCK.KEEP;
            } else if (Math.abs(dx) + Math.abs(dz) + dy < 3) {
              ch.blocks[this.idx(ax, ay, az)] = BLOCK.BRICK;
            }
          }
        }
      }
    }
    ch.dirty = true;
  }

  rebuild(cx, cz) {
    const ch = this.ensureChunk(cx, cz);
    if (ch.mesh) {
      this.root.remove(ch.mesh);
      ch.mesh.geometry.dispose();
      ch.mesh = null;
    }
    const positions = [];
    const normals = [];
    const colors = [];
    const indices = [];
    let vi = 0;
    const ox = cx * CHUNK;
    const oz = cz * CHUNK;

    for (let y = 0; y < HEIGHT; y++) {
      for (let z = 0; z < CHUNK; z++) {
        for (let x = 0; x < CHUNK; x++) {
          const id = ch.blocks[this.idx(x, y, z)];
          const meta = BLOCK_META[id];
          if (!meta || !meta.solid) continue;
          const wx = ox + x;
          const wz = oz + z;
          for (const face of FACES) {
            const nx = x + face.d[0];
            const ny = y + face.d[1];
            const nz = z + face.d[2];
            let neighbor;
            if (nx >= 0 && nx < CHUNK && ny >= 0 && ny < HEIGHT && nz >= 0 && nz < CHUNK) {
              neighbor = ch.blocks[this.idx(nx, ny, nz)];
            } else {
              neighbor = this.get(wx + face.d[0], ny, wz + face.d[2]);
            }
            const nMeta = BLOCK_META[neighbor];
            if (nMeta?.solid && !nMeta.transparent) continue;
            if (nMeta?.transparent && neighbor === id) continue;

            let col = face.d[1] === 1 && meta.top ? meta.top : meta.color;
            const shade = face.shade;
            const r = col[0] * shade;
            const g = col[1] * shade;
            const b = col[2] * shade;
            const a = meta.transparent ? 0.7 : 1;

            for (const c of face.c) {
              positions.push(x + c[0], y + c[1], z + c[2]);
              normals.push(face.n[0], face.n[1], face.n[2]);
              colors.push(r, g, b, a);
            }
            indices.push(vi, vi + 1, vi + 2, vi, vi + 2, vi + 3);
            vi += 4;
          }
        }
      }
    }

    if (!positions.length) {
      ch.dirty = false;
      return;
    }

    const geo = new THREE.BufferGeometry();
    geo.setAttribute('position', new THREE.Float32BufferAttribute(positions, 3));
    geo.setAttribute('normal', new THREE.Float32BufferAttribute(normals, 3));
    geo.setAttribute('color', new THREE.Float32BufferAttribute(colors, 4));
    geo.setIndex(indices);
    const mat = new THREE.MeshLambertMaterial({
      vertexColors: true,
      transparent: true,
      alphaTest: 0.2,
    });
    const mesh = new THREE.Mesh(geo, mat);
    mesh.position.set(ox, 0, oz);
    mesh.name = `chunk-${cx}-${cz}`;
    this.root.add(mesh);
    ch.mesh = mesh;
    ch.dirty = false;
  }

  raycast(origin, dir, maxDist = 8) {
    const len = Math.hypot(dir.x, dir.y, dir.z) || 1;
    const dx = dir.x / len;
    const dy = dir.y / len;
    const dz = dir.z / len;
    let lastAir = {
      x: Math.floor(origin.x),
      y: Math.floor(origin.y),
      z: Math.floor(origin.z),
    };
    const steps = Math.floor(maxDist * 20);
    for (let i = 0; i <= steps; i++) {
      const t = i / 20;
      const x = Math.floor(origin.x + dx * t);
      const y = Math.floor(origin.y + dy * t);
      const z = Math.floor(origin.z + dz * t);
      const id = this.get(x, y, z);
      if (BLOCK_META[id]?.solid) {
        return { hit: { x, y, z }, place: lastAir, id };
      }
      lastAir = { x, y, z };
    }
    return null;
  }

  serializeChunks() {
    const out = {};
    for (const [k, ch] of this.chunks) {
      out[k] = {
        cx: ch.cx,
        cz: ch.cz,
        blocks: Array.from(ch.blocks),
      };
    }
    return out;
  }

  loadChunks(data) {
    for (const ch of this.chunks.values()) {
      if (ch.mesh) {
        this.root.remove(ch.mesh);
        ch.mesh.geometry.dispose();
      }
    }
    this.chunks.clear();
    for (const k of Object.keys(data || {})) {
      const d = data[k];
      const ch = {
        cx: d.cx,
        cz: d.cz,
        blocks: Uint8Array.from(d.blocks),
        mesh: null,
        dirty: true,
      };
      this.chunks.set(this.key(d.cx, d.cz), ch);
    }
  }
}

function yClamp(y) {
  return Math.max(0, Math.min(HEIGHT - 1, y));
}
