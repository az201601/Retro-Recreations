// obj_area_intro: Alarm 0 event. Advance exactly once per game frame.
intro_frame += 1;
if (intro_frame >= 152) {
    intro_finished = true;
    // The original begins rendering AREA 1 / ROUND 1 gameplay here.
    // The user event creates the first gameplay opening controller.
    event_user(0);
} else {
    alarm[0] = 1;
}
