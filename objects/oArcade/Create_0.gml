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

intermissionButtons = function() {
    var guiWidth = display_get_gui_width()
    var guiHeight = display_get_gui_height()
    var buttonWidth = guiWidth * 0.26
    var buttonHeight = guiHeight * 0.12
    var gap = guiHeight * 0.02
    var centerX = guiWidth / 2
    var topY = guiHeight * 0.7
    var bottomY = topY + buttonHeight + gap
    return [
        { action: ArcadeButton.Cards, label: loc("arcade.btnCards"), enabled: true,
          x: centerX - gap / 2 - buttonWidth, y: topY, w: buttonWidth, h: buttonHeight },
        { action: ArcadeButton.Next, label: loc("arcade.btnNextBattle"), enabled: arcadeDeckValid(),
          x: centerX + gap / 2, y: topY, w: buttonWidth, h: buttonHeight },
        { action: ArcadeButton.Exit, label: loc("arcade.btnExit"), enabled: true,
          x: centerX - buttonWidth / 2, y: bottomY, w: buttonWidth, h: buttonHeight }
    ]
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

// Фокус кнопок для клавиатуры: верхний ряд Cards | Next, снизу Exit
focusedButton = arcadeDeckValid() ? ArcadeButton.Next : ArcadeButton.Cards
focusedTopButton = focusedButton
lastMouseX = device_mouse_x_to_gui(0)
lastMouseY = device_mouse_y_to_gui(0)
inputBlockedLastFrame = true

setFocusedButton = function(action) {
    var buttons = intermissionButtons()
    if (!buttons[action].enabled) { return }
    focusedButton = action
    if (action != ArcadeButton.Exit) { focusedTopButton = action }
}

moveIntermissionFocus = function(dirX, dirY) {
    if (dirY > 0 && focusedButton != ArcadeButton.Exit) {
        setFocusedButton(ArcadeButton.Exit)
    } else if (dirY < 0 && focusedButton == ArcadeButton.Exit) {
        setFocusedButton(focusedTopButton)
        if (focusedButton == ArcadeButton.Exit) { setFocusedButton(ArcadeButton.Cards) }
    } else if (dirX != 0 && focusedButton != ArcadeButton.Exit) {
        setFocusedButton((dirX < 0) ? ArcadeButton.Cards : ArcadeButton.Next)
    }
}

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
