import * as THREE from "three";
import { getLootTopTexture } from "./textures.js";
import { getShape } from "./shape-registry.js";
import { materialPalette } from "./material-registry.js";

/**
 * Shared GPU resources — one BoxGeometry per size, one material per color key.
 * Instances reference these; chunk dispose must NOT free shared resources.
 */
const geoCache = new Map();
const matCache = new Map();
let shadowGeo = null;
let shadowMat = null;

function getShadowGeo() {
  if (!shadowGeo) {
    shadowGeo = new THREE.CircleGeometry(0.55, 10);
    shadowGeo.rotateX(-Math.PI / 2);
    shadowGeo.userData.shared = true;
  }
  return shadowGeo;
}

function getShadowMat() {
  if (!shadowMat) {
    shadowMat = new THREE.MeshBasicMaterial({
      color: 0x000000,
      transparent: true,
      opacity: 0.28,
      depthWrite: false,
    });
    shadowMat.userData.shared = true;
  }
  return shadowMat;
}

/** Standalone ground blob for voxel tree trunks / structure pads. */
export function createBlobShadow(radius = 0.7, opacity = 0.3) {
  const g = new THREE.Group();
  g.userData.sharedResources = true;
  g.userData.blobOnly = true;
  addBlobShadow(g, radius, opacity);
  return g;
}

/** Soft ground blob under props / vegetation (mobile-friendly fake shadow). */
function addBlobShadow(group, radius = 0.55, opacity = 0.28) {
  const shadow = new THREE.Mesh(getShadowGeo(), getShadowMat());
  shadow.scale.setScalar(radius / 0.55);
  shadow.position.y = 0.02;
  shadow.userData.shared = true;
  shadow.userData.blobShadow = true;
  // Override opacity per-instance via material clone only when needed — keep shared for perf
  if (opacity !== 0.28) {
    const m = getShadowMat().clone();
    m.opacity = opacity;
    m.userData.shared = false;
    shadow.material = m;
    shadow.userData.shared = false;
  }
  group.add(shadow);
}

const SWAY_SHAPES = new Set([
  "tree",
  "bush",
  "fern",
  "reed",
  "tall_grass",
  "vine",
  "hanging_moss",
  "flower_patch",
  "mushroom",
  "cattail",
  "dead_branch",
  "pine_needles",
]);

function geoKey(w, h, d) {
  return `${w.toFixed(3)}x${h.toFixed(3)}x${d.toFixed(3)}`;
}

function getBoxGeo(w, h, d) {
  const k = geoKey(w, h, d);
  let g = geoCache.get(k);
  if (!g) {
    g = new THREE.BoxGeometry(w, h, d);
    g.userData.shared = true;
    geoCache.set(k, g);
  }
  return g;
}

function matKey(color, opts = {}) {
  const em = opts.emissive ? 1 : 0;
  const ei = opts.emissiveIntensity ?? 0;
  const op = opts.opacity ?? 1;
  return `${color | 0}:${em}:${ei}:${op}`;
}

function getSharedMat(color, opts = {}) {
  const k = matKey(color, opts);
  let m = matCache.get(k);
  if (!m) {
    const params = { color };
    if (opts.emissive) {
      params.emissive = opts.emissiveColor ?? 0xffa040;
      params.emissiveIntensity = opts.emissiveIntensity ?? 0.85;
    }
    if (opts.opacity != null && opts.opacity < 1) {
      params.transparent = true;
      params.opacity = opts.opacity;
    }
    m = new THREE.MeshLambertMaterial(params);
    m.userData.shared = true;
    matCache.set(k, m);
  }
  return m;
}

function roleColor(palette, role) {
  return palette[role] ?? palette.primary;
}

/**
 * Build a placeable mesh from SHAPE_REGISTRY.
 * Geometry + materials are shared across all instances / material variants.
 * @param {string} shape
 * @param {number} [color] primary tint (from block def / material)
 * @param {string} [materialKey] optional MATERIAL_REGISTRY key for palette darks
 */
