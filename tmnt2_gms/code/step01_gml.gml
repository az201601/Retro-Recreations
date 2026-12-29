// =====================================================================
// STEP 1 — Title screen + attract/demo cycle   (GameMaker Studio 1.4.1760)
// Copy each block into the matching object / event.
// Objects: obj_director (Persistent, placed ONLY in room_copyright)
//          obj_attract_actor (created by the director, never placed)
// Rooms must have Speed = 60 (GM1.4 defaults to 30!)
// =====================================================================


// ---------------------------------------------------------------------
// obj_director :: Create
// ---------------------------------------------------------------------
scene       = "copyright";              // copyright -> title -> black -> demo -> title ...
timer       = room_speed * 4.25;        // measured: copyright 255 frames @60fps
cursor_row  = 0;                        // 0 = "1 TURTLE", 1 = "2 TURTLES"
global.players = 1;
spawn_pending = false;                  // actor is spawned AFTER the room change (see Step)

demo_index  = 0;
demo_room[0] = room_demo_hallway;   demo_time[0] = 50;  demo_actor[0] = spr_leo_walk;
demo_room[1] = room_demo_street;    demo_time[1] = 32;  demo_actor[1] = spr_mike_walk;
demo_room[2] = room_demo_waterfront;demo_time[2] = 56;  demo_actor[2] = spr_don_walk;
demo_room[3] = room_demo_parking;   demo_time[3] = 48;  demo_actor[3] = spr_mike_walk;
demo_room[4] = room_demo_corridor;  demo_time[4] = 24;  demo_actor[4] = spr_raph_walk;
demo_room[5] = room_demo_bossroom;  demo_time[5] = 22;  demo_actor[5] = spr_don_walk;
// (Rooftop segment skipped in Step 1 — plate not rebuilt yet. See README.)

// For quick testing set the times above to 6 temporarily, then restore.


// ---------------------------------------------------------------------
// obj_director :: Step
// ---------------------------------------------------------------------
timer -= 1;

if (scene == "copyright")
{
    if (timer <= 0)
    {
        room_goto(room_title);
        scene = "title";
        timer = room_speed * 4.3;       // measured title length
        cursor_row = 0;
    }
}
else if (scene == "title")
{
    if (keyboard_check_pressed(vk_up))   cursor_row = 0;
    if (keyboard_check_pressed(vk_down)) cursor_row = 1;

    global.players = cursor_row + 1;

    // STEP 2 HOOK: confirming should go to the turtle-select screen.
    // In Step 1 it goes straight to the demo (same as attract timeout).
    if (keyboard_check_pressed(vk_enter) || keyboard_check_pressed(ord("Z")))
    {
        timer = 0;                      // fall through to attract start below
    }

    if (timer <= 0)
    {
        room_goto(room_black);
        scene = "black";
        timer = room_speed * 0.85;      // measured black pause
    }
}
else if (scene == "black")
{
    if (timer <= 0)
    {
        demo_index = 0;
        StartDemoStage();
    }
}
else if (scene == "demo")
{
    // Spawn on the first step AFTER room_goto has taken effect.
    // (Creating instances in the same step as room_goto() puts them in the old room.)
    // Ground line y=200 is a Step-1 placeholder; real floor heights come later.
    if (spawn_pending)
    {
        spawn_pending = false;
        var actor = instance_create(48, 200, obj_attract_actor);
        actor.sprite_index = demo_actor[demo_index];
        actor.image_speed  = 0.15;          // ~1 walk frame every 7 steps @60fps
        actor.dir = 1;

        if (demo_index == 5)                // boss room: boss idle on the right
        {
            var boss = instance_create(196, 200, obj_attract_actor);
            boss.sprite_index = spr_boss_idle;
            boss.image_speed  = 0;
            boss.stationary   = true;
        }
    }

    if (timer <= 0)
    {
        demo_index += 1;
        if (demo_index > 5)             // demo cycle finished -> title
        {
            room_goto(room_title);
            scene = "title";
            timer = room_speed * 4.3;
            cursor_row = 0;
        }
        else
        {
            StartDemoStage();
        }
    }
}


// ---------------------------------------------------------------------
// obj_director :: Draw   (title cursor only)
// Cursor sprite is 18x18. Row 1 at (71,172); row 2 is 16px lower.
// (71,172) and the 16px row gap were measured on scr_title.png.
// ---------------------------------------------------------------------
if (scene == "title")
{
    draw_sprite(spr_menu_cursor, 0, 71, 172 + cursor_row * 16);
}


// ---------------------------------------------------------------------
// SCRIPT: StartDemoStage   (create a script resource with this code)
// Called by the director. Spawns the placeholder walking actor.
// Ground line y=200 is a Step-1 placeholder; real per-stage floor
// heights are measured in the gameplay step.
// ---------------------------------------------------------------------
/// StartDemoStage()
room_goto(demo_room[demo_index]);
scene = "demo";
timer = room_speed * demo_time[demo_index];
spawn_pending = true;   // director actually spawns the actor next step, in the new room


// ---------------------------------------------------------------------
// obj_attract_actor :: Create
// ---------------------------------------------------------------------
dir        = 1;
speed_x    = 0.6;
stationary = false;


// ---------------------------------------------------------------------
// obj_attract_actor :: Step
// Placeholder pacing: walk, flip at the room edges. Replace with real
// AI in the gameplay step. If stationary, just stay put (boss).
// ---------------------------------------------------------------------
if (!stationary)
{
    x += dir * speed_x;

    if (x > 210) { dir = -1; }
    if (x < 28)  { dir =  1; }

    image_xscale = dir;                 // flip sprite to face movement
}
