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
cheatBuffer = ""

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

openArcadeDeck = function() {
    if (!instance_exists(oDeckBuilder)) { return }
    oDeckBuilder.editingCharacter = arcadeData().arcade.character
    oDeckBuilder.openBuilder()
}

pressIntermissionButton = function(action) {
    switch (action) {
        case ArcadeButton.Cards:
            openArcadeDeck()
        break
        case ArcadeButton.Next:
            changeArcadeState(ArcadeState.Launch)
        break
        case ArcadeButton.Exit:
            arcadeExitToMenu()
        break
    }
}

inputState = { lastX: -1, lastY: -1 }
intermission = arcadeIntermissionScreen()

global.uiModal = false

resumeArcade = function() {
    var arcade = arcadeData().arcade
    if (arcade.lastOutcome == ArcadeOutcome.Lose) { 
        changeArcadeState(ArcadeState.Lost)
        return 
    }
    if (arcade[$ "rewardPending"] ?? false) { // вышли из игры, не выбрав награду
        arcadeOpenRewardChoice()
        return
    }
    if (arcade.battleIndex >= arcade.total) {
        changeArcadeState(ArcadeState.Won)
        return
    }
    if (arcade.lastOutcome == ArcadeOutcome.None) {
        changeArcadeState(ArcadeState.Launch)
        return
    }
    changeArcadeState(ArcadeState.Intermission)
}

resumeArcade()
