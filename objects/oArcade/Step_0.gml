displayRecoverOnFocus()
appSurfaceSyncToWindow()
if (arcadeState != ArcadeState.Intermission) { exit }

if (ARCADE_CHEATS_ENABLED) {
    var typedChar = arcadeCheatKeyChar()
    if (typedChar != "") {
        var typed = cheatBuffer + typedChar
        cheatBuffer = string_copy(typed, max(1, string_length(typed) - 11), 12)
    }
}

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
if (builderOpen || global.uiModal) {
    intermission.inputGuard = 1
    exit
}

var input = uiReadInput(inputState)
if (intermission.inputGuard > 0) {
    intermission.step(input)
    exit
}

if (ARCADE_CHEATS_ENABLED && keyboard_check_pressed(ord("Y"))) {
    var cheatLevel = arcadeCheatLevel(cheatBuffer)
    cheatBuffer = ""
    if (cheatLevel > 0) {
        if (arcadeCheatSkipTo(cheatLevel)) {
            intermission.cursor = arcadeDeckValid() ? ArcadeButton.Next : ArcadeButton.Cards
        }
        exit
    }
}

if (keyboard_check_pressed(vk_escape)) {
    arcadeExitToMenu()
    exit
}

intermission.step(input)
