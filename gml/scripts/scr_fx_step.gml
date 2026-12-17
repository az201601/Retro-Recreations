/// scr_fx_step()
// Advances capsules, explosions, secret popups, and seamless audio loop points.

var sc_dx, pos;
sc_dx = 0;
if (!global.scroll_frozen)
{
    sc_dx = global.SCROLL_SPEED;
}

// Capsules scroll left at 0.5 px/f and cycle 3 frames at 7f/frame
with (obj_capsule)
{
    x -= sc_dx;
    anim_timer -= 1;
    if (anim_timer <= 0)
    {
        anim_timer = 7;
        frame_idx = (frame_idx + 1) mod 3;
    }
    if (x < -16) instance_destroy();
}

// Explosions scroll left at 0.5 px/f and step every 6 frames (PRG $B4A0)
with (obj_explosion)
{
    x -= sc_dx;
    step_timer -= 1;
    if (step_timer <= 0)
    {
        step_timer = 6;
        frame_idx += 1;
        if (frame_idx >= total_frames)
        {
            instance_destroy();
        }
    }
}

// Bonus score/1UP popups scroll left and linger 60 frames
with (obj_popup)
{
    x -= sc_dx;
    timer -= 1;
    if (timer <= 0) instance_destroy();
}

// Maintain exact ROM intro+loop seamless looping for BGM in GMS 1.4.1760
if (global.bgm_inst != noone && audio_is_playing(global.bgm_inst) && global.bgm_loop_end > global.bgm_loop_start)
{
    pos = audio_sound_get_track_position(global.bgm_inst);
    if (pos >= global.bgm_loop_start)
    {
        global.bgm_past_intro = true;
    }
    if (pos >= global.bgm_loop_end - 0.025)
    {
        audio_sound_set_track_position(global.bgm_inst, global.bgm_loop_start);
    }
    else if (global.bgm_past_intro && pos < global.bgm_loop_start - 0.05)
    {
        audio_sound_set_track_position(global.bgm_inst, global.bgm_loop_start + pos);
    }
}

// Maintain seamless loop for twin-volcano rumble SFX
if (global.rumble_inst != noone && audio_is_playing(global.rumble_inst))
{
    pos = audio_sound_get_track_position(global.rumble_inst);
    if (pos >= global.LOOP_VOLC_E - 0.025)
    {
        audio_sound_set_track_position(global.rumble_inst, global.LOOP_VOLC_S);
    }
}
