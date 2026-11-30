enum ArcadeState { Resume, Intermission, Launch, Won, Lost }

function encounterHook(hookName) {
    var encounter = global.battleEncounter
    if (encounter != undefined && variable_struct_exists(encounter, hookName)) {
        return encounter[$ hookName]
    }
    return undefined
}

function arcadeData() { 
    return global.arcadeRun 
}
function arcadeIsActive() { 
    return variable_global_exists("arcadeActive") && global.arcadeActive 
}
function arcadeHeroKey() { 
    return characterKey(arcadeData().arcade.character) 
}

function arcadeDefaultData(character) {
    var data = playerDataDefault()
    data.activeCompanion = COMPANION_NONE
    var key = characterKey(character)
    if (!variable_struct_exists(data.decks, key)) {
        data.decks[$ key] = { unlocked: DECK_DEFAULT_UNLOCKED, cards: [] }
    }
    data.arcade = {
        character: character,
        battleIndex: 0,
        total: ARCADE_TOTAL_BATTLES,
        lastOutcome: "none",
        hero: {
            bonus: { 
                maxHp: 0, 
                maxMana: 0, 
                strength: 0, 
                intelligence: 0, 
                guts: 0, 
                aura: 0 
            },
            hp: -1,
            mana: -1,
            reviveCharges: 0
        }
    }
    return data
}

function arcadeEnterContext() {
    global.storyPlayerDataBackup = global.playerData
    global.playerData = global.arcadeRun
    global.arcadeActive = true
}

function arcadeExitContext() {
    if (variable_global_exists("storyPlayerDataBackup")) {
        global.playerData = global.storyPlayerDataBackup
    }
    global.arcadeActive = false
}

function arcadeMetaLoad() {
    if (!file_exists(ARCADE_META_FILE)) { 
        return { firaUnlocked: false } 
    }
    try {
        var buf = buffer_load(ARCADE_META_FILE)
        var str = buffer_read(buf, buffer_string)
        buffer_delete(buf)
        var meta = json_parse(str)
        if (!variable_struct_exists(meta, "firaUnlocked")) { 
            meta.firaUnlocked = false 
        }
        return meta
    } catch (e) { 
        return { 
            firaUnlocked: false 
        } 
    }
}

function arcadeMetaSave(meta) {
    var str = json_stringify(meta)
    var buf = buffer_create(string_byte_length(str) + 1, buffer_fixed, 1)
    buffer_write(buf, buffer_string, str)
    buffer_save(buf, ARCADE_META_FILE)
    buffer_delete(buf)
}

function arcadeFiraUnlocked() { 
    return arcadeMetaLoad().firaUnlocked 
}

function arcadeUnlockFira() { 
    var meta = arcadeMetaLoad() 
    meta.firaUnlocked = true
    arcadeMetaSave(meta) 
}

function arcadeBaseStats(character) {
    switch (character) {
        case Characters.Viv: return { 
            maxHp: 70, 
            maxMana: 30
        }
        case Characters.Fox: return { 
            maxHp: 45, 
            maxMana: 50 
        }
        default: return { 
            maxHp: 30, 
            maxMana: 35 
        }
    }
}

function arcadeHeroMaxHp() {
    return arcadeBaseStats(arcadeData().arcade.character).maxHp + arcadeData().arcade.hero.bonus.maxHp
}

function arcadeHeroMaxMana() {
    return arcadeBaseStats(arcadeData().arcade.character).maxMana + arcadeData().arcade.hero.bonus.maxMana
}

function arcadeStartingDeck(character) {
    var c = global.CardId
    switch (character) {
        case Characters.Viv:
            return [c.physicalDamageBleedChanceSingleTarget, 
                    c.physicalDamageSingleTarget,
                    c.instantHealSingleTarget, 
                    c.buffPhysicalDamageSingleTarget,
                    c.debuffPhysicalProtectionSingleTarget ]
        case Characters.Fox:
            return [c.magicalDamageSingleTarget,
                    c.magicalDamageBurnChanceSingleTarget,
                    c.instantManaGainSingleTarget, 
                    c.instantHealSingleTarget,
                    c.buffMagicalDamageSingleTarget ]
        default:
            return [c.magicalDamageSingleTarget,
                    c.magicalDamageStunChanceSingleTarget,
                    c.instantManaGainSingleTarget,
                    c.instantHealSingleTarget,
                    c.buffMagicalDamageSingleTarget ]
    }
}

