/// scr_fx_step()
// Advances power-up capsules, exact ROM intro+loop seamless BGM looping, and
// BGM fade-outs in GMS 1.4.1760. (Explosions and popups are added in Step 8.)

var sc_dx, pos, loop_len, new_pos, target_gain;

sc_dx = 0;
if (!global.scroll_frozen)
{
    sc_dx = global.scroll_dx;
}

// Power-up capsules scroll left with the terrain (0.5 px/f normally, 0 when frozen),
// cycle 3 frames at 6f/frame (PRG $ADF1), and despawn at x < 8 (PRG $AEF4).
with (obj_capsule)
{
    x -= sc_dx;
    anim_timer -= 1;
    if (anim_timer <= 0)
    {
        anim_timer = 6;
        frame_idx = (frame_idx + 1) mod 3;
    }
    if (x < 8)
    {
        instance_destroy();
    }
}

// Each intro+loop WAV stores intro + 1 full loop + 60 NES frames (~1.0 s) of
// authentic loop-2 audio past loop_end, so seeking once pos >= loop_end and
// preserving (pos - loop_end) never clips a note or drifts off the beat.
// A 4-frame cooldown avoids double-seeking if OpenAL's cached cursor lags 1 tick.
if (global.bgm_inst != noone && audio_is_playing(global.bgm_inst))
{
    if (global.bgm_loop_end > global.bgm_loop_start)
    {
        pos = audio_sound_get_track_position(global.bgm_inst);
        loop_len = global.bgm_loop_end - global.bgm_loop_start;
        if (pos >= global.bgm_loop_start)
        {
            global.bgm_past_intro = true;
        }
        if (global.frame_count - global.bgm_last_seek_frame >= 4)
        {
            if (pos >= global.bgm_loop_end)
            {
                new_pos = global.bgm_loop_start + (pos - global.bgm_loop_end);
                while (new_pos >= global.bgm_loop_end)
                {
                    new_pos -= loop_len;
                }
                audio_sound_set_track_position(global.bgm_inst, new_pos);
                global.bgm_last_seek_frame = global.frame_count;
            }
            else if (global.bgm_past_intro && pos < global.bgm_loop_start - 0.05)
            {
                // Fallback if a >1 s OS/window stall let OpenAL wrap past EOF back to 0.0
                new_pos = global.bgm_loop_start + pos;
                while (new_pos >= global.bgm_loop_end)
                {
                    new_pos -= loop_len;
                }
                audio_sound_set_track_position(global.bgm_inst, new_pos);
                global.bgm_last_seek_frame = global.frame_count;
            }
        }
    }

    // ROM-accurate BGM fade-outs (PRG $837A-$839A, $ED1A-$ED3D, $EEE6-$EF20):
    //   $0300..$0400 (768..1024): fade out $93 as terrain enters from the right
    //   $0B00..$0C00 (2816..3072): fade out $96 before the twin volcanoes
    // Keyed to scroll_x so normal 0.5 px/f scroll fades over 512f (~8.5 s,
    // matching the ROM's 48f * 11 = 528f ramp) and Tab fast-forward stays synced.
    target_gain = 1;
    if (global.bgm_snd == snd_bgm_stage_intro && global.scroll_x >= global.SC_STAGE1_FADE && global.scroll_x < global.SC_STAGE1_BGM)
    {
        target_gain = clamp(1 - (global.scroll_x - global.SC_STAGE1_FADE) / 256, 0, 1);
    }
    else if (global.bgm_snd == snd_bgm_stage1 && global.scroll_x >= global.SC_VOLCANO_FADE && global.scroll_x < global.SC_VOLCANO_STOP)
    {
        target_gain = clamp(1 - (global.scroll_x - global.SC_VOLCANO_FADE) / 256, 0, 1);
    }
    if (abs(target_gain - global.bgm_gain) > 0.001)
    {
        audio_sound_gain(global.bgm_inst, target_gain, 0);
        global.bgm_gain = target_gain;
    }
}

// Step 8 explosion animation, popup drift/lifetime, enemy motion & ROM spawner.
with (obj_explosion)
{
    x -= global.scroll_dx;
    step_timer -= 1;
    if (step_timer <= 0)
    {
        step_timer = 6;
        frame_idx += 1;
        if (frame_idx >= total_frames) instance_destroy();
    }
}
with (obj_popup)
{
    x -= global.scroll_dx;
    timer -= 1;
    if (timer <= 0) instance_destroy();
}

if (global.gstate == global.GS_PLAY)
{
    scr_spawner_step();
    scr_enemies_step();
}

// Note: snd_sfx_volcano_rumble ($0F) has no intro (exact 150 NES frames, ending
// in 45 frames of silence) and loops natively via audio_play_sound(..., true).
