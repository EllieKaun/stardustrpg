displayRecoverOnFocus()
appSurfaceSyncToWindow()
if (arcadeState != ArcadeState.Intermission) { exit }

if (keyboard_check_pressed(vk_tab) && instance_exists(oDeckBuilder)) {
    if (oDeckBuilder.open) {
        oDeckBuilder.closeBuilder()
    } else if (!global.uiModal) {
        oDeckBuilder.editingCharacter = arcadeData().arcade.character
        oDeckBuilder.openBuilder()
    }
    exit
}

var builderOpen = instance_exists(oDeckBuilder) && oDeckBuilder.open
if (builderOpen && keyboard_check_pressed(vk_escape)) {
    oDeckBuilder.closeBuilder()
    exit
}
if (!builderOpen && !global.uiModal) {
    if (keyboard_check_pressed(vk_space)) { 
        changeArcadeState(ArcadeState.Launch) 
    }
    if (keyboard_check_pressed(vk_escape)) { 
        arcadeExitToMenu() 
    }
}
