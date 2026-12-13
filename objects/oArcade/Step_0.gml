displayRecoverOnFocus()
appSurfaceSyncToWindow()
if (arcadeState != ArcadeState.Intermission) { exit }

var deckOk = arcadeDeckValid()

if (keyboard_check_pressed(vk_tab) && instance_exists(oDeckBuilder)) {
    if (oDeckBuilder.open) {
        if (deckOk) { 
            oDeckBuilder.closeBuilder() 
        }
    } else if (!global.uiModal) {
        openArcadeDeck()
    }
    exit
}

var builderOpen = instance_exists(oDeckBuilder) && oDeckBuilder.open
if (builderOpen && keyboard_check_pressed(vk_escape)) {
    if (deckOk) { 
        oDeckBuilder.closeBuilder() 
    }
    exit
}
var inputBlocked = builderOpen || global.uiModal
// кадр после закрытия колоды/попапа пропускаем, чтобы та же клавиша не нажала кнопку
var skipKeys = inputBlockedLastFrame
inputBlockedLastFrame = inputBlocked
if (!inputBlocked) {
    var buttons = intermissionButtons()
    // Next мог стать недоступным (колода слишком мала)
    if (!buttons[focusedButton].enabled) { setFocusedButton(ArcadeButton.Cards) }

    var mouseX = device_mouse_x_to_gui(0)
    var mouseY = device_mouse_y_to_gui(0)
    var mouseMoved = (mouseX != lastMouseX || mouseY != lastMouseY)
    lastMouseX = mouseX
    lastMouseY = mouseY
    for (var buttonIndex = 0; buttonIndex < array_length(buttons); buttonIndex++) {
        var button = buttons[buttonIndex]
        if (button.enabled && pointInRect(mouseX, mouseY, button.x, button.y, button.w, button.h)) {
            if (mouseMoved) { setFocusedButton(button.action) }
            if (mouse_check_button_pressed(mb_left)) {
                pressIntermissionButton(button.action)
                exit
            }
        }
    }
    if (skipKeys) { exit }

    var dirX = (keyboard_check_pressed(vk_right) || keyboard_check_pressed(ord("D")))
             - (keyboard_check_pressed(vk_left)  || keyboard_check_pressed(ord("A")))
    var dirY = (keyboard_check_pressed(vk_down)  || keyboard_check_pressed(ord("S")))
             - (keyboard_check_pressed(vk_up)    || keyboard_check_pressed(ord("W")))
    if (dirX != 0 || dirY != 0) { moveIntermissionFocus(dirX, dirY) }

    if (uiConfirmPressed() && buttons[focusedButton].enabled) {
        pressIntermissionButton(focusedButton)
        exit
    }
    if (keyboard_check_pressed(vk_escape)) {
        arcadeExitToMenu()
    }
}
