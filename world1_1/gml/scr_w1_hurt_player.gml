/// scr_w1_hurt_player(player_id, force_death)
/// Regular enemy contact shrinks powered Mario; a pit or expired timer always costs a life.

var p;
p = argument0;
if (p == noone || p.dead != 0 || p.invuln > 0) {
    return;
}

if (argument1 == 0 && p.mario_power != 0) {
    p.mario_power = 0;
    p.player_h = 16;
    p.y += 16;
    p.invuln = 90;
    p.vsp = -1.5;
    return;
}

p.mario_power = 0;
p.player_h = 16;
p.dead = 1;
p.dead_timer = 0;
p.hsp = 0;
p.vsp = -4;
if (p.life_counted == 0) {
    global.w1_lives -= 1;
    p.life_counted = 1;
}
