fpsDebugFrameStart()
displayRecoverOnFocus()
appSurfaceSyncToWindow()
autosaveUpdate()
updateTimeOfDay()

// Анимации входа в бой
if (battleEntryState == BattleEntryState.Leaving) { exit }
if (battleEntryState != BattleEntryState.Idle) {
    entryAnimFrame += entryAnimFramesPerStep(entryAnimSprite)
    if (entryAnimFrame >= sprite_get_number(entryAnimSprite)) {
        if (battleEntryState == BattleEntryState.Transition) {
            goToBattleAfterTransition()
        } else if (battleStartSprite() != noone) {
            changeBattleEntryState(BattleEntryState.Transition)
        } else {
            startFadeToBattle()
        }
    }
    exit
}

if (variable_global_exists("introPendingWalk") && global.introPendingWalk) {
    if (!modalIsOpen("dialog")) {
        global.introPendingWalk = false
        startTutorialIntro()
    }
}

if (global.deckTutorialStage == DeckTutorialStage.Dialog) {
    if (!modalIsOpen("dialog")) {
        global.deckTutorialStage = DeckTutorialStage.AwaitOpen
    }
} else if (global.deckTutorialStage == DeckTutorialStage.AwaitOpen) {
    if (instance_exists(oDeckBuilder) && oDeckBuilder.open) {
        global.deckTutorialStage = DeckTutorialStage.Steps
    }
}

// F11 - на весь экран
if (keyboard_check_pressed(vk_f11)) {
    setDisplayMode(!global.displayFullscreen)
}

// Поверх колоды или магазина открыто окно, сначала закрывают его
var modalOnTop = modalHoldsInput()

// Esc - закрыть открытое окно (декбилдер/магазин), иначе переключатель паузы
if (keyboard_check_pressed(vk_escape) && !modalOnTop) {
    if (instance_exists(oSettingsMenu)) {
        // Esc обрабатывает само меню настроек
    } else if (instance_exists(oDeckBuilder) && oDeckBuilder.open) {
        oDeckBuilder.closeBuilder()
    } else if (instance_exists(oShop) && oShop.open) {
        oShop.closeShop()
    } else if (instance_exists(oPauseMenu)) {
        // menuCooldown > 0 - только что вернулись из настроек
        with (oPauseMenu) {
            if (visible && menuCooldown <= 0) { close() }
        }
    } else if (!global.uiModal) {
        instance_create_layer(0, 0, "Instances", oPauseMenu)
    }
}

// Открыть/закрыть декбилдер 
if (keyboard_check_pressed(vk_tab) && !modalOnTop && instance_exists(oDeckBuilder)) {
    if (oDeckBuilder.open) {
        oDeckBuilder.closeBuilder()
    } else if (!global.uiModal) { // не открываем поверх паузы/диалога
        oDeckBuilder.openBuilder()
    }
//    say([
//    dialogLine("Lana", portraitLana,
//        "Hey hey"),
//    dialogLine("Viv", portraitViv,
//        "Yeh yeh")
//], function() {
//    show_debug_message("dialog finished")
//})
}
if (keyboard_check_pressed(ord("I")) && !modalOnTop && instance_exists(oShop) && oShop.open) {
    oShop.closeShop()
}

if (keyboard_check_pressed(vk_lcontrol)) {
    switchCharacter()
}

updateDayNightMusic()