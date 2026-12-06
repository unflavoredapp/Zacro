import { Game } from './game.js';

const canvas = document.getElementById('game');
if (!canvas) throw new Error('Missing #game canvas');

// Prevent iOS rubber-band / gesture zoom noise
document.addEventListener('gesturestart', (e) => e.preventDefault());
document.addEventListener(
  'touchmove',
  (e) => {
    if (e.target.closest?.('#menu, #title')) return;
    e.preventDefault();
  },
  { passive: false },
);

const game = new Game(canvas);
window.Depthkeep = game;
