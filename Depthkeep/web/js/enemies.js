import * as THREE from '../vendor/three.module.js';
import { BLOCK_META } from './blocks.js';

export class Horde {
  constructor(scene, world) {
    this.scene = scene;
    this.world = world;
    this.mobs = [];
    this.group = new THREE.Group();
    scene.add(this.group);
    this.wave = 0;
    this.spawnTimer = 0;
    this.nightActive = false;
  }

  clear() {
    for (const m of this.mobs) this.group.remove(m.mesh);
    this.mobs = [];
  }

  beginNight(wave) {
    this.wave = wave;
    this.nightActive = true;
    this.spawnTimer = 0;
    const count = Math.min(4 + wave * 2, 24);
    for (let i = 0; i < count; i++) this.spawnOne();
  }

  endNight() {
    this.nightActive = false;
  }

  spawnOne() {
    const keep = this.world.keepPos;
    const ang = Math.random() * Math.PI * 2;
    const dist = 28 + Math.random() * 18;
    const x = keep.x + Math.cos(ang) * dist;
    const z = keep.z + Math.sin(ang) * dist;
    const y = this.world.surfaceY(Math.floor(x), Math.floor(z)) + 1;
    const geo = new THREE.BoxGeometry(0.7, 1.4, 0.5);
    const mat = new THREE.MeshLambertMaterial({
      color: this.wave > 5 ? 0x4a1a5a : 0x2f6b3a,
    });
    const mesh = new THREE.Mesh(geo, mat);
    mesh.position.set(x, y + 0.7, z);
    this.group.add(mesh);
    this.mobs.push({
      mesh,
      hp: 28 + this.wave * 6,
      speed: 1.6 + Math.min(this.wave, 10) * 0.08,
      hurt: 0,
    });
  }

  update(dt, playerPos, onPlayerHit, onKeepHit) {
    if (!this.nightActive && this.mobs.length === 0) return;

    if (this.nightActive) {
      this.spawnTimer += dt;
      if (this.spawnTimer > 8 && this.mobs.length < 4 + this.wave * 2) {
        this.spawnTimer = 0;
        this.spawnOne();
      }
    }

    const keep = this.world.keepPos;
    for (let i = this.mobs.length - 1; i >= 0; i--) {
      const m = this.mobs[i];
      if (m.hurt > 0) m.hurt -= dt;

      const targetKeep = Math.random() > 0.35;
      const tx = targetKeep ? keep.x + 0.5 : playerPos.x;
      const tz = targetKeep ? keep.z + 0.5 : playerPos.z;
      const dx = tx - m.mesh.position.x;
      const dz = tz - m.mesh.position.z;
      const dist = Math.hypot(dx, dz) || 1;
      const vx = (dx / dist) * m.speed * dt;
      const vz = (dz / dist) * m.speed * dt;
      const nx = m.mesh.position.x + vx;
      const nz = m.mesh.position.z + vz;
      const gy = this.world.surfaceY(Math.floor(nx), Math.floor(nz)) + 1.0;
      // simple block avoidance: if solid ahead at body height, try step up
      const bid = this.world.get(Math.floor(nx), Math.floor(m.mesh.position.y), Math.floor(nz));
      if (BLOCK_META[bid]?.solid) {
        m.mesh.position.y = Math.max(m.mesh.position.y, gy + 0.5);
      } else {
        m.mesh.position.x = nx;
        m.mesh.position.z = nz;
        m.mesh.position.y += (gy - m.mesh.position.y) * Math.min(1, dt * 8);
      }
      m.mesh.lookAt(tx, m.mesh.position.y, tz);

      const toPlayer = Math.hypot(playerPos.x - m.mesh.position.x, playerPos.z - m.mesh.position.z);
      if (toPlayer < 1.2) onPlayerHit(6 + this.wave * 0.5, dt);

      const toKeep = Math.hypot(keep.x + 0.5 - m.mesh.position.x, keep.z + 0.5 - m.mesh.position.z);
      if (toKeep < 1.6) onKeepHit(4 + this.wave * 0.4, dt);
    }
  }

  tryHit(origin, dir, damage) {
    const len = Math.hypot(dir.x, dir.y, dir.z) || 1;
    const dx = dir.x / len;
    const dy = dir.y / len;
    const dz = dir.z / len;
    let best = null;
    let bestT = 3.2;
    for (const m of this.mobs) {
      const px = m.mesh.position.x - origin.x;
      const py = m.mesh.position.y - origin.y;
      const pz = m.mesh.position.z - origin.z;
      const t = px * dx + py * dy + pz * dz;
      if (t < 0 || t > bestT) continue;
      const cx = origin.x + dx * t;
      const cy = origin.y + dy * t;
      const cz = origin.z + dz * t;
      const d = Math.hypot(m.mesh.position.x - cx, m.mesh.position.y - cy, m.mesh.position.z - cz);
      if (d < 0.9) {
        best = m;
        bestT = t;
      }
    }
    if (!best) return false;
    best.hp -= damage;
    best.hurt = 0.2;
    best.mesh.material.emissive = new THREE.Color(0xaa2222);
    setTimeout(() => {
      if (best.mesh) best.mesh.material.emissive = new THREE.Color(0x000000);
    }, 120);
    if (best.hp <= 0) {
      this.group.remove(best.mesh);
      best.mesh.geometry.dispose();
      this.mobs = this.mobs.filter((x) => x !== best);
    }
    return true;
  }

  serialize() {
    return {
      wave: this.wave,
      nightActive: this.nightActive,
      mobs: this.mobs.map((m) => ({
        x: m.mesh.position.x,
        y: m.mesh.position.y,
        z: m.mesh.position.z,
        hp: m.hp,
        speed: m.speed,
      })),
    };
  }

  load(data) {
    this.clear();
    if (!data) return;
    this.wave = data.wave || 0;
    this.nightActive = !!data.nightActive;
    for (const m of data.mobs || []) {
      const geo = new THREE.BoxGeometry(0.7, 1.4, 0.5);
      const mat = new THREE.MeshLambertMaterial({ color: 0x2f6b3a });
      const mesh = new THREE.Mesh(geo, mat);
      mesh.position.set(m.x, m.y, m.z);
      this.group.add(mesh);
      this.mobs.push({ mesh, hp: m.hp, speed: m.speed, hurt: 0 });
    }
  }
}
