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
};

export const BLOCK_META = {
  [BLOCK.AIR]: { name: 'Air', solid: false, color: [0, 0, 0], hard: 0 },
  [BLOCK.GRASS]: { name: 'Grass', solid: true, color: [0.35, 0.7, 0.28], top: [0.3, 0.65, 0.25], hard: 0.5 },
  [BLOCK.DIRT]: { name: 'Dirt', solid: true, color: [0.55, 0.35, 0.18], hard: 0.5 },
  [BLOCK.STONE]: { name: 'Stone', solid: true, color: [0.55, 0.55, 0.58], hard: 1.4 },
  [BLOCK.SAND]: { name: 'Sand', solid: true, color: [0.9, 0.82, 0.55], hard: 0.4 },
  [BLOCK.WOOD]: { name: 'Log', solid: true, color: [0.45, 0.28, 0.12], top: [0.55, 0.4, 0.2], hard: 1.0 },
  [BLOCK.LEAVES]: { name: 'Leaves', solid: true, color: [0.2, 0.55, 0.22], hard: 0.3, transparent: true },
  [BLOCK.PLANK]: { name: 'Plank', solid: true, color: [0.72, 0.55, 0.3], hard: 0.8 },
  [BLOCK.BRICK]: { name: 'Brick', solid: true, color: [0.7, 0.28, 0.22], hard: 1.2 },
  [BLOCK.COBBLE]: { name: 'Cobble', solid: true, color: [0.45, 0.45, 0.48], hard: 1.3 },
  [BLOCK.GLASS]: { name: 'Glass', solid: true, color: [0.55, 0.75, 0.95], hard: 0.4, transparent: true },
  [BLOCK.IRON]: { name: 'Iron Ore', solid: true, color: [0.7, 0.74, 0.8], hard: 1.8 },
  [BLOCK.GOLD]: { name: 'Gold Ore', solid: true, color: [0.95, 0.78, 0.2], hard: 1.8 },
  [BLOCK.BEDROCK]: { name: 'Bedrock', solid: true, color: [0.12, 0.12, 0.15], hard: 99 },
  [BLOCK.KEEP]: { name: 'Keep Core', solid: true, color: [0.95, 0.75, 0.25], hard: 4 },
  [BLOCK.TORCH]: { name: 'Torch', solid: false, color: [1.0, 0.7, 0.2], hard: 0.1 },
};

export function cssColor(id) {
  const c = BLOCK_META[id]?.color || [0.5, 0.5, 0.5];
  return `rgb(${Math.round(c[0] * 255)},${Math.round(c[1] * 255)},${Math.round(c[2] * 255)})`;
}

export const TOOLS = {
  HAND: { id: 'hand', name: 'Bare Hands', mine: 1, damage: 8, slot: 'tool' },
  WOOD_PICK: { id: 'wood_pick', name: 'Wood Pick', mine: 1.6, damage: 12, slot: 'tool' },
  STONE_PICK: { id: 'stone_pick', name: 'Stone Pick', mine: 2.4, damage: 16, slot: 'tool' },
  IRON_PICK: { id: 'iron_pick', name: 'Iron Pick', mine: 3.5, damage: 22, slot: 'tool' },
  WOOD_SWORD: { id: 'wood_sword', name: 'Wood Blade', mine: 0.8, damage: 18, slot: 'tool' },
  IRON_SWORD: { id: 'iron_sword', name: 'Iron Blade', mine: 1.0, damage: 32, slot: 'tool' },
};

export const RECIPES = [
  {
    id: 'plank',
    name: 'Planks',
    result: { type: 'block', id: BLOCK.PLANK, count: 4 },
    cost: [{ type: 'block', id: BLOCK.WOOD, count: 1 }],
    blurb: 'Cut timber for walls and floors.',
  },
  {
    id: 'stick_torch',
    name: 'Torch',
    result: { type: 'block', id: BLOCK.TORCH, count: 4 },
    cost: [{ type: 'block', id: BLOCK.WOOD, count: 1 }],
    blurb: 'Light the keep against the dark.',
  },
  {
    id: 'cobble',
    name: 'Cobble',
    result: { type: 'block', id: BLOCK.COBBLE, count: 2 },
    cost: [{ type: 'block', id: BLOCK.STONE, count: 1 }],
    blurb: 'Rough stone for fortifying.',
  },
  {
    id: 'brick',
    name: 'Brick',
    result: { type: 'block', id: BLOCK.BRICK, count: 4 },
    cost: [
      { type: 'block', id: BLOCK.STONE, count: 2 },
      { type: 'block', id: BLOCK.DIRT, count: 1 },
    ],
    blurb: 'Build & fortify your keep.',
  },
  {
    id: 'glass',
    name: 'Glass',
    result: { type: 'block', id: BLOCK.GLASS, count: 2 },
    cost: [{ type: 'block', id: BLOCK.SAND, count: 2 }],
    blurb: 'Smelt sand into panes.',
  },
  {
    id: 'wood_pick',
    name: 'Wood Pick',
    result: { type: 'tool', id: 'wood_pick', count: 1 },
    cost: [
      { type: 'block', id: BLOCK.WOOD, count: 3 },
      { type: 'block', id: BLOCK.PLANK, count: 2 },
    ],
    blurb: 'Faster digging for soft stone.',
  },
  {
    id: 'stone_pick',
    name: 'Stone Pick',
    result: { type: 'tool', id: 'stone_pick', count: 1 },
    cost: [
      { type: 'block', id: BLOCK.COBBLE, count: 4 },
      { type: 'block', id: BLOCK.PLANK, count: 2 },
    ],
    blurb: 'Break ore and hard rock.',
  },
  {
    id: 'iron_pick',
    name: 'Iron Pick',
    result: { type: 'tool', id: 'iron_pick', count: 1 },
    cost: [
      { type: 'block', id: BLOCK.IRON, count: 3 },
      { type: 'block', id: BLOCK.PLANK, count: 2 },
    ],
    blurb: 'Elite mining for deep veins.',
  },
  {
    id: 'wood_sword',
    name: 'Wood Blade',
    result: { type: 'tool', id: 'wood_sword', count: 1 },
    cost: [
      { type: 'block', id: BLOCK.WOOD, count: 2 },
      { type: 'block', id: BLOCK.PLANK, count: 1 },
    ],
    blurb: 'Melee the night horde.',
  },
  {
    id: 'iron_sword',
    name: 'Iron Blade',
    result: { type: 'tool', id: 'iron_sword', count: 1 },
    cost: [
      { type: 'block', id: BLOCK.IRON, count: 2 },
      { type: 'block', id: BLOCK.PLANK, count: 1 },
    ],
    blurb: 'Cut through armored undead.',
  },
  {
    id: 'keep_reinforce',
    name: 'Reinforce Keep',
    result: { type: 'keepHeal', count: 40 },
    cost: [
      { type: 'block', id: BLOCK.BRICK, count: 8 },
      { type: 'block', id: BLOCK.IRON, count: 2 },
    ],
    blurb: 'Restore keep core integrity.',
  },
];
