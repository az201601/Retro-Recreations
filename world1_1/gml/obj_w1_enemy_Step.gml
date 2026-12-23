/// obj_w1_enemy - Step event

var p, steps, i, dx, edge_x, edge_y, tile_a, tile_b, overlap;
p = instance_find(obj_mario, 0);
if (p == noone || global.w1_phase != 0) {
    exit;
}

if (state == 1) {
    dead_timer += 1;
    if (dead_timer >= 28) {
        instance_destroy();
    }
    exit;
}

// Keep distant enemies dormant until Mario approaches them.
if (abs(x - p.x) > 320) {
    exit;
}

if (state == 0) {
    walk_frame = (walk_frame + 1) mod 20;
}

// Move horizontally in small increments and turn at solid tiles.
steps = ceil(abs(hsp));
if (steps < 1) {
    steps = 1;
}
dx = hsp / steps;
for (i = 0; i < steps; i += 1) {
    if (dx > 0) {
        edge_x = x + 14 + dx;
    } else {
        edge_x = x + 2 + dx;
    }
    if (scr_w1_solid_at(edge_x, y + 4) || scr_w1_solid_at(edge_x, y + 14)) {
        if (state == 0) {
            hsp = -hsp;
        } else {
            hsp = 0;
        }
        break;
    }
    x += dx;
}

// Fall onto pipes, blocks, stairs, or ground.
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
        edge_y = y + enemy_h + dx;
        tile_a = scr_w1_tile_at(x + 3, edge_y);
        tile_b = scr_w1_tile_at(x + 12, edge_y);
        if (tile_a > 0 || tile_b > 0) {
            y = floor(edge_y / 16) * 16 - enemy_h;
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

if (p.dead != 0) {
    exit;
}
overlap = (x + 14 > p.x + 2 && x + 2 < p.x + 14 && y + 14 > p.y + 2 && y + 2 < p.y + p.player_h);
if (overlap) {
    if (p.vsp >= 0 && p.prev_y + p.player_h <= y + 10) {
        // A stomp flattens a Goomba or turns a Koopa into a stationary shell.
        if (kind == 1 && state == 0) {
            state = 2;
            hsp = 0;
            dead_timer = 0;
            global.w1_score += 100;
        } else if (state == 2 && abs(hsp) < 0.1) {
            if (p.x + 8 < x + 8) {
                hsp = 3;
            } else {
                hsp = -3;
            }
            global.w1_score += 100;
        } else if (state == 2) {
            scr_w1_hurt_player(p, 0);
        } else {
            state = 1;
            dead_timer = 0;
            hsp = 0;
            global.w1_score += 100;
        }
        p.vsp = -3.2;
        p.on_ground = false;
    } else if (state == 2 && abs(hsp) < 0.1) {
        // Walking into a stationary shell kicks it away from Mario.
        if (p.x + 8 < x + 8) {
            hsp = 3;
        } else {
            hsp = -3;
        }
    } else {
        scr_w1_hurt_player(p, 0);
    }
}
