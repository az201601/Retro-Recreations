/// scr_apply_sprite_offsets()
// Applies the exact ROM-derived (xorig, yorig) anchor offsets from
// assets/sprites/sprites_manifest.json at startup so sprites stay pixel-aligned
// without manually typing offsets (including negative ones) in GMS 1.4.
// (Setting them in the IDE matches identically; new sprites are added here each step.)

sprite_set_offset(spr_vic_viper, 10, 0);
sprite_set_offset(spr_player_death, 6, 0);
sprite_set_offset(spr_option, 8, -3);
sprite_set_offset(spr_shot, 0, -7);
sprite_set_offset(spr_double, -9, 0);
sprite_set_offset(spr_laser, 0, -7);
sprite_set_offset(spr_missile_fall, -1, 0);
sprite_set_offset(spr_missile_ground, 0, -8);
sprite_set_offset(spr_shield_blue, -15, 1);
sprite_set_offset(spr_shield_red, -15, 1);
sprite_set_offset(spr_capsule_red, 0, -1);
sprite_set_offset(spr_capsule_blue, 0, -1);
sprite_set_offset(spr_fan_blue, -1, -1);
sprite_set_offset(spr_fan_red, -1, -1);
sprite_set_offset(spr_rugal_blue, 0, 0);
sprite_set_offset(spr_rugal_red, 0, 0);
sprite_set_offset(spr_garun_blue, 0, 0);
sprite_set_offset(spr_garun_red, 0, 0);
sprite_set_offset(spr_jumper_blue, 0, 0);
sprite_set_offset(spr_jumper_red, 0, 0);
sprite_set_offset(spr_exp_fan, 0, 0);
sprite_set_offset(spr_exp_enemy, 0, 0);
sprite_set_offset(spr_popup_5000, -1, -5);
sprite_set_offset(spr_popup_1up, -1, -1);
