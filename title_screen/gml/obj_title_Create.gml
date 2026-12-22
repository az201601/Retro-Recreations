/// obj_title - Create event (GameMaker Studio 1.4.1760)
/// Recreates the NES SMB1 title screen with:
///   - (C)1985 NINTENDO removed (clean sky in those tiles)
///   - "Kiwi Edition" tag on the board to the right of SUPER
///   - "A Fan Project by KiwiTasticStreamer" centered below the board
///   - 1 PLAYER GAME / 2 PLAYER GAME menu and mushroom cursor at exact original positions
///   - 48-frame NES coin shimmer cycle, SELECT toggle, START -> WORLD 1-1 lives card -> room_goto

image_speed = 0;

// --- Key bindings (change these constants if you prefer other keys) ---
// Real NES mapping translated to keyboard:
//   START  = Enter (vk_enter)
//   SELECT = Shift (vk_shift) -- using keyboard_check_pressed so holding Shift toggles ONCE per press.
START_KEY  = vk_enter;
SELECT_KEY = vk_shift;

// Room to enter AFTER the authentic WORLD 1-1 lives card sequence finishes.
// IMPORTANT: GMS 1.4 compiles room names into room asset constants at compile time,
// so you MUST either have a room asset named "rm_world1_1" in your project, OR change
// the line below to your own World 1-1 room's name (for example: target_room = rm_level1;).
target_room = rm_world1_1;

// Font lookup string for spr_smb_font (subimage index = string_pos(ch, charset) - 1):
//   positions 1..10  = '0'..'9'  -> subimages 0..9  (BG tiles 0x00..0x09)
//   positions 11..36 = 'A'..'Z'  -> subimages 10..35 (BG tiles 0x0A..0x23)
//   positions 37..62 = 'a'..'z'  -> subimages 36..61 (custom 8x8 lowercase, baseline row 6)
//   position  63     = '-'       -> subimage 62     (BG tile 0x28)
// Subimage 63 is the NES multiplication sign (BG tile 0x29). We draw it directly by number
// (draw_sprite(spr_smb_font, 63, x, y)) so all GML files stay 100% ASCII with no encoding issues.
global.smb_charset = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz-";

// --- State variables ---
menu_index = 0;     // 0 = 1 PLAYER GAME selected (cursor y=144), 1 = 2 PLAYER GAME selected (cursor y=160)
coin_t     = 0;     // 0..47 coin shimmer phase counter
coin_sub   = 0;     // coin sprite subimage on title (0, 1 or 2 from spr_coin's 4 subimages)
phase      = 0;     // 0 = title screen idle, 1 = running the START -> WORLD 1-1 card sequence
sk         = 0;     // sequence frame counter (NES frame k corresponds to sk = k - 1)

// --- Optional crisp 2x pixel-perfect window (uncomment these 3 lines below if desired) ---
// Keeps the room logical size 256x240 and displays it at exactly 512x480 (2x integer scale).
// Also untick "Interpolate colours between pixels" in Global Game Settings > Windows > Graphics.
// surface_resize(application_surface, 256, 240);
// window_set_size(512, 480);
// window_center();
