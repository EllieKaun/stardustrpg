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
