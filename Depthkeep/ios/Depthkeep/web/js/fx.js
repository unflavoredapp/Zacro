import * as THREE from "three";

/**
 * Lightweight atmosphere FX for MYTHRA — break particles, drifting leaf motes, wind time.
 * Keeps draw calls low for mobile (pooled Points + few sprites).
 */

const MAX_BREAK = 180;
const MAX_MOTES = 48;

export class AtmosphereFX {
  constructor(scene) {
    this.scene = scene;
    this.time = 0;
    this.wind = new THREE.Vector2(0.35, 0.18);

    // Break debris as a single Points cloud (recycled)
    this._breakPos = new Float32Array(MAX_BREAK * 3);
    this._breakVel = new Float32Array(MAX_BREAK * 3);
    this._breakLife = new Float32Array(MAX_BREAK);
    this._breakColor = new Float32Array(MAX_BREAK * 3);
    this._breakCount = 0;
    const breakGeo = new THREE.BufferGeometry();
    breakGeo.setAttribute("position", new THREE.BufferAttribute(this._breakPos, 3));
    breakGeo.setAttribute("color", new THREE.BufferAttribute(this._breakColor, 3));
    breakGeo.setDrawRange(0, 0);
    this._breakMat = new THREE.PointsMaterial({
      size: 0.12,
      vertexColors: true,
      transparent: true,
      opacity: 0.92,
      depthWrite: false,
      sizeAttenuation: true,
    });
    this._breakPoints = new THREE.Points(breakGeo, this._breakMat);
    this._breakPoints.frustumCulled = false;
    scene.add(this._breakPoints);

    // Soft leaf motes drifting through canopy air
    this._motes = [];
    const moteGeo = new THREE.PlaneGeometry(0.18, 0.12);
    const moteMat = new THREE.MeshBasicMaterial({
      color: 0x5a8a3a,
      transparent: true,
      opacity: 0.45,
      depthWrite: false,
      side: THREE.DoubleSide,
    });
    for (let i = 0; i < MAX_MOTES; i++) {
      const m = new THREE.Mesh(moteGeo, moteMat);
      m.visible = false;
      m.userData.phase = Math.random() * Math.PI * 2;
      scene.add(m);
      this._motes.push(m);
    }
    this._moteMat = moteMat;
    this._playerPos = new THREE.Vector3();
  }

  /** Burst block-break chips at world cell center. */
  breakBlock(x, y, z, color = 0x6a7a4a, count = 14) {
    const cx = x + 0.5;
    const cy = y + 0.5;
    const cz = z + 0.5;
    const r = ((color >> 16) & 255) / 255;
    const g = ((color >> 8) & 255) / 255;
    const b = (color & 255) / 255;
    for (let i = 0; i < count; i++) {
      const idx = this._allocBreak();
      if (idx < 0) break;
      const o = idx * 3;
      this._breakPos[o] = cx + (Math.random() - 0.5) * 0.5;
      this._breakPos[o + 1] = cy + (Math.random() - 0.5) * 0.5;
      this._breakPos[o + 2] = cz + (Math.random() - 0.5) * 0.5;
      this._breakVel[o] = (Math.random() - 0.5) * 4.2;
      this._breakVel[o + 1] = 1.8 + Math.random() * 3.2;
      this._breakVel[o + 2] = (Math.random() - 0.5) * 4.2;
      this._breakColor[o] = r * (0.75 + Math.random() * 0.35);
      this._breakColor[o + 1] = g * (0.75 + Math.random() * 0.35);
      this._breakColor[o + 2] = b * (0.75 + Math.random() * 0.35);
      this._breakLife[idx] = 0.35 + Math.random() * 0.45;
    }
    this._syncBreak();
  }

  _allocBreak() {
    for (let i = 0; i < MAX_BREAK; i++) {
      if (this._breakLife[i] <= 0) {
        this._breakCount = Math.max(this._breakCount, i + 1);
        return i;
      }
    }
    return -1;
  }

