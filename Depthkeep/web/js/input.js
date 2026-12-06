export class Input {
  constructor() {
    this.move = { x: 0, y: 0 };
    this.look = { x: 0, y: 0 };
    this.keys = new Set();
    this.mineHeld = false;
    this.placePressed = false;
    this.jumpPressed = false;
    this.menuPressed = false;
    this.hotbarKey = -1;
    this.pointerLocked = false;

    window.addEventListener('keydown', (e) => {
      this.keys.add(e.code);
      if (e.code === 'Space') {
        e.preventDefault();
        this.jumpPressed = true;
      }
      if (e.code === 'KeyE') this.menuPressed = true;
      const n = Number(e.key);
      if (n >= 1 && n <= 6) this.hotbarKey = n - 1;
    });
    window.addEventListener('keyup', (e) => this.keys.delete(e.code));

    window.addEventListener('mousedown', (e) => {
      if (this._isUiTarget(e.target)) return;
      if (e.button === 0) this.mineHeld = true;
      if (e.button === 2) {
        e.preventDefault();
        this.placePressed = true;
      }
    });
    window.addEventListener('mouseup', (e) => {
      if (e.button === 0) this.mineHeld = false;
    });
    window.addEventListener('contextmenu', (e) => {
      if (!this._isUiTarget(e.target)) e.preventDefault();
    });
    window.addEventListener('mousemove', (e) => {
      if (!this.pointerLocked) return;
      this.look.x += e.movementX * 0.0025;
      this.look.y += e.movementY * 0.0025;
    });

    this._setupTouch();
  }

  _setupTouch() {
    const stick = document.getElementById('stick');
    const knob = document.getElementById('stickKnob');
    const lookPad = document.getElementById('lookPad');
    if (!stick || !lookPad) return;

    const setKnob = (dx, dy) => {
      knob.style.transform = `translate(${dx}px, ${dy}px)`;
    };

    const stickTouch = { id: null };
    stick.addEventListener('touchstart', (e) => {
      const t = e.changedTouches[0];
      stickTouch.id = t.identifier;
      e.preventDefault();
    }, { passive: false });
    stick.addEventListener('touchmove', (e) => {
      const t = [...e.changedTouches].find((x) => x.identifier === stickTouch.id);
      if (!t) return;
      const rect = stick.getBoundingClientRect();
      const cx = rect.left + rect.width / 2;
      const cy = rect.top + rect.height / 2;
      let dx = t.clientX - cx;
      let dy = t.clientY - cy;
      const max = rect.width / 2 - 24;
      const len = Math.hypot(dx, dy) || 1;
      if (len > max) {
        dx = (dx / len) * max;
        dy = (dy / len) * max;
      }
      setKnob(dx, dy);
      this.move.x = dx / max;
      this.move.y = -dy / max;
      e.preventDefault();
    }, { passive: false });
    const endStick = () => {
      stickTouch.id = null;
      this.move.x = 0;
      this.move.y = 0;
      setKnob(0, 0);
    };
    stick.addEventListener('touchend', endStick);
    stick.addEventListener('touchcancel', endStick);

    const lookTouch = { id: null, lx: 0, ly: 0 };
    lookPad.addEventListener('touchstart', (e) => {
      const t = e.changedTouches[0];
      lookTouch.id = t.identifier;
      lookTouch.lx = t.clientX;
      lookTouch.ly = t.clientY;
      e.preventDefault();
    }, { passive: false });
    lookPad.addEventListener('touchmove', (e) => {
      const t = [...e.changedTouches].find((x) => x.identifier === lookTouch.id);
      if (!t) return;
      this.look.x += (t.clientX - lookTouch.lx) * 0.006;
      this.look.y += (t.clientY - lookTouch.ly) * 0.006;
      lookTouch.lx = t.clientX;
      lookTouch.ly = t.clientY;
      e.preventDefault();
    }, { passive: false });
    lookPad.addEventListener('touchend', () => { lookTouch.id = null; });
    lookPad.addEventListener('touchcancel', () => { lookTouch.id = null; });

    const mine = document.getElementById('btnMine');
    const place = document.getElementById('btnPlace');
    const jump = document.getElementById('btnJump');
    const menu = document.getElementById('btnMenu');
    const hold = (el, on, off) => {
      el.addEventListener('touchstart', (e) => { e.preventDefault(); on(); }, { passive: false });
      el.addEventListener('touchend', off);
      el.addEventListener('mousedown', (e) => { e.preventDefault(); on(); });
      el.addEventListener('mouseup', off);
      el.addEventListener('mouseleave', off);
    };
    hold(mine, () => { this.mineHeld = true; }, () => { this.mineHeld = false; });
    place.addEventListener('click', () => { this.placePressed = true; });
    jump.addEventListener('click', () => { this.jumpPressed = true; });
    menu.addEventListener('click', () => { this.menuPressed = true; });
  }

  consumeLook() {
    const l = { x: this.look.x, y: this.look.y };
    this.look.x = 0;
    this.look.y = 0;
    return l;
  }

  sampleMove() {
    let x = this.move.x;
    let y = this.move.y;
    if (this.keys.has('KeyW') || this.keys.has('ArrowUp')) y += 1;
    if (this.keys.has('KeyS') || this.keys.has('ArrowDown')) y -= 1;
    if (this.keys.has('KeyA') || this.keys.has('ArrowLeft')) x -= 1;
    if (this.keys.has('KeyD') || this.keys.has('ArrowRight')) x += 1;
    const len = Math.hypot(x, y);
    if (len > 1) {
      x /= len;
      y /= len;
    }
    return { x, y };
  }

  _isUiTarget(el) {
    return !!el?.closest?.(
      '#hud button, #hud .hotbar, #hud .action-row, #menu, #title, #touch .stick, #touch .look-pad',
    );
  }

  requestPointerLock(canvas) {
    this._lockCanvas = canvas;
    canvas.addEventListener('click', (e) => {
      if ('ontouchstart' in window) return;
      // Only lock when the click is on the game canvas itself (not HUD overlays).
      if (e.target !== canvas) return;
      canvas.requestPointerLock?.();
    });
    document.addEventListener('pointerlockchange', () => {
      this.pointerLocked = document.pointerLockElement === canvas;
    });
  }

  exitPointerLock() {
    if (document.pointerLockElement) {
      document.exitPointerLock?.();
    }
    this.pointerLocked = false;
  }

  /** Mouse-look only while locked; desktop without lock still mines via buttons. */
  ensurePointerLock() {
    const canvas = this._lockCanvas;
    if (!canvas || 'ontouchstart' in window) return;
    if (!document.pointerLockElement) canvas.requestPointerLock?.();
  }
}
