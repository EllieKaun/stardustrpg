function generateLevel(zoneH, screenW, spacing, encounter) {
    initStarriorsFromEncounter(encounter)
    initStarriorsPositions(zoneH, screenW, spacing)
    
    if (global.battleEncounter.enemyFirst) {
        orderEnemiesFirst()
    }
    selectNextCharacter()
    startTurnFor(selectedCharacter)
}

function orderEnemiesFirst() {
    array_resize(playOrder, 0)
    for (var i = 0; i < array_length(enemies); i++) { 
        array_push(playOrder, enemies[i]) 
    }
    for (var i = 0; i < array_length(heroes);  i++) { 
        array_push(playOrder, heroes[i]) 
    }
    selectedCharacterNumber = -1
}

function initStarriorsFromEncounter(encounter) {
    if (TEST_BATTLE_ENABLED) {
        encounter = testBattleEncounter()
        global.battleEncounter = encounter
    }
    heroes = encounter.mode.createHeroes()
    enemies = []
    var creators = encounter.enemyCreators
    for (var i = 0; i < array_length(creators); i++) {
        array_push(enemies, creators[i]())
    }

    array_copy(playOrder, array_length(playOrder), heroes,  0, array_length(heroes))
    array_copy(playOrder, array_length(playOrder), enemies, 0, array_length(enemies))
    for (var i = 0; i < array_length(playOrder); i++) {
        shuffleDeckAndTake4(playOrder[i])
    }
    
    var isRaw = encounter.raw
    var difficulty = battleDifficulty()
    var level = difficultyLevel()
    var stageMult = encounter.mode.enemyStatMult()
    var igniteBattle = encounter.ignited
    var igniteAffix = igniteBattle ? findAffixById(difficulty, "ignite") : undefined
    var igniteFlags = array_create(array_length(enemies), false)
    if (igniteAffix != undefined && !isRaw && array_length(enemies) > 0) {
        igniteFlags[irandom(array_length(enemies) - 1)] = true
    }
    for (var i = 0; i < array_length(enemies); i++) {
        var enemy = enemies[i]
        enemy.isEnemy = true
        if (!variable_instance_exists(enemy, "brain")) { enemy.brain = brainPreset(AiBrainType.Default) }
        enemy.carryItem = noone
        if (isRaw) {
            continue
        }
        if (igniteFlags[i]) {
            applyEnemyStatScale(enemy, stageMult)
            applyEnemyAffix(enemy, igniteAffix, encounter.mode.igniteStatMult())
        } else {
            var affix = rollEnemyAffix(difficulty, level)
            if (affix != undefined) {
                applyEnemyAffix(enemy, affix)
            } else {
                applyEnemyStatScale(enemy, stageMult)
            }
        }
    }

    // Проверка на то, нужно ли надеть предмет для квеста
    var carryItem = encounter.carryItem
    if (carryItem != noone && !carryItemDef(carryItem).available()) { carryItem = noone }

    if (!isRaw && carryItem != noone && array_length(enemies) > 0) {
        var carryDef = carryItemDef(carryItem)
        var carryIdx = irandom(array_length(enemies) - 1)
        enemies[carryIdx].carryItem = carryItem
        if (carryDef.battleSprite() == noone) { enemies[carryIdx].image_blend = c_yellow }

        var carryBonus = carryDef.battleBonusAll()
        if (carryBonus != 0) {
            for (var i = 0; i < array_length(enemies); i++) {
                applyEnemyStatBonus(enemies[i], carryBonus)
            }
        }
    }

    logBattleEnemies(enemies, level, igniteBattle)
}

function logBattleEnemies(enemies, level, igniteBattle) {
    show_debug_message("=== BATTLE SETUP: level=" + string(level)
        + " night=" + string(nightValue())
        + " igniteBattle=" + string(igniteBattle)
        + " enemies=" + string(array_length(enemies)) + " ===")
    for (var i = 0; i < array_length(enemies); i++) {
        var enemy = enemies[i]
        var ignited = variable_instance_exists(enemy, "isIgnited") && enemy.isIgnited
        var carry = (variable_instance_exists(enemy, "carryItem") && enemy.carryItem != noone)
        var deckNames = ""
        var orig = enemy.deck.originalDeck
        for (var c = 0; c < array_length(orig); c++) {
            deckNames += (c > 0 ? ", " : "") + string(orig[c].name)
        }
        var kind = variable_instance_exists(enemy, "kind") ? enemy.kind : -1
        show_debug_message("  [" + string(i) + "] " + enemy.name
            + " kind=" + string(kind)
            + " hp=" + string(enemy.hp) + "/" + string(enemy.maxHp)
            + " str=" + string(enemy.strength)
            + " int=" + string(enemy.intelligence)
            + " aura=" + string(enemy.aura)
            + " guts=" + string(enemy.guts)
            + " ignited=" + string(ignited)
            + " carry=" + string(carry)
            + " deck=[" + deckNames + "]")
    }
}

function rollEnemyAffix(difficulty, level) {
    var affixes = difficulty.affixes
    for (var i = 0; i < array_length(affixes); i++) {
        var affix = affixes[i]
        // ignite в бою только от ignite-врага на карте
        if (affix.id == "ignite") { continue }
        if (random(1) < affix.roll(level)) { return affix }
    }
    return undefined
}

function findAffixById(difficulty, affixId) {
    var affixes = difficulty.affixes
    for (var i = 0; i < array_length(affixes); i++) {
        if (affixes[i].id == affixId) { return affixes[i] }
    }
    return undefined
}

function applyEnemyAffix(enemy, affix, statMult = undefined) {
    var mult = statMult ?? affix.statMult
    var stats = variable_struct_get_names(mult)
    for (var i = 0; i < array_length(stats); i++) {
        var stat = stats[i]
        variable_instance_set(enemy, stat, variable_instance_get(enemy, stat) * mult[$ stat])
    }
    roundEnemyHp(enemy)
    if (affix.mark != undefined) { variable_instance_set(enemy, affix.mark, true) }
    if (affix.chanceField != undefined) { variable_instance_set(enemy, affix.chanceField, affix.effectChance) }

    var affixSprites = affix[$ "sprites"]
    var spritesForKind = affix[$ "spritesForKind"]
    if (spritesForKind != undefined && variable_instance_exists(enemy, "kind")) {
        var kindSet = spritesForKind(enemy.kind)
        if (kindSet != undefined) { affixSprites = kindSet }
    }
    if (affixSprites != undefined) {
        if (affixSprites[$ "idle"] != undefined) {
            enemy.spriteActionIdle = affixSprites.idle
            enemy.sprite_index = affixSprites.idle
            enemy.mask_index = affixSprites.idle
        }
        if (affixSprites[$ "attack"] != undefined) { 
            enemy.spriteActionAttack = affixSprites.attack 
        }
        if (affixSprites[$ "cast"] != undefined) { 
            enemy.spriteActionCast = affixSprites.cast 
        }
        if (affixSprites[$ "spell"] != undefined) { 
            enemy.spriteActionSpell = affixSprites.spell 
        }
        if (affixSprites[$ "dance"] != undefined) { 
            enemy.spriteActionDance = affixSprites.dance 
        }
        if (affixSprites[$ "ko"] != undefined) { 
            enemy.spriteActionKO = affixSprites.ko
        }
    } else if (affix[$ "sprite"] != undefined) {
        enemy.spriteActionIdle = affix.sprite
        enemy.sprite_index = affix.sprite
        enemy.mask_index = affix.sprite
    }

    if (affix.blend != undefined) { 
        enemy.image_blend = affix.blend 
    }
}

