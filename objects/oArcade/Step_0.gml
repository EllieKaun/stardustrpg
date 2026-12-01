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
        oDeckBuilder.editingCharacter = arcadeData().arcade.character
        oDeckBuilder.openBuilder()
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
    var rects = intermissionButtonRects()
    var mouseX = device_mouse_x_to_gui(0)
    var mouseY = device_mouse_y_to_gui(0)
    var clicked = mouse_check_button_pressed(mb_left)

    var clickCards = clicked && pointInRect(mouseX, mouseY, rects.cards.x, rects.cards.y, rects.cards.w, rects.cards.h)
    var clickNext = clicked && pointInRect(mouseX, mouseY, rects.next.x, rects.next.y, rects.next.w, rects.next.h)

    if (clickCards && instance_exists(oDeckBuilder)) {
        oDeckBuilder.editingCharacter = arcadeData().arcade.character
        oDeckBuilder.openBuilder()
        exit
    }
    if ((clickNext || keyboard_check_pressed(vk_space)) && deckOk) {
        changeArcadeState(ArcadeState.Launch)
        exit
    }
    if (keyboard_check_pressed(vk_escape)) {
        arcadeExitToMenu()
    }
}
