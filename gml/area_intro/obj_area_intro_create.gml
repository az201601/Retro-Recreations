// obj_area_intro: Create event. Room speed must be 60.
// The title creates this object in its Step event; the first Draw is black.
intro_frame = 0;
intro_finished = false;
// Alarm events are processed before normal Step events. Since this object is
// created during the title's Step, the first alarm runs on the next frame.
alarm[0] = 1;
