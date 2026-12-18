/// scr_fx_step()
// Maintains exact ROM intro+loop seamless looping for BGM in GMS 1.4.1760.
// (Capsules, explosions, and popups will be added in Steps 7-8.)

var pos, loop_len, new_pos;

// Each intro+loop WAV stores intro + 1 full loop + 60 NES frames (~1.0 s) of
// authentic loop-2 audio past loop_end, so seeking once pos >= loop_end and
// preserving (pos - loop_end) never clips a note or drifts off the beat.
// A 4-frame cooldown avoids double-seeking if OpenAL's cached cursor lags 1 tick.
if (global.bgm_inst != noone && audio_is_playing(global.bgm_inst) && global.bgm_loop_end > global.bgm_loop_start)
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

// Note: snd_sfx_volcano_rumble ($0F) has no intro (exact 150 NES frames, ending
// in 45 frames of silence) and loops natively via audio_play_sound(..., true).
