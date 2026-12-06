import * as THREE from '../vendor/three.module.js';
import { TOOLS } from './blocks.js';

/** First-person arms + held tool/weapon (hybrid FPS look on voxel world). */
export class ViewModel {
  constructor(camera) {
    this.root = new THREE.Group();
    this.root.name = 'viewmodel';
    camera.add(this.root);

    const skin = new THREE.MeshLambertMaterial({ color: 0x2c4a6e });
    const glove = new THREE.MeshLambertMaterial({ color: 0x2a2e34 });

    this.rightArm = new THREE.Group();
    const ra = new THREE.Mesh(new THREE.BoxGeometry(0.18, 0.55, 0.18), skin);
    ra.position.set(0, -0.2, 0);
    const rg = new THREE.Mesh(new THREE.BoxGeometry(0.2, 0.14, 0.22), glove);
    rg.position.set(0, -0.48, 0.02);
    this.rightArm.add(ra, rg);
    this.rightArm.position.set(0.28, -0.35, -0.45);
    this.root.add(this.rightArm);

    this.leftArm = new THREE.Group();
    const la = new THREE.Mesh(new THREE.BoxGeometry(0.18, 0.5, 0.18), skin);
    la.position.set(0, -0.18, 0);
    const lg = new THREE.Mesh(new THREE.BoxGeometry(0.2, 0.14, 0.2), glove);
    lg.position.set(0, -0.44, 0.02);
    this.leftArm.add(la, lg);
    this.leftArm.position.set(-0.32, -0.4, -0.4);
    this.root.add(this.leftArm);

    this.held = new THREE.Group();
    this.held.position.set(0.22, -0.28, -0.55);
    this.root.add(this.held);

    this._bob = 0;
    this._swing = 0;
    this._current = null;
    this.setTool(TOOLS.HAND);
  }

  clearHeld() {
    while (this.held.children.length) {
      const c = this.held.children.pop();
      c.geometry?.dispose?.();
      if (c.material) {
        if (Array.isArray(c.material)) c.material.forEach((m) => m.dispose());
        else c.material.dispose?.();
      }
    }
  }

  setTool(tool) {
    const id = tool?.id || 'hand';
    if (this._current === id) return;
    this._current = id;
    this.clearHeld();
    const view = tool?.view || 'hands';
    const color = tool?.color ?? 0x888888;

    if (view === 'hands') {
      this.leftArm.visible = true;
      return;
    }
    this.leftArm.visible = view === 'rifle' || view === 'smg' || view === 'laser';

    if (view === 'pick') {
      const handle = new THREE.Mesh(
        new THREE.BoxGeometry(0.06, 0.55, 0.06),
        new THREE.MeshLambertMaterial({ color: 0x6b4423 }),
      );
      handle.position.set(0, -0.05, 0);
      const head = new THREE.Mesh(
        new THREE.BoxGeometry(0.32, 0.1, 0.12),
        new THREE.MeshLambertMaterial({ color }),
      );
      head.position.set(0.05, 0.22, 0);
      this.held.add(handle, head);
      this.held.rotation.set(-0.4, 0.5, 0.2);
    } else if (view === 'blade') {
      const handle = new THREE.Mesh(
        new THREE.BoxGeometry(0.05, 0.2, 0.05),
        new THREE.MeshLambertMaterial({ color: 0x4a3020 }),
      );
      const blade = new THREE.Mesh(
        new THREE.BoxGeometry(0.04, 0.45, 0.08),
        new THREE.MeshLambertMaterial({ color, emissive: 0x111111 }),
      );
      blade.position.y = 0.28;
      this.held.add(handle, blade);
      this.held.rotation.set(-0.2, 0.3, 0.4);
    } else if (view === 'pistol') {
      const body = new THREE.Mesh(
        new THREE.BoxGeometry(0.08, 0.14, 0.28),
        new THREE.MeshLambertMaterial({ color }),
      );
      const grip = new THREE.Mesh(
        new THREE.BoxGeometry(0.07, 0.16, 0.1),
        new THREE.MeshLambertMaterial({ color: 0x1a1c1e }),
      );
      grip.position.set(0, -0.12, 0.02);
      this.held.add(body, grip);
      this.held.rotation.set(0.1, 0.15, 0);
      this.held.position.set(0.25, -0.22, -0.5);
    } else {
      // rifle / smg / laser
      const mat = new THREE.MeshLambertMaterial({
        color,
        emissive: view === 'laser' ? 0x331100 : 0x000000,
      });
      const body = new THREE.Mesh(new THREE.BoxGeometry(0.1, 0.14, 0.55), mat);
      const barrel = new THREE.Mesh(
        new THREE.BoxGeometry(0.05, 0.05, 0.35),
        new THREE.MeshLambertMaterial({ color: 0x222428 }),
      );
      barrel.position.z = -0.4;
      const stock = new THREE.Mesh(
        new THREE.BoxGeometry(0.08, 0.12, 0.18),
        new THREE.MeshLambertMaterial({ color: 0x3a2818 }),
      );
      stock.position.set(0, -0.02, 0.32);
      if (view === 'laser') {
        const glow = new THREE.Mesh(
          new THREE.BoxGeometry(0.04, 0.04, 0.2),
          new THREE.MeshBasicMaterial({ color: 0xff6622 }),
        );
        glow.position.set(0.06, 0.04, -0.1);
        this.held.add(glow);
      }
      this.held.add(body, barrel, stock);
      this.held.position.set(0.2, -0.25, -0.55);
      this.held.rotation.set(0.05, 0.08, 0);
      this.leftArm.position.set(-0.05, -0.32, -0.5);
    }
  }

  update(dt, moving, mining) {
    this._bob += dt * (moving ? 10 : 2);
    const bobY = Math.sin(this._bob) * (moving ? 0.012 : 0.004);
    const bobX = Math.cos(this._bob * 0.5) * (moving ? 0.008 : 0.002);
    this.root.position.x = bobX;
    this.root.position.y = bobY;
    if (mining) {
      this._swing = Math.min(1, this._swing + dt * 8);
    } else {
      this._swing = Math.max(0, this._swing - dt * 6);
    }
    const s = Math.sin(this._swing * Math.PI) * 0.35;
    this.rightArm.rotation.x = -s;
    this.held.rotation.x = -s * 0.5;
  }
}
