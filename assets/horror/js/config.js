// Single source of tunables. TIME_SCALE is THE one time-speed constant:
// game minutes pass TIME_SCALE x faster than real time (user decision: 12 → 1:00→5:21 ≈ 22 real minutes).
export const TIME_SCALE = 12;

export const START_MINUTES = 60;          // 1:00 AM, in minutes after midnight
export const PIPE_BREAK_EVERY = 10;       // in-game minutes between pipe breaks
export const PIPE_FIX_SECONDS = 10;       // real seconds of holding FIX

export const CELL = 4;                    // metres per layout cell
export const EYE_HEIGHT = 1.65;
export const PLAYER_RADIUS = 0.32;
export const WALK_SPEED = 1.75;           // m/s (no running before 4 AM — M4)
export const HUG_DISTANCE = 0.7;          // m from a wall counts as hugging
export const HUG_MULT = 1.35;             // wall-hug speed multiplier
export const CORNER_TURN_TIME = 0.15;     // s for the 90° corner-assist ease
export const LOOK_SENS = 2.6;             // radians per full screen-width drag

export const MAX_PIXEL_RATIO = 1.5;
export const CCTV_W = 384, CCTV_H = 216, CCTV_FPS = 8;
