if (!arcadeIsActive()) { 
    room_goto(MainMenuRoom)
    exit
}
if (!instance_exists(oTransition)) { 
    instance_create_layer(0, 0, "Instances", oTransition) 
}
if (!instance_exists(oDragManager)) {
    var dragManager = instance_create_layer(0, 0, "Instances", oDragManager)
    dragManager.persistent = false
}
randomize()

arcadeState = ArcadeState.Resume

changeArcadeState = function(newState) {
    if (arcadeState == newState) { return }
    arcadeState = newState
    switch (arcadeState) {
        case ArcadeState.Launch:
            arcadeStartBattle()
        break
        case ArcadeState.Won:
            arcadeOpenResult(true)
        break
        case ArcadeState.Lost:
            arcadeOpenResult(false)
        break
    }
}

intermissionButtonRects = function() {
    var guiWidth = display_get_gui_width()
    var guiHeight = display_get_gui_height()
    var buttonWidth = guiWidth * 0.26
    var buttonHeight = guiHeight * 0.12
    var gap = buttonWidth * 0.04
    var totalWidth = buttonWidth * 2 + gap
    var left = (guiWidth - totalWidth) / 2
    var buttonY = guiHeight * 0.7
    return {
        cards: { x: left, y: buttonY, w: buttonWidth, h: buttonHeight },
        next:{ x: left + buttonWidth + gap, y: buttonY, w: buttonWidth, h: buttonHeight }
    }
}

resumeArcade = function() {
    var arcade = arcadeData().arcade
    if (arcade.lastOutcome == "lose") { 
        changeArcadeState(ArcadeState.Lost)
        return 
    }
    if (arcade.battleIndex >= arcade.total) {
        changeArcadeState(ArcadeState.Won)
        return 
    }
    changeArcadeState(ArcadeState.Intermission)
}

resumeArcade()
