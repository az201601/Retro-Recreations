/// scr_apply_sprite_offsets()
// Applies the exact ROM-derived (xorig, yorig) anchor offsets from
// assets/sprites/sprites_manifest.json at startup so sprites stay pixel-aligned
// without manually typing offsets in the GMS 1.4 sprite editor.
// (Setting them in the IDE matches identically; new sprites are added here each step.)

sprite_set_offset(spr_vic_viper, 10, 0);
sprite_set_offset(spr_player_death, 6, 0);
