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
if (!builderOpen && !global.uiModal) {
    var mouseX = device_mouse_x_to_gui(0)
    var mouseY = device_mouse_y_to_gui(0)
    if (mouse_check_button_pressed(mb_left)) {
        var buttons = intermissionButtons()
        for (var buttonIndex = 0; buttonIndex < array_length(buttons); buttonIndex++) {
            var button = buttons[buttonIndex]
            if (button.enabled && pointInRect(mouseX, mouseY, button.x, button.y, button.w, button.h)) {
                pressIntermissionButton(button.action)
                exit
            }
        }
    }
    if (keyboard_check_pressed(vk_space) && deckOk) {
        pressIntermissionButton(ArcadeButton.Next)
        exit
    }
    if (keyboard_check_pressed(vk_escape)) {
        arcadeExitToMenu()
    }
}