function arcadeGrantStartingDeck(character) {
    var ids = arcadeStartingDeck(character)
    var key = characterKey(character)
    global.playerData.decks[$ key].unlocked = ARCADE_START_SLOTS
    for (var i = 0; i < array_length(ids); i++) {
        unlockCard(ids[i], CardsRarity.Default, 1)
        setDeckSlot(character, i, ids[i], CardsRarity.Default)
    }
}

function arcadeOpenCharacterSelect() {
    var options = [
        { label: loc("arcade.pickLana"), 
          onSelect: method(undefined, function() { arcadeStartRun(Characters.Lana) }) },
        { label: loc("arcade.pickViv"),  
          onSelect: method(undefined, function() { arcadeStartRun(Characters.Viv) }) }
    ]
    if (arcadeFiraUnlocked()) {
        array_push(options, { label: loc("arcade.pickFira"), onSelect: method(undefined, function() { arcadeStartRun(Characters.Fox) }) })
    }
    modalOpen(modalConfirm(loc("arcade.pickTitle"), "", options, { canCancel: true }))
}

function arcadeStartRun(character) {
    global.arcadeRun = arcadeDefaultData(character)
    arcadeEnterContext()
    arcadeGrantStartingDeck(character)
    arcadeData().arcade.hero.hp = arcadeHeroMaxHp()
    arcadeData().arcade.hero.mana = arcadeHeroMaxMana()
    playerDataSave()
    room_goto(ArcadeRoom)
}

function arcadeBuildHero() {
    var ch = arcadeData().arcade.character
    var s = (ch == Characters.Viv) ? createViv() : (ch == Characters.Fox) ? createFox() : createLana()
    var h = arcadeData().arcade.hero
    s.maxHp += h.bonus.maxHp
    s.maxMana += h.bonus.maxMana
    s.strength += h.bonus.strength
    s.intelligence += h.bonus.intelligence
    s.guts += h.bonus.guts
    s.aura += h.bonus.aura
    s.maxEnergy = ARCADE_ENERGY_PER_TURN
    s.energy = s.maxEnergy
    s.hp = clamp(h.hp, 1, s.maxHp)
    s.mana = clamp(h.mana, 0, s.maxMana)
    s.arcadeReviveCharges = h.reviveCharges
    return s
}

function arcadeHeroCreators() {
    return [ function() { return arcadeBuildHero() } ]
}

function arcadeArchetypeCategories(kind) {
    switch (kind) {
        case EnemyKind.Leaf: return [CardCategory.Heal, CardCategory.Buff]
        case EnemyKind.Flower: return [CardCategory.Magic]
        case EnemyKind.Mushroom: return [CardCategory.Attack, CardCategory.Buff]
        case EnemyKind.CrackerNut:
        default: return [CardCategory.Attack]
    }
}

function arcadeCardIdsByCategory(categories) {
    var ids = []
    var names = variable_struct_get_names(global.cardRegistry)
    for (var i = 0; i < array_length(names); i++) {
        var def = global.cardRegistry[$ names[i]]
        if (def.cardSet != CardSet.Base) { continue }
        if (!def.canVaryRarity) { continue }
        if (array_contains(categories, def.category)) { array_push(ids, def.id) }
    }
    return ids
}

function arcadeShuffle(arr) {
    for (var i = array_length(arr) - 1; i > 0; i--) {
        var j = irandom(i)
        var t = arr[i]; arr[i] = arr[j]; arr[j] = t
    }
    return arr
}

function arcadeEnemyCardRarity(index, slot, count) {
    var base = min(CardsRarity.Epic, floor(index / ARCADE_IGNITE_EVERY))
    var isMilestone = (index > 0 && (index mod ARCADE_IGNITE_EVERY) == 0)
    if (isMilestone && slot < ceil(count / 2)) { base = min(CardsRarity.Epic, base + 1) }
    return base
}

function arcadeEnemyDeck(kind, index) {
    var ids = arcadeShuffle(arcadeCardIdsByCategory(arcadeArchetypeCategories(kind)))
    var count = min(ARCADE_ENEMY_CARDS, array_length(ids))
    var cards = []
    for (var i = 0; i < count; i++) {
        array_push(cards, cardBuild(ids[i], arcadeEnemyCardRarity(index, i, count)))
    }
    return cards
}

