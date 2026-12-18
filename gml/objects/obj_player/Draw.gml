/// obj_player — Draw Event (depth = 0)
// Draws Vic Viper (including the baked-in NES red/orange/white thruster tile $DF)
// snapped to integer pixels so 0.5 px/f movement stays crisp on the 256x240 grid.

draw_sprite(spr_vic_viper, bank_frame, floor(x), floor(y));
