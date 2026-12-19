/// scr_kill_enemy(enemy, suppress_drop)
// Remove enemy, score it, play its explosion SFX, spawn effect and eligible capsule.
// Always pass both arguments: GMS 1.4 validates a script's declared arity at compile time.
var en, x0, y0, pts, red, et, ex, suppress_drop;
en = argument0;
suppress_drop = argument1;
if (!instance_exists(en)) exit;
x0 = en.x; y0 = en.y; pts = en.score_pts; red = en.is_red; et = en.type;
if (en.slot >= 0 && en.slot < global.ENEMY_POOL && global.enemy_slot[en.slot] == en)
{
    global.enemy_slot[en.slot] = noone;
}
with (en) instance_destroy();
scr_add_score(pts);
ex = 1;
if (et == global.ET_FAN) ex = 0;
scr_spawn_explosion(x0, y0, ex);
audio_play_sound(snd_sfx_enemy_explode, 5, false);
if (red && !suppress_drop)
{
    scr_spawn_capsule(x0, y0);
}
