import { ATLAS } from './textures.js';

export const BLOCK = {
  AIR: 0,
  GRASS: 1,
  DIRT: 2,
  STONE: 3,
  SAND: 4,
  WOOD: 5,
  LEAVES: 6,
  PLANK: 7,
  BRICK: 8,
  COBBLE: 9,
  GLASS: 10,
  IRON: 11,
  GOLD: 12,
  BEDROCK: 13,
  KEEP: 14,
  TORCH: 15,
  LOOT: 16,
  LUCKY: 17,
  HELLSTONE: 18,
};

export const BLOCK_META = {
  [BLOCK.AIR]: { name: 'Air', solid: false, color: [0, 0, 0], hard: 0 },
  [BLOCK.GRASS]: {
    name: 'Grass', solid: true, color: [0.35, 0.7, 0.28], hard: 0.5,
    tile: ATLAS.grassSide, tileTop: ATLAS.grassTop, tileBottom: ATLAS.dirt,
  },
  [BLOCK.DIRT]: { name: 'Dirt', solid: true, color: [0.55, 0.35, 0.18], hard: 0.5, tile: ATLAS.dirt },
  [BLOCK.STONE]: { name: 'Stone', solid: true, color: [0.55, 0.55, 0.58], hard: 1.4, tile: ATLAS.stone },
  [BLOCK.SAND]: { name: 'Sand', solid: true, color: [0.9, 0.82, 0.55], hard: 0.4, tile: ATLAS.sand },
  [BLOCK.WOOD]: {
    name: 'Log', solid: true, color: [0.45, 0.28, 0.12], hard: 1.0,
    tile: ATLAS.woodSide, tileTop: ATLAS.woodTop, tileBottom: ATLAS.woodTop,
  },
  [BLOCK.LEAVES]: {
    name: 'Leaves', solid: true, color: [0.2, 0.55, 0.22], hard: 0.3, transparent: true, tile: ATLAS.leaves,
  },
  [BLOCK.PLANK]: { name: 'Plank', solid: true, color: [0.72, 0.55, 0.3], hard: 0.8, tile: ATLAS.plank },
  [BLOCK.BRICK]: { name: 'Brick', solid: true, color: [0.7, 0.28, 0.22], hard: 1.2, tile: ATLAS.brick },
  [BLOCK.COBBLE]: { name: 'Cobble', solid: true, color: [0.45, 0.45, 0.48], hard: 1.3, tile: ATLAS.cobble },
  [BLOCK.GLASS]: {
    name: 'Glass', solid: true, color: [0.55, 0.75, 0.95], hard: 0.4, transparent: true, tile: ATLAS.glass,
  },
  [BLOCK.IRON]: { name: 'Iron Ore', solid: true, color: [0.7, 0.74, 0.8], hard: 1.8, tile: ATLAS.iron },
  [BLOCK.GOLD]: { name: 'Gold Ore', solid: true, color: [0.95, 0.78, 0.2], hard: 1.8, tile: ATLAS.gold },
  [BLOCK.BEDROCK]: { name: 'Bedrock', solid: true, color: [0.12, 0.12, 0.15], hard: 99, tile: ATLAS.bedrock },
  [BLOCK.KEEP]: { name: 'Keep Core', solid: true, color: [0.95, 0.75, 0.25], hard: 4, tile: ATLAS.keep },
  [BLOCK.TORCH]: { name: 'Torch', solid: false, color: [1.0, 0.7, 0.2], hard: 0.1, tile: ATLAS.plank },
  [BLOCK.LOOT]: {
    name: 'Loot Block', solid: true, color: [0.1, 0.55, 0.85], hard: 1.2, tile: ATLAS.iron, glow: true,
  },
  [BLOCK.LUCKY]: {
    name: 'Lucky Loot Block', solid: true, color: [0.95, 0.55, 0.1], hard: 1.2, tile: ATLAS.gold, glow: true,
  },
  [BLOCK.HELLSTONE]: {
    name: 'Hellstone', solid: true, color: [0.55, 0.12, 0.1], hard: 2.0, tile: ATLAS.stone,
  },
};

export function cssColor(id) {
  const c = BLOCK_META[id]?.color || [0.5, 0.5, 0.5];
  return `rgb(${Math.round(c[0] * 255)},${Math.round(c[1] * 255)},${Math.round(c[2] * 255)})`;
}

export function faceTile(meta, faceDy) {
  if (faceDy === 1 && meta.tileTop != null) return meta.tileTop;
  if (faceDy === -1 && meta.tileBottom != null) return meta.tileBottom;
  return meta.tile ?? ATLAS.stone;
}

export const TOOLS = {
  HAND: { id: 'hand', name: 'Bare Hands', mine: 1, damage: 8, view: 'hands' },
  WOOD_PICK: { id: 'wood_pick', name: 'Wood PickAxe', mine: 1.6, damage: 12, view: 'pick', color: 0x8b5a2b },
  STONE_PICK: { id: 'stone_pick', name: 'Stone PickAxe', mine: 2.4, damage: 16, view: 'pick', color: 0x8a8e96 },
  IRON_PICK: { id: 'iron_pick', name: 'Iron PickAxe', mine: 3.5, damage: 22, view: 'pick', color: 0xb0b6c0 },
  WOOD_SWORD: { id: 'wood_sword', name: 'Wood Blade', mine: 0.8, damage: 18, view: 'blade', color: 0x8b5a2b },
  IRON_SWORD: { id: 'iron_sword', name: 'Iron Blade', mine: 1.0, damage: 32, view: 'blade', color: 0xc0c4cc },
  PISTOL: { id: 'pistol', name: 'Pistol', mine: 0.6, damage: 28, view: 'pistol', color: 0x2a2e32, ammo: true },
  ASSAULT: { id: 'assault', name: 'Assault Rifle', mine: 0.5, damage: 38, view: 'rifle', color: 0x3a4038, ammo: true },
  SMG: { id: 'smg', name: 'Sub Machine Gun', mine: 0.5, damage: 30, view: 'smg', color: 0x555960, ammo: true },
  LASER: { id: 'laser', name: 'Laser Assault Rifle', mine: 0.5, damage: 45, view: 'laser', color: 0xd8dce0, ammo: true },
};