  _syncBreak() {
    let live = 0;
    for (let i = 0; i < MAX_BREAK; i++) if (this._breakLife[i] > 0) live = i + 1;
    this._breakCount = live;
    this._breakPoints.geometry.setDrawRange(0, live);
    this._breakPoints.geometry.attributes.position.needsUpdate = true;
    this._breakPoints.geometry.attributes.color.needsUpdate = true;
  }

  /** Seed / refresh leaf motes around the player (forest atmosphere). */
  ensureMotes(playerPos, biome = "plains") {
    this._playerPos.copy(playerPos);
    const foresty = biome === "plains" || biome === "caves" || biome === "snow";
    this._moteMat.color.setHex(biome === "snow" ? 0xc8d8e8 : biome === "desert" ? 0xc4a86a : 0x5a8a3a);
    this._moteMat.opacity = foresty ? 0.42 : 0.18;
    for (let i = 0; i < this._motes.length; i++) {
      const m = this._motes[i];
      if (!m.userData.active) {
        m.userData.active = true;
        m.visible = true;
        this._respawnMote(m, true);
      }
    }
  }

  _respawnMote(m, near = false) {
    const p = this._playerPos;
    const r = near ? 8 + Math.random() * 18 : 12 + Math.random() * 28;
    const a = Math.random() * Math.PI * 2;
    m.position.set(p.x + Math.cos(a) * r, p.y + 1.2 + Math.random() * 4.5, p.z + Math.sin(a) * r);
    m.userData.phase = Math.random() * Math.PI * 2;
    m.userData.spin = (Math.random() - 0.5) * 2.5;
  }

  /**
   * Sway vegetation furniture props in loaded chunks.
   * @param {Map|Iterable} chunks World.chunks values
   */
  swayFoliage(chunks, dt) {
    const t = this.time;
    const wx = this.wind.x;
    const wz = this.wind.y;
    for (const chunk of chunks) {
      const furniture = chunk?.furniture;
      if (!furniture?.children?.length) continue;
      for (const prop of furniture.children) {
        if (!prop.userData?.sway) continue;
        const phase = prop.userData.swayPhase || 0;
        const amp = prop.userData.swayAmp || 0.04;
        prop.rotation.z = Math.sin(t * 1.1 + phase) * amp * wx * 2.2;
        prop.rotation.x = Math.cos(t * 0.85 + phase * 1.3) * amp * 0.65 * wz * 2;
      }
    }
  }

  update(dt, player, world) {
    this.time += dt;
    // Gentle wind vector wander
    this.wind.x = 0.35 + Math.sin(this.time * 0.11) * 0.2;
    this.wind.y = 0.18 + Math.cos(this.time * 0.09) * 0.15;

    // Break particles
    let anyBreak = false;
    for (let i = 0; i < this._breakCount; i++) {
      if (this._breakLife[i] <= 0) continue;
      anyBreak = true;
      this._breakLife[i] -= dt;
      const o = i * 3;
      this._breakVel[o + 1] -= 14 * dt;
      this._breakPos[o] += this._breakVel[o] * dt;
      this._breakPos[o + 1] += this._breakVel[o + 1] * dt;
      this._breakPos[o + 2] += this._breakVel[o + 2] * dt;
      if (this._breakLife[i] <= 0) {
        this._breakPos[o + 1] = -999;
      }
    }
    if (anyBreak) this._syncBreak();

    // Leaf motes
    if (player) {
      const biome = world?.pickBiome?.(Math.floor(player.pos.x), Math.floor(player.pos.z)) || "plains";
      this.ensureMotes(player.pos, biome);
      for (const m of this._motes) {
        if (!m.visible) continue;
        m.position.x += this.wind.x * dt * 1.6;
        m.position.z += this.wind.y * dt * 1.6;
        m.position.y += Math.sin(this.time * 1.4 + m.userData.phase) * dt * 0.35;
        m.rotation.y += m.userData.spin * dt;
        m.rotation.z = Math.sin(this.time + m.userData.phase) * 0.5;
        const dx = m.position.x - player.pos.x;
        const dz = m.position.z - player.pos.z;
        if (dx * dx + dz * dz > 42 * 42 || m.position.y < player.pos.y - 2) this._respawnMote(m);
      }
    }

    if (world?.chunks) this.swayFoliage(world.chunks.values(), dt);
  }
}