export function createFurnitureMesh(shape, color, materialKey = null) {
  if (shape === "loot") return makeLoot();

  const def = getShape(shape);
  const palette = materialPalette(color, materialKey);
  const g = new THREE.Group();
  g.userData.sharedResources = true;
  g.userData.shape = shape;

  for (const part of def.parts || []) {
    const geo = getBoxGeo(part.w, part.h, part.d);
    const col = roleColor(palette, part.role);
    const matOpts = {};
    if (part.emissive || part.role === "emissive") {
      matOpts.emissive = true;
      matOpts.emissiveColor = part.role === "glow" ? 0x104018 : palette.emissiveColor;
      matOpts.emissiveIntensity = part.emissiveIntensity ?? (part.role === "glow" ? 0.4 : 0.85);
    }
    if (part.opacity != null) matOpts.opacity = part.opacity;
    const mesh = new THREE.Mesh(geo, getSharedMat(col, matOpts));
    mesh.position.set(part.x, part.y, part.z);
    if (part.rx) mesh.rotation.x = part.rx;
    if (part.ry) mesh.rotation.y = part.ry;
    if (part.rz) mesh.rotation.z = part.rz;
    mesh.userData.shared = true;
    g.add(mesh);
  }

  if (def.groupRx) g.rotation.x = def.groupRx;
  if (def.groupRy) g.rotation.y = def.groupRy;
  if (def.groupRz) g.rotation.z = def.groupRz;

  const family = def?.family || "";
  const isVeg =
    family === "vegetation" || SWAY_SHAPES.has(shape) || /tree|bush|fern|grass|vine|reed/.test(shape);
  const wantsShadow =
    isVeg ||
    family === "furniture" ||
    family === "survival" ||
    family === "underground" ||
    family === "industrial" ||
    family === "architecture" ||
    family === "electrical";
  if (wantsShadow) {
    const radius = isVeg ? 0.7 : 0.5;
    addBlobShadow(g, radius, isVeg ? 0.32 : 0.22);
  }
  if (isVeg) {
    g.userData.sway = true;
    g.userData.swayPhase = Math.random() * Math.PI * 2;
    g.userData.swayAmp = /tree/.test(shape) ? 0.025 : 0.055;
  }
  return g;
}

function makeLoot() {
  const g = new THREE.Group();
  g.userData.sharedResources = true;
  g.userData.shape = "loot";
  addBlobShadow(g, 0.48, 0.25);
  const wood = getSharedMat(0x6b2a1a);
  const gold = getSharedMat(0xd4a017, { emissive: true, emissiveColor: 0xa07010, emissiveIntensity: 0.25 });
  const gem = getSharedMat(0xffe080, { emissive: true, emissiveColor: 0xffaa00, emissiveIntensity: 1.2 });
  const base = new THREE.Mesh(getBoxGeo(0.94, 0.55, 0.94), wood);
  base.position.set(0, 0.28, 0);
  base.userData.shared = true;
  const rim = new THREE.Mesh(getBoxGeo(0.98, 0.06, 0.98), gold);
  rim.position.set(0, 0.58, 0);
  rim.userData.shared = true;
  const lid = new THREE.Mesh(
    new THREE.PlaneGeometry(0.9, 0.9),
    new THREE.MeshLambertMaterial({
      map: getLootTopTexture(),
      emissive: 0x332200,
      emissiveIntensity: 0.45,
    })
  );
  lid.rotation.x = -Math.PI / 2;
  lid.position.set(0, 0.62, 0);
  // plane + textured mat are instance-local (atlas texture is shared elsewhere)
  lid.userData.shared = false;
  const jewel = new THREE.Mesh(getBoxGeo(0.12, 0.12, 0.12), gem);
  jewel.position.set(0, 0.72, 0);
  jewel.userData.shared = true;
  const glow = new THREE.PointLight(0xffaa33, 1.1, 6);
  glow.position.set(0, 0.85, 0);
  g.add(base, rim, lid, jewel, glow);
  return g;
}

/** Stats for diagnostics / memory budgeting */
export function sharedResourceStats() {
  return { geometries: geoCache.size, materials: matCache.size };
}

/** Safe dispose for a prop group — skips shared GPU resources */
export function disposeFurnitureProp(root) {
  root.traverse((o) => {
    if (o.isLight) return;
    if (o.userData?.shared) return;
    o.geometry?.dispose();
    if (o.material) {
      if (Array.isArray(o.material)) {
        o.material.forEach((m) => {
          if (!m.userData?.shared) m.dispose();
        });
      } else if (!o.material.userData?.shared) {
        o.material.dispose();
      }
    }
  });
}
