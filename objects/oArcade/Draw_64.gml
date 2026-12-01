guiSyncCrisp()
if (arcadeState != ArcadeState.Intermission) { exit }
if (instance_exists(oDeckBuilder) && oDeckBuilder.open) { exit }

var arcade = arcadeData().arcade
var guiWidth = display_get_gui_width()
var guiHeight = display_get_gui_height()

draw_set_halign(fa_center)
draw_set_valign(fa_middle)
draw_set_color(c_white)
drawUiTextOutline(guiWidth / 2, guiHeight * 0.12, loc("arcade.battleOf") + string(arcade.battleIndex + 1) + "/" + string(arcade.total), guiHeight * 0.09)
drawUiTextOutline(guiWidth / 2, guiHeight * 0.22, loc("arcade.hint"), guiHeight * 0.05, c_black, 2, guiWidth * 0.9)
draw_set_halign(fa_left)
draw_set_valign(fa_top)
draw_set_color(c_white)
