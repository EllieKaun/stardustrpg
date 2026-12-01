guiSyncCrisp()
if (arcadeState != ArcadeState.Intermission) { exit }
if (instance_exists(oDeckBuilder) && oDeckBuilder.open) { exit }

var arcade = arcadeData().arcade
var guiWidth = display_get_gui_width()
var guiHeight = display_get_gui_height()

var deckOk = arcadeDeckValid()
var rects = intermissionButtonRects()

draw_set_font(uiFont())
draw_set_halign(fa_center)
draw_set_valign(fa_middle)
draw_set_color(c_white)
drawUiTextOutline(guiWidth / 2, guiHeight * 0.12, loc("arcade.battleOf") + string(arcade.battleIndex + 1) + "/" + string(arcade.total), guiHeight * 0.09)

drawButtonFrame(rects.cards.x, rects.cards.y, rects.cards.w, rects.cards.h)
drawUiTextOutline(rects.cards.x + rects.cards.w / 2, rects.cards.y + rects.cards.h / 2, loc("arcade.btnCards"), rects.cards.h * 0.4, c_black, 2, rects.cards.w * 0.9)

draw_set_alpha(deckOk ? 1 : 0.5)
drawButtonFrame(rects.next.x, rects.next.y, rects.next.w, rects.next.h)
drawUiTextOutline(rects.next.x + rects.next.w / 2, rects.next.y + rects.next.h / 2, loc("arcade.btnNextBattle"), rects.next.h * 0.4, c_black, 2, rects.next.w * 0.9)
draw_set_alpha(1)

if (!deckOk) {
    drawUiTextOutline(guiWidth / 2, rects.next.y + rects.next.h + guiHeight * 0.05, loc("arcade.deckTooSmall"), guiHeight * 0.045, c_black, 2, guiWidth * 0.9)
}

draw_set_halign(fa_left)
draw_set_valign(fa_top)
draw_set_color(c_white)
