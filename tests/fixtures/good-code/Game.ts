// seeded RNG
let seed = 12345;
function rand() { seed = (seed * 1103515245 + 12345) % 2147483648; return seed / 2147483648; }

const STEP = 1/60;
let acc = 0;
function fixedUpdate(dt: number) {
    player.x += speed * dt;  // dt là fixed step, OK
}
function update(dt: number) {
    acc += Math.min(dt, 0.1);
    while (acc >= STEP) { fixedUpdate(STEP); acc -= STEP; }
    render(acc / STEP);
}
function render(alpha: number) { /* visual only */ }
