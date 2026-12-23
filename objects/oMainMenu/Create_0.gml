menuEnsureCrispGui()

global.uiModal = false
global.guiBaseW = 320
global.guiBaseH = 180
if (arcadeIsActive()) { arcadeExitContext() }

// Загрузка настроек
initAudioVolumes()
initDisplaySettings()

// Слои
backLayers = [new MenuLayer(MainMenuBack, { name: "fg-back" })]
foreLayers = [
    new MenuLayer(MainMenuViv, { name: "fg-back", bobAmp: -0.015, bobFreq: 0.14, scale: 1.10, placeholderColor: make_color_rgb(24, 28, 40) }),
    new MenuLayer(MainMenuLana, { name: "fg-front", bobAmp: 0.025, bobFreq: 0.14, scale: 1.14, placeholderColor: make_color_rgb(34, 40, 56) })
]
itemsAboveForeground = true

hasSave = file_exists(PLAYER_SAVE_FILE)
confirmPrompt = ""
menuCooldown = 0

menuMaxSpacing = 0.11
menuMaxHeight = 0.47
menuConfig = { anchorX: 0.75, startY: 0.45, spacing: menuMaxSpacing, textH: 0.055, halign: fa_center, outline: 2, outlineColor: c_black }

startNewGameNow = function() {
    global.startNewGame = true
    global.overworldNeedsReset = true
    analyticsNewGame() // аналитика: новая игра
    room_goto(CutsceneRoom)
}
startContinue = function() {
    global.startNewGame = false
    global.overworldNeedsReset = true
    analyticsContinue() // аналитика: продолжить игру
    room_goto(DemoWorld)
}
openSettings = function() {
    visible = false
    instance_create_layer(0, 0, "Instances", oSettingsMenu)
}
openAlbum = function() {
    visible = false
    instance_create_layer(0, 0, "Instances", oAlbum)
}

buildMainMenu = function() {
    var items = []
    if (hasSave) {
        array_push(items, new MenuItem(loc("menu.continue"), noone, noone, function(it) { startContinue() }))
    }
    array_push(items, new MenuItem(loc("menu.newGame"), noone, noone, function(it) {
        if (hasSave) {
            confirmPrompt = loc("menu.overwriteSave")
            menu = buildConfirmMenu()
            menuCooldown = 2
        } else {
            startNewGameNow()
        }
    }))
    array_push(items, new MenuItem(loc("menu.album"), noone, noone, function(it) { openAlbum() }))
    array_push(items, new MenuItem(loc("menu.arcade"), noone, noone, function(it) {
        if (file_exists(ARCADE_SAVE_FILE)) {
            confirmPrompt = loc("menu.arcadeResumePrompt")
            menu = buildArcadeMenu()
            menuCooldown = 2
        } else {
            arcadeOpenCharacterSelect()
        }
    }))
    array_push(items, new MenuItem(loc("menu.settings"), noone, noone, function(it) { openSettings() }))
    array_push(items, new MenuItem(loc("menu.quit"), noone, noone, function(it) { game_end() }))
    menuConfig.spacing = min(menuMaxSpacing, menuMaxHeight / (array_length(items) - 1))
    return new Menu(items, menuConfig)
}

buildConfirmMenu = function() {
    menuConfig.spacing = menuMaxSpacing
    return new Menu([
        new MenuItem(loc("menu.noKeepPlaying"), noone, noone, function(it) {
            confirmPrompt = ""
            menu = buildMainMenu()
            menuCooldown = 2
        }),
        new MenuItem(loc("menu.yesNewGame"), noone, noone, function(it) {
            startNewGameNow()
        })
    ], menuConfig)
}

buildArcadeMenu = function() {
    menuConfig.spacing = menuMaxSpacing
    return new Menu([
        new MenuItem(loc("menu.arcadeContinue"), noone, noone, function(it) {
            if (!arcadeResumeRun()) {
                confirmPrompt = ""
                menu = buildMainMenu()
                menuCooldown = 2
                arcadeOpenCharacterSelect()
            }
        }),
        new MenuItem(loc("menu.arcadeNewRun"), noone, noone, function(it) {
            confirmPrompt = loc("menu.arcadeOverwrite")
            menu = buildArcadeNewRunConfirm()
            menuCooldown = 2
        }),
        new MenuItem(loc("menu.back"), noone, noone, function(it) {
            confirmPrompt = ""
            menu = buildMainMenu()
            menuCooldown = 2
        })
    ], menuConfig)
}

buildArcadeNewRunConfirm = function() {
    menuConfig.spacing = menuMaxSpacing
    return new Menu([
        new MenuItem(loc("menu.back"), noone, noone, function(it) {
            confirmPrompt = loc("menu.arcadeResumePrompt")
            menu = buildArcadeMenu()
            menuCooldown = 2
        }),
        new MenuItem(loc("menu.arcadeNewRun"), noone, noone, function(it) {
            confirmPrompt = ""
            menu = buildMainMenu()
            menuCooldown = 2
            arcadeOpenCharacterSelect()
        })
    ], menuConfig)
}

menu = buildMainMenu()

rebuildMenu = function() { menu = buildMainMenu() }

playMusicNamed("MainMenuMusic") // музыка меню

// для детекта движения мыши
mouseLastX = -1
mouseLastY = -1
