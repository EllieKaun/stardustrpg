guiSyncCrisp()
if (arcadeState != ArcadeState.Intermission) { exit }
if (instance_exists(oDeckBuilder) && oDeckBuilder.open) { exit }

var arcade = arcadeData().arcade
var guiWidth = display_get_gui_width()
var guiHeight = display_get_gui_height()

var mouseX = device_mouse_x_to_gui(0)
var mouseY = device_mouse_y_to_gui(0)
var buttons = intermissionButtons()

draw_set_font(uiFont())
draw_set_halign(fa_center)
draw_set_valign(fa_middle)
draw_set_color(c_white)
drawUiTextOutline(guiWidth / 2, 
                guiHeight * 0.12, 
                loc("arcade.battleOf") + string(arcade.battleIndex + 1) + "/" + string(arcade.total), 
                guiHeight * 0.09)

for (var buttonIndex = 0; buttonIndex < array_length(buttons); buttonIndex++) {
    var button = buttons[buttonIndex]
    var hovered = button.enabled && !global.uiModal
        && pointInRect(mouseX, mouseY, button.x, button.y, button.w, button.h)
    if (hovered) {
        drawStretchedOutline(sprDialogConfirm, button.x, button.y, button.w, button.h, c_yellow, max(2, round(guiScale())))
    }
    draw_sprite_stretched_ext(sprDialogConfirm, 0, button.x, button.y, button.w, button.h, c_white, button.enabled ? 1 : 0.5)
    draw_set_color(button.enabled ? c_white : c_gray)
    drawUiText(button.x + button.w / 2, button.y + button.h / 2, button.label, button.h * 0.5, button.w * 0.85)
}

if (!arcadeDeckValid()) {
    draw_set_color(c_white)
    drawUiTextOutline(guiWidth / 2, 
                    buttons[ArcadeButton.Cards].y - guiHeight * 0.05, 
                    loc("arcade.deckTooSmall"), 
                    guiHeight * 0.045, 
                    c_black, 
                    2, 
                    guiWidth * 0.9)
}

draw_set_halign(fa_left)
draw_set_valign(fa_top)
draw_set_color(c_white)