export const RECIPES = [
  {
    id: 'plank', name: 'Planks', category: 'materials',
    result: { type: 'block', id: BLOCK.PLANK, count: 4 },
    cost: [{ type: 'block', id: BLOCK.WOOD, count: 1 }],
    blurb: 'Cut timber for walls and floors.',
  },
  {
    id: 'torch', name: 'Torch', category: 'materials',
    result: { type: 'block', id: BLOCK.TORCH, count: 4 },
    cost: [{ type: 'block', id: BLOCK.WOOD, count: 1 }],
    blurb: 'Light the keep against the dark.',
  },
  {
    id: 'cobble', name: 'Cobble', category: 'materials',
    result: { type: 'block', id: BLOCK.COBBLE, count: 2 },
    cost: [{ type: 'block', id: BLOCK.STONE, count: 1 }],
    blurb: 'Rough stone for fortifying.',
  },
  {
    id: 'brick', name: 'Brick', category: 'materials',
    result: { type: 'block', id: BLOCK.BRICK, count: 4 },
    cost: [{ type: 'block', id: BLOCK.STONE, count: 2 }, { type: 'block', id: BLOCK.DIRT, count: 1 }],
    blurb: 'Build & fortify your keep.',
  },
  {
    id: 'glass', name: 'Glass', category: 'materials',
    result: { type: 'block', id: BLOCK.GLASS, count: 2 },
    cost: [{ type: 'block', id: BLOCK.SAND, count: 2 }],
    blurb: 'Smelt sand into panes.',
  },
  {
    id: 'wood_pick', name: 'Wood PickAxe', category: 'tools',
    result: { type: 'tool', id: 'wood_pick', count: 1 },
    cost: [{ type: 'block', id: BLOCK.WOOD, count: 3 }, { type: 'block', id: BLOCK.PLANK, count: 2 }],
    blurb: 'Faster digging for soft stone.',
  },
  {
    id: 'stone_pick', name: 'Stone PickAxe', category: 'tools',
    result: { type: 'tool', id: 'stone_pick', count: 1 },
    cost: [{ type: 'block', id: BLOCK.COBBLE, count: 4 }, { type: 'block', id: BLOCK.PLANK, count: 2 }],
    blurb: 'Break ore and hard rock.',
  },
  {
    id: 'iron_pick', name: 'Iron PickAxe', category: 'tools',
    result: { type: 'tool', id: 'iron_pick', count: 1 },
    cost: [{ type: 'block', id: BLOCK.IRON, count: 3 }, { type: 'block', id: BLOCK.PLANK, count: 2 }],
    blurb: 'Elite mining for deep veins.',
  },
  {
    id: 'wood_sword', name: 'Wood Blade', category: 'weapons',
    result: { type: 'tool', id: 'wood_sword', count: 1 },
    cost: [{ type: 'block', id: BLOCK.WOOD, count: 2 }, { type: 'block', id: BLOCK.PLANK, count: 1 }],
    blurb: 'Melee the night horde.',
  },
  {
    id: 'iron_sword', name: 'Iron Blade', category: 'weapons',
    result: { type: 'tool', id: 'iron_sword', count: 1 },
    cost: [{ type: 'block', id: BLOCK.IRON, count: 2 }, { type: 'block', id: BLOCK.PLANK, count: 1 }],
    blurb: 'Cut through armored undead.',
  },
  {
    id: 'pistol', name: 'Pistol', category: 'weapons',
    result: { type: 'tool', id: 'pistol', count: 1 },
    cost: [{ type: 'block', id: BLOCK.IRON, count: 2 }, { type: 'block', id: BLOCK.PLANK, count: 1 }],
    blurb: 'Sidearm. Uses Bullets.',
  },
  {
    id: 'assault', name: 'Assault Rifle', category: 'weapons',
    result: { type: 'tool', id: 'assault', count: 1 },
    cost: [{ type: 'block', id: BLOCK.IRON, count: 4 }, { type: 'block', id: BLOCK.WOOD, count: 2 }],
    blurb: 'High power full auto. Uses Bullets.',
  },
  {
    id: 'smg', name: 'Sub Machine Gun', category: 'weapons',
    result: { type: 'tool', id: 'smg', count: 1 },
    cost: [{ type: 'block', id: BLOCK.IRON, count: 3 }, { type: 'block', id: BLOCK.PLANK, count: 2 }],
    blurb: 'Fast spray for close hordes.',
  },
  {
    id: 'laser', name: 'Laser Assault Rifle', category: 'weapons',
    result: { type: 'tool', id: 'laser', count: 1 },
    cost: [{ type: 'block', id: BLOCK.GOLD, count: 2 }, { type: 'block', id: BLOCK.IRON, count: 3 }],
    blurb: 'Energy bursts. Uses Cells.',
  },
  {
    id: 'keep_reinforce', name: 'Reinforce Keep', category: 'structures',
    result: { type: 'keepHeal', count: 40 },
    cost: [{ type: 'block', id: BLOCK.BRICK, count: 8 }, { type: 'block', id: BLOCK.IRON, count: 2 }],
    blurb: 'Restore keep core integrity.',
  },
];
