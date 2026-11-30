if (arcadeState != ArcadeState.Intermission) { exit }
if (instance_exists(oDeckBuilder) && oDeckBuilder.open) { exit }

var a = arcadeData().arcade
var gw = display_get_gui_width()

draw_set_halign(fa_center)
draw_set_valign(fa_top)
draw_set_color(c_white)
draw_text(gw / 2, 24, loc("arcade.battleOf") + string(a.battleIndex + 1) + "/" + string(a.total))
draw_text(gw / 2, 48, loc("arcade.hint"))
draw_set_halign(fa_left)
draw_set_color(c_white)
