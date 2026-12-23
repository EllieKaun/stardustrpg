// Правила боя. Battle вызывает их, не зная, в каком режиме идёт игра.
// Новый режим = наследник BattleMode, записанный в encounter.mode
function BattleMode() constructor {
    static createHeroes = function() {
        var units = []
        var characters = deckCharacters()
        for (var characterIndex = 0; characterIndex < array_length(characters); characterIndex++) {
            array_push(units, createHeroStarrior(characters[characterIndex]))
        }
        return units
    }
    static enemyStatMult = function() { return stageEnemyMult() }
    static igniteStatMult = function() { return undefined }
    static onProgress = function() {} // после каждого сыгранного действия
    static onWin = function() { returnToOverworld() }
    static onLose = function() { returnToOverworld() }
}

// Обычные бои в мире
function StoryBattleMode() : BattleMode() constructor {
    static onWin = function() {
        with (Battle) {
            grantBattleRewards()
            openBattleRewardChoice()
        }
    }
    static onLose = function() {
        var lostGold = loseDefeatGold()
        analyticsDefeat() // аналитика: поражение в бою
        modalOpen(modalConfirm(loc("ui.gameover"), loc("ui.gameoverText") + string(lostGold), [
            { label: loc("ui.exit"), onSelect: function() { returnToOverworld() } },
            { label: loc("ui.retry"), onSelect: function() { retryBattle() } }
        ], { tag: "gameOver", initialCursor: 1, textMaxLineHeight: MODAL_RESULT_TEXT_LINE_HEIGHT }))
    }
}

function battleEntryInProgress() {
    return instance_exists(oGameController) && oGameController.battleEntryState != BattleEntryState.Idle
}

// Начать бой, после него вернуться в текущую комнату
function launchBattle(encounter) {
    global.battleEncounter = encounter
    global.returnRoom = room
    if (instance_exists(oGameController)) {
        oGameController.beginBattleEntry(encounter.introSprite, BattleRoom)
    } else {
        startTransition(BattleRoom)
    }
}
