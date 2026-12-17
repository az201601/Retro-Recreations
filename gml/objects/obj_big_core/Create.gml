/// obj_big_core — Create Event (Depth = 0, Visible = true)

depth = 0;
entered = false;
dying = false;
death_timer = 0;
barrier_dmg = 0;  // 0..5 = barrier frames ($B8EF), >= 6 = destroyed
core_state = 0;   // 0=red invuln, 1..4=cyan vuln, 5=red warning, 6=self-destruct
core_timer = 180;
fire_timer = global.BC_FIRE[clamp(global.rank, 0, 8)];
