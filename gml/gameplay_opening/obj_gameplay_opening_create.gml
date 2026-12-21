// obj_gameplay_opening: Create. This is a limited first-screen slice.
// It is created by obj_area_intro; do not place it manually in the room.
opening_frame = 0;
opening_world_x = 72;
opening_speed = 0;
opening_camera = 0;
opening_facing = 1;
opening_moving_frame = 0;
opening_jump_frame = -1;
// Jump heights, measured in the FCEUX stationary A-button tap capture.
// Local index 0 is the input frame; 33 is the first landed frame.
opening_jump_y[0] = 0;
opening_jump_y[1] = -4;
opening_jump_y[2] = -8;
opening_jump_y[3] = -12;
opening_jump_y[4] = -15;
opening_jump_y[5] = -18;
opening_jump_y[6] = -21;
opening_jump_y[7] = -23;
opening_jump_y[8] = -25;
opening_jump_y[9] = -27;
opening_jump_y[10] = -29;
opening_jump_y[11] = -31;
opening_jump_y[12] = -32;
opening_jump_y[13] = -33;
opening_jump_y[14] = -34;
opening_jump_y[15] = -34;
opening_jump_y[16] = -34;
opening_jump_y[17] = -34;
opening_jump_y[18] = -34;
opening_jump_y[19] = -34;
opening_jump_y[20] = -33;
opening_jump_y[21] = -32;
opening_jump_y[22] = -31;
opening_jump_y[23] = -29;
opening_jump_y[24] = -27;
opening_jump_y[25] = -25;
opening_jump_y[26] = -23;
opening_jump_y[27] = -21;
opening_jump_y[28] = -18;
opening_jump_y[29] = -15;
opening_jump_y[30] = -12;
opening_jump_y[31] = -8;
opening_jump_y[32] = -4;
opening_jump_y[33] = 0;
alarm[0] = 1;
