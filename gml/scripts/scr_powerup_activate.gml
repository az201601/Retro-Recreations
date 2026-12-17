/// scr_powerup_activate()
// Handles pressing/holding B to activate the highlighted power-up (PRG $8974-$89E2).

if (global.gstate != global.GS_PLAY
    && global.gstate != global.GS_VOLCANO_WAIT
    && global.gstate != global.GS_POST_VOLCANO
    && global.gstate != global.GS_BOSS
    && global.gstate != global.GS_POST_BOSS)
{
    exit;
}
if (!instance_exists(global.player_inst) || !global.player_inst.alive)
{
    exit;
}
if ((global.in_held & 64) == 0)
{
    exit;
}

switch (global.cursor)
{
    case 1: // SPEED UP (PRG $89A1: uncapped counter, movement clamped at (lvl+2)/2 <= 8.0)
        global.speed_lvl += 1;
        global.cursor = 0;
        audio_play_sound(snd_sfx_powerup, 7, false);
        break;

    case 2: // MISSILE (PRG $89AF)
        if (global.has_missile == 0)
        {
            global.has_missile = 1;
            global.cursor = 0;
            audio_play_sound(snd_sfx_powerup, 7, false);
        }
        break;

    case 3: // DOUBLE (PRG $89BB)
        if (global.weapon != global.WPN_DOUBLE)
        {
            global.weapon = global.WPN_DOUBLE;
            global.cursor = 0;
            audio_play_sound(snd_sfx_powerup, 7, false);
        }
        break;

    case 4: // LASER (PRG $89CF)
        if (global.weapon != global.WPN_LASER)
        {
            global.weapon = global.WPN_LASER;
            global.cursor = 0;
            audio_play_sound(snd_sfx_powerup, 7, false);
        }
        break;

    case 5: // OPTION (PRG $89D3: max 2)
        if (global.options < global.OPT_MAX)
        {
            global.options += 1;
            global.cursor = 0;
            audio_play_sound(snd_sfx_powerup, 7, false);
        }
        break;

    case 6: // ? SHIELD (PRG $8997: 5 HP, cannot reactivate while active)
        if (global.shield_hp == 0)
        {
            global.shield_hp = global.SHIELD_MAX_HP;
            global.cursor = 0;
            audio_play_sound(snd_sfx_powerup, 7, false);
        }
        break;
}