function arcadeAssignEnemyDeck(enemy, index) {
    enemy.deck = new Deck(arcadeEnemyDeck(enemy.kind, index))
}

function arcadeEnemyCreators(index) {
    var base = winScaledComposition()
    var wrapped = []
    for (var i = 0; i < array_length(base); i++) {
        array_push(wrapped, method({ make: base[i], idx: index }, function() {
            var e = make()
            arcadeAssignEnemyDeck(e, idx)
            return e
        }))
    }
    return wrapped
}

function arcadeOnBattleWon() {
    var arcade = arcadeData().arcade
    arcade.battleIndex += 1
    arcade.lastOutcome = "win"

    var hero = Battle.heroes[0]
    var h = arcade.hero
    if (variable_instance_exists(hero, "arcadeReviveCharges")) { 
        h.reviveCharges = hero.arcadeReviveCharges 
    }
    h.hp = min(hero.maxHp, hero.hp + round(hero.maxHp * ARCADE_POSTBATTLE_RESTORE))
    h.mana = min(hero.maxMana, hero.mana + round(hero.maxMana * ARCADE_POSTBATTLE_RESTORE))

    if (a.battleIndex mod ARCADE_IGNITE_EVERY == 0) {
        h.hp = hero.maxHp
        h.mana = hero.maxMana
        arcadeRaiseDeckRarity()
    }

    playerDataSave()
    arcadeOpenRewardChoice()
}

function arcadeOnBattleLost() {
    arcadeData().arcade.lastOutcome = "lose"
    playerDataSave()
    returnToOverworld()
}

function arcadeRollRewardOption() {
    if (random(1) < ARCADE_HIGH_REWARD_CHANCE) {
        return arcadeHighReward(irandom(2))
    }
    var pool = []
    repeat (ARCADE_COMMON_WEIGHT) { array_push(pool, "stat") }
    repeat (ARCADE_COMMON_WEIGHT) { array_push(pool, "card") }
    repeat (ARCADE_FULLRESTORE_WEIGHT) { array_push(pool, "fullRestore") }
    return arcadeCommonReward(pool[irandom(array_length(pool) - 1)])
}

function arcadeOpenRewardChoice() {
    var a = arcadeRollRewardOption()
    var b = arcadeRollRewardOption()
    modalOpen(modalConfirm(loc("arcade.rewardTitle"), "", [
        { label: a.label, onSelect: method({ r: a }, function() { r.apply(); arcadeAfterReward() }) },
        { label: b.label, onSelect: method({ r: b }, function() { r.apply(); arcadeAfterReward() }) }
    ], {}))
}

function arcadeAfterReward() {
    playerDataSave()
    returnToOverworld()
}

function arcadeCommonReward(kind) {
    switch (kind) {
        case "stat":
            var stats = ["maxHp", "maxMana", "strength", "intelligence", "guts", "aura"]
            var stat = stats[irandom(array_length(stats) - 1)]
            return { label: loc("arcade.statUp_" + stat), apply: method({ stat: stat }, function() {
                var step = ARCADE_STAT_STEP
                var h = arcadeData().arcade.hero
                h.bonus[$ stat] += step[$ stat]
                if (stat == "maxHp")   { h.hp   += step[$ stat] }
                if (stat == "maxMana") { h.mana += step[$ stat] }
            })}
        case "fullRestore":
            return { label: loc("arcade.fullRestore"), apply: method(undefined, function() {
                arcadeData().arcade.hero.hp = arcadeHeroMaxHp()
                arcadeData().arcade.hero.mana = arcadeHeroMaxMana()
            })}
        default:
            return { label: loc("arcade.randomCard"), apply: method(undefined, function() {
                var ref = rollOneReward(forestRewardPool())
                unlockCard(ref.id, CardsRarity.Default, 1)
            })}
    }
}

function arcadeHighReward(which) {
    switch (which) {
        case 0:
            return { label: loc("arcade.extraSlot"), apply: method(undefined, function() {
                var deck = global.playerData.decks[$ arcadeHeroKey()]
                deck.unlocked = min(DECK_CAPACITY, deck.unlocked + 1)
            })}
        case 1:
            return { label: loc("arcade.revive"), apply: method(undefined, function() {
                arcadeData().arcade.hero.reviveCharges += 1
            })}
        default:
            return { label: loc("arcade.raiseRarity"), apply: method(undefined, function() {
                arcadeRaiseLowestCard()
            })}
    }
}

