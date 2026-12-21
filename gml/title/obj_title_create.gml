// obj_title: Create event. Requires room_speed = 60.
// Frame numbering follows the FCEUX power-on capture, starting at 1.
title_frame = 0;
title_x = 265;
title_arrived = false;
title_arrival_frame = 265;
title_idle = 0;
title_phase = 0;       // 0 = title, 1 = two-frame black-background transition, 2 = handoff
title_transition_frame = 0;
title_destination = 0; // 0 = player start, 1 = attract demo
title_queued_start = false;
title_queued_select = false;
title_music = audio_play_sound(snd_title, 1, false);
