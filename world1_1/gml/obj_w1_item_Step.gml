/// obj_w1_item - Step event

var p, edge_x, edge_y, i, steps, dx, overlap;
pop_timer += 1;
if (pop_timer <= 8) {
    y -= 1;
    exit;
}

// Mushroom/1-up moves along the ground and reverses at walls.
if (hsp > 0) {
    edge_x = x + 13 + hsp;
} else {
    edge_x = x + 2 + hsp;
}
if (scr_w1_solid_at(edge_x, y + 8)) {
    hsp = -hsp;
} else {
    x += hsp;
}

vsp += 0.22;
if (vsp > 4) {
    vsp = 4;
}
steps = ceil(abs(vsp));
if (steps < 1) {
    steps = 1;
}
dx = vsp / steps;
for (i = 0; i < steps; i += 1) {
    if (dx > 0) {
        edge_y = y + 16 + dx;
        if (scr_w1_solid_at(x + 3, edge_y) || scr_w1_solid_at(x + 12, edge_y)) {
            y = floor(edge_y / 16) * 16 - 16;
            vsp = 0;
            break;
        }
    }
    y += dx;
}
if (y > 260) {
    instance_destroy();
    exit;
}

p = instance_find(obj_mario, 0);
if (p == noone || p.dead != 0 || global.w1_phase != 0) {
    exit;
}
overlap = (x + 14 > p.x + 2 && x + 2 < p.x + 14 && y + 14 > p.y + 2 && y + 2 < p.y + p.player_h);
if (overlap) {
    if (kind == 2) {
        if (global.w1_lives < 9) {
            global.w1_lives += 1;
        }
        global.w1_score += 1000;
    } else if (p.mario_power == 0) {
        p.mario_power = 1;
        p.player_h = 32;
        p.y -= 16;
        p.invuln = 60;
        global.w1_score += 1000;
    } else {
        global.w1_score += 1000;
    }
    instance_destroy();
}