function arcadeRaiseCardRarity(character, slot) {
    var deck = deckOf(character)
    var ref = undefined
    for (var i = 0; i < array_length(deck.cards); i++) {
        if (deck.cards[i].slot == slot) { ref = deck.cards[i]; break }
    }
    if (ref == undefined) { return }
    if (!cardCanVaryRarity(ref.id)) { return }
    var next = min(CardsRarity.Epic, ref.rarity + 1)
    if (next == ref.rarity) { return }
    unlockCard(ref.id, next, 1)
    clearDeckSlot(character, slot)
    setDeckSlot(character, slot, ref.id, next)
}

function arcadeRaiseLowestCard() {
    var ch = arcadeData().arcade.character
    var deck = deckOf(ch)
    var bestSlot = -1
    var bestRarity = 99
    for (var i = 0; i < array_length(deck.cards); i++) {
        var c = deck.cards[i]
        if (!cardCanVaryRarity(c.id)) { continue }
        if (c.rarity < bestRarity) { bestRarity = c.rarity; bestSlot = c.slot }
    }
    if (bestSlot >= 0) { arcadeRaiseCardRarity(ch, bestSlot) }
}

function arcadeRaiseDeckRarity() {
    var ch = arcadeData().arcade.character
    var deck = deckOf(ch)
    var slots = []
    for (var i = 0; i < array_length(deck.cards); i++) { array_push(slots, deck.cards[i].slot) }
    for (var i = 0; i < array_length(slots); i++) { arcadeRaiseCardRarity(ch, slots[i]) }
}

function arcadeStartBattle() {
    var a = arcadeData().arcade
    var index = a.battleIndex
    var enc = makeEncounter(arcadeEnemyCreators(index), forestRewardPool())
    enc.difficultyBonus = index * ARCADE_DIFFICULTY_PER_BATTLE
    enc.heroCreators = arcadeHeroCreators()
    enc.onWin = arcadeOnBattleWon
    enc.onLose = arcadeOnBattleLost

    var upcoming = index + 1
    global.battleIsIgnited = (upcoming mod ARCADE_IGNITE_EVERY == 0)
    enc.noIgnite = !global.battleIsIgnited

    global.battleEncounter = enc
    global.returnRoom = ArcadeRoom
    global.battleNoFlee = true
    global.battleEnemyFirst = false

    if (instance_exists(oGameController)) {
        oGameController.beginBattleEntry(noone, BattleRoom)
    } else {
        startTransition(BattleRoom)
    }
}

function arcadeTryRevive(unit) {
    if (unit.isEnemy || unit.isPuppet) { return false }
    if (!variable_instance_exists(unit, "arcadeReviveCharges")) { return false }
    if (unit.arcadeReviveCharges <= 0) { return false }
    unit.arcadeReviveCharges -= 1
    unit.hp = round(unit.maxHp * ARCADE_REVIVE_HP)
    return true
}

function arcadeOpenResult(won) {
    var a = arcadeData().arcade
    var title = won ? loc("arcade.won") : loc("arcade.lost")
    var body = loc("arcade.result") + string(a.battleIndex) + "/" + string(a.total)
    modalOpen(modalConfirm(title, body, [
        { label: loc("ui.exit"), onSelect: method(undefined, function() { arcadeEndRun() }) }
    ], {}))
}

function arcadeEndRun() {
    var a = arcadeData().arcade
    if (a.battleIndex >= a.total && a.lastOutcome != "lose") { arcadeUnlockFira() }
    arcadeExitContext()
    if (file_exists(ARCADE_SAVE_FILE)) { file_delete(ARCADE_SAVE_FILE) }
    room_goto(MainMenuRoom)
}

function arcadeExitToMenu() {
    playerDataSave()
    arcadeExitContext()
    room_goto(MainMenuRoom)
}

function arcadeResumeRun() {
    if (!file_exists(ARCADE_SAVE_FILE)) { return false }
    try {
        var buf = buffer_load(ARCADE_SAVE_FILE)
        var str = buffer_read(buf, buffer_string)
        buffer_delete(buf)
        global.arcadeRun = json_parse(str)
    } catch (e) { return false }
    if (!variable_struct_exists(global.arcadeRun, "arcade")) { return false }
    arcadeEnterContext()
    room_goto(ArcadeRoom)
    return true
}
