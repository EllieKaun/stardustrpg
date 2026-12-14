enum ArcadeButton { Cards, Next, Exit }
enum ArcadeState { Resume, Intermission, Launch, Won, Lost }
enum ArcadeOutcome { None, Win, Lose }

// Правила боя в аркаде
function ArcadeBattleMode(battleIndex) : BattleMode() constructor {
    self.battleIndex = battleIndex

    static createHeroes = function() { return [arcadeBuildHero()] }
    static enemyStatMult = function() { return arcadeEnemyStatMult(self.battleIndex) }
    static onProgress = function() { arcadeOnBattleProgress() }
    static onWin = function() { arcadeOnBattleWon() }
    static onLose = function() { arcadeOnBattleLost() }
}

function arcadeProgress(battleIndex) {
    return clamp(battleIndex / max(1, arcadeData().arcade.total - 1), 0, 1)
}

function arcadeIgniteTier(battleIndex) {
    return battleIndex div ARCADE_IGNITE_EVERY
}

function arcadeEnemyStatMult(battleIndex) {
    var base = lerp(1, ARCADE_ENEMY_MULT_MAX, arcadeProgress(battleIndex))
    var mult = base * power(ARCADE_ENEMY_IGNITE_MULT, arcadeIgniteTier(battleIndex))
    return { strength: mult, intelligence: mult, hp: mult, maxHp: mult }
}

function arcadeEnemyCount(battleIndex) {
    var steps = ARCADE_ENEMIES_MAX - ARCADE_ENEMIES_MIN + 1
    return min(ARCADE_ENEMIES_MAX, ARCADE_ENEMIES_MIN + floor(arcadeProgress(battleIndex) * steps))
}

function arcadeIsIgniteBattle(battleIndex) {
    return (battleIndex + 1) mod ARCADE_IGNITE_EVERY == 0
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
        lastOutcome: ArcadeOutcome.None,
        rewardPending: false, // бой выигран, награда ещё не выбрана
        rewardSeed: 0, // чтобы после перезахода предложить те же награды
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

function arcadeBootstrap() {
    if (!variable_global_exists("effectRegistry")) { initEffectRegistry() }
    if (!variable_global_exists("cardRegistry")) {
        cardIdsInit()
        cardRegistryInit()
    }
    if (!variable_global_exists("playerData") && !playerDataLoad()) {
        global.playerData = playerDataDefault()
    }
}

function arcadeEnterContext() {
    arcadeBootstrap()
    global.storyPlayerDataBackup = global.playerData
    global.playerData = global.arcadeRun
    global.playerData.tutorialDone = true
    global.playerData.deckTutorialDone = true
    global.playerData.party = [arcadeData().arcade.character]
    global.playerData.collectibleIds = arcadeCardIds()
    global.activeSaveFile = ARCADE_SAVE_FILE
    global.arcadeActive = true
    var modalOpened = global.uiModal
    initSessionGlobals()
    global.uiModal = modalOpened
}

function arcadeExitContext() {
    if (variable_global_exists("storyPlayerDataBackup")) {
        global.playerData = global.storyPlayerDataBackup
    }
    global.activeSaveFile = PLAYER_SAVE_FILE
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
    var firstSlot = deckFixedSlots(character)
    global.playerData.decks[$ key].unlocked = min(DECK_CAPACITY, firstSlot + ARCADE_START_SLOTS)
    for (var i = 0; i < array_length(ids); i++) {
        unlockCard(ids[i], CardsRarity.Default, 1)
        setDeckSlot(character, firstSlot + i, ids[i], CardsRarity.Default)
    }
}

function arcadeOpenCharacterSelect() {
    var options = [
        { label: loc("arcade.pickLana"), 
          sprite: portraitLana,
          onSelect: method(undefined, function() { arcadeStartRun(Characters.Lana) }) },
        { label: loc("arcade.pickViv"),  
          sprite: portraitViv,
          onSelect: method(undefined, function() { arcadeStartRun(Characters.Viv) }) }
    ]
    if (arcadeFiraUnlocked()) {
        array_push(options, { label: loc("arcade.pickFira"), sprite: portraitFira, onSelect: method(undefined, function() { arcadeStartRun(Characters.Fox) }) })
    }
    modalOpen(modalPopup(loc("arcade.pickTitle"), [ModalPortraitChoice(options)], [], { canCancel: true }))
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
    var s = createHeroStarrior(arcadeData().arcade.character)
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
    s.reviveCharges = h.reviveCharges
    return s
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
    if (arcadeIsIgniteBattle(index) && slot < ceil(count / 2)) { base = min(CardsRarity.Epic, base + 1) }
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
    var base = enemyComposition(arcadeEnemyCount(index))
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

// Здоровье сохраняется по ходу боя, чтобы выход из игры не отменял полученный урон и поражение
function arcadeOnBattleProgress() {
    var arcade = arcadeData().arcade
    var hero = Battle.heroes[0]
    arcade.hero.reviveCharges = hero.reviveCharges
    arcade.hero.hp = max(0, hero.hp)
    arcade.hero.mana = hero.mana
    if (checkIfAllDead(Battle.heroes)) { arcade.lastOutcome = ArcadeOutcome.Lose }
    playerDataSave()
}

function arcadeOnBattleWon() {
    var arcade = arcadeData().arcade
    arcade.battleIndex += 1
    arcade.lastOutcome = ArcadeOutcome.Win

    var hero = Battle.heroes[0]
    var h = arcade.hero
    h.reviveCharges = hero.reviveCharges
    h.hp = min(hero.maxHp, hero.hp + round(hero.maxHp * ARCADE_POSTBATTLE_RESTORE))
    h.mana = min(hero.maxMana, hero.mana + round(hero.maxMana * ARCADE_POSTBATTLE_RESTORE))

    if (arcade.battleIndex mod ARCADE_IGNITE_EVERY == 0) {
        h.hp = hero.maxHp
        h.mana = hero.maxMana
        arcadeRaiseDeckRarity()
    }

    arcade.rewardPending = true
    arcade.rewardSeed = irandom(1000000)
    playerDataSave()
    arcadeOpenRewardChoice()
}

function arcadeOnBattleLost() {
    arcadeData().arcade.lastOutcome = ArcadeOutcome.Lose
    playerDataSave()
    returnToOverworld()
}

function arcadeRollRewardOption() {
    if (random(1) < ARCADE_HIGH_REWARD_CHANCE) {
        var highKinds = arcadeHighRewardKinds()
        return arcadeHighReward(highKinds[irandom(array_length(highKinds) - 1)])
    }
    var pool = []
    repeat (ARCADE_COMMON_WEIGHT) { array_push(pool, "stat") }
    repeat (ARCADE_COMMON_WEIGHT) { array_push(pool, "card") }
    repeat (ARCADE_FULLRESTORE_WEIGHT) { array_push(pool, "fullRestore") }
    return arcadeCommonReward(pool[irandom(array_length(pool) - 1)])
}

// Разные награды на выбор
function arcadeRollRewardOptions(count) {
    var rewards = []
    var seenLabels = []
    var attempts = 0
    while (array_length(rewards) < count && attempts < 100) {
        attempts++
        var reward = arcadeRollRewardOption()
        if (array_contains(seenLabels, reward.label)) { continue }
        array_push(seenLabels, reward.label)
        array_push(rewards, reward)
    }
    return rewards
}

function arcadeOpenRewardChoice() {
    if (arcadeData().arcade.battleIndex mod ARCADE_IGNITE_EVERY == 0) {
        var highKinds = arcadeHighRewardKinds()
        var highRewards = []
        for (var kindIndex = 0; kindIndex < array_length(highKinds); kindIndex++) {
            array_push(highRewards, arcadeHighReward(highKinds[kindIndex]))
        }
        arcadeOpenRewards(loc("arcade.highRewardTitle"), highRewards)
        return
    }
    random_set_seed(arcadeData().arcade.rewardSeed)
    var rewards = arcadeRollRewardOptions(2)
    randomize()
    arcadeOpenRewards(loc("arcade.rewardTitle"), rewards)
}

// Награды карточками по шаблону: { card } или { title, icon, amount }
function arcadeOpenRewards(subtitle, rewards) {
    var items = []
    for (var rewardIndex = 0; rewardIndex < array_length(rewards); rewardIndex++) {
        var reward = rewards[rewardIndex]
        array_push(items, {
            card: reward[$ "card"],
            title: reward[$ "title"] ?? reward.label,
            icon: reward[$ "icon"] ?? noone,
            amount: reward[$ "amount"] ?? 0,
            onSelect: method({ reward: reward }, function() {
                reward.apply()
                if (!(reward[$ "deferAfter"] ?? false)) { arcadeAfterReward() }
            })
        })
    }
    modalOpen(modalRewardChoice(subtitle, items))
}

function arcadeStatIcon(stat) {
    switch (stat) {
        case "strength": return sprSurvivalStr
        case "intelligence": return sprSurvivalMagic
        case "guts": return sprSurvivalGuts
        case "aura": return sprSurvivalAura
        case "maxHp": return sprSurvivalHp
        case "maxMana": return sprSurvivalMp
    }
    return noone
}

function arcadeGrantRewardCard(ref) {
    var hero = arcadeData().arcade.character
    unlockCard(ref.id, ref.rarity, 1)
    var slot = firstFreeDeckSlot(hero)
    if (slot >= 0) {
        setDeckSlot(hero, slot, ref.id, ref.rarity)
    } else {
        markCardNew(ref.id, ref.rarity)
    }
}

function arcadeDeckCardCount() {
    var hero = arcadeData().arcade.character
    return deckFixedSlots(hero) + array_length(deckOf(hero).cards)
}

function arcadeDeckValid() {
    return arcadeDeckCardCount() >= ARCADE_MIN_DECK
}

function arcadeAfterReward() {
    arcadeData().arcade.rewardPending = false
    playerDataSave()
    // награду могли выбирать уже в комнате Survival, после перезахода в игру
    if (instance_exists(oArcade)) { oArcade.resumeArcade() }
    else { returnToOverworld() }
}

// Карты, доступные в забеге
function arcadeCardIds() {
    var excluded = [global.CardId.resurrection] // герой один, поднимать некого
    var ids = []
    var allIds = allCardIds()
    for (var cardIndex = 0; cardIndex < array_length(allIds); cardIndex++) {
        if (!array_contains(excluded, allIds[cardIndex])) { array_push(ids, allIds[cardIndex]) }
    }
    return ids
}

function arcadeRewardPool() {
    return { ids: arcadeCardIds(), rarities: zoneContent().rewardRarities }
}

function arcadeRewardCardRarity() {
    var deck = deckOf(arcadeData().arcade.character)
    var minRarity = CardsRarity.Epic
    var found = false
    for (var i = 0; i < array_length(deck.cards); i++) {
        if (!cardCanVaryRarity(deck.cards[i].id)) { continue }
        found = true
        if (deck.cards[i].rarity < minRarity) { minRarity = deck.cards[i].rarity }
    }
    return found ? minRarity : CardsRarity.Default
}

function arcadeRollRewardCardRef() {
    var ref = rollOneReward(arcadeRewardPool())
    if (cardCanVaryRarity(ref.id)) { ref.rarity = arcadeRewardCardRarity() }
    return ref
}

function arcadeCommonReward(kind) {
    switch (kind) {
        case "stat":
            var stats = ["maxHp", "maxMana", "strength", "intelligence", "guts", "aura"]
            var stat = stats[irandom(array_length(stats) - 1)]
            var statStep = ARCADE_STAT_STEP
            return { label: loc("arcade.statUp_" + stat),
                     title: loc("arcade.tile." + stat),
                     icon: arcadeStatIcon(stat),
                     amount: statStep[$ stat],
                     apply: method({ stat: stat }, function() {
                var step = ARCADE_STAT_STEP
                var h = arcadeData().arcade.hero
                h.bonus[$ stat] += step[$ stat]
                if (stat == "maxHp")   { h.hp   += step[$ stat] }
                if (stat == "maxMana") { h.mana += step[$ stat] }
            })}
        case "fullRestore":
            return { label: loc("arcade.fullRestore"),
                     title: loc("arcade.tile.fullRestore"),
                     icon: sprSurvivalCamp,
                     apply: method(undefined, function() {
                arcadeData().arcade.hero.hp = arcadeHeroMaxHp()
                arcadeData().arcade.hero.mana = arcadeHeroMaxMana()
            })}
        default:
            var cardRef = arcadeRollRewardCardRef()
            var cardCard = cardFromRef(cardRef)
            var cardLabel = (cardCard != undefined) ? cardDisplayName(cardCard) : loc("arcade.randomCard")
            return { label: cardLabel, card: cardCard, apply: method({ ref: cardRef }, function() {
                arcadeGrantRewardCard(ref)
            })}
    }
}

// Какие ценные награды сейчас имеют смысл: 0 - слот, 1 - воскрешение, 2 - улучшение карты
function arcadeHighRewardKinds() {
    var canAddSlot = deckOf(arcadeData().arcade.character).unlocked < DECK_CAPACITY
    return canAddSlot ? [0, 1, 2] : [1, 2]
}

function arcadeHighReward(which) {
    switch (which) {
        case 0:
            return { label: loc("arcade.extraSlot"), title: loc("arcade.tile.extraSlot"), amount: 1, apply: method(undefined, function() {
                var deck = global.playerData.decks[$ arcadeHeroKey()]
                deck.unlocked = min(DECK_CAPACITY, deck.unlocked + 1)
            })}
        case 1:
            return { label: loc("arcade.revive"), title: loc("arcade.tile.revive"), apply: method(undefined, function() {
                arcadeData().arcade.hero.reviveCharges += 1
            })}
        default:
            return { label: loc("arcade.raiseRarity"), title: loc("arcade.tile.raiseRarity"), deferAfter: true, apply: method(undefined, function() {
                arcadeOpenUpgradeChoice()
            })}
    }
}

function arcadeOpenUpgradeChoice() {
    var character = arcadeData().arcade.character
    var deck = deckOf(character)
    var canUpgrade = false
    for (var i = 0; i < array_length(deck.cards); i++) {
        if (cardRefCanUpgrade(deck.cards[i])) { canUpgrade = true; break }
    }
    if (!canUpgrade) {
        arcadeGrantRewardCard(arcadeRollRewardCardRef())
        arcadeAfterReward()
        return
    }
    modalOpen(modalCardUpgrade(loc("arcade.upgradeTitle"), character, method({ character: character }, function(slot) {
        arcadeRaiseCardRarity(character, slot)
        arcadeAfterReward()
    })))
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
    clearDeckSlot(character, slot)
    removeOwnedCard(ref.id, ref.rarity, 1)
    unlockCard(ref.id, next, 1)
    setDeckSlot(character, slot, ref.id, next)
}

function arcadeRaiseLowestCard() {
    var character = arcadeData().arcade.character
    var deck = deckOf(character)
    var bestSlot = -1
    var bestRarity = 99
    for (var i = 0; i < array_length(deck.cards); i++) {
        var card = deck.cards[i]
        if (!cardCanVaryRarity(card.id)) { continue }
        if (card.rarity < bestRarity) { 
            bestRarity = card.rarity
            bestSlot = card.slot
        }
    }
    if (bestSlot >= 0) { 
        arcadeRaiseCardRarity(character, bestSlot) 
    }
}

function arcadeRaiseDeckRarity() {
    var character = arcadeData().arcade.character
    var deck = deckOf(character)
    var slots = []
    for (var i = 0; i < array_length(deck.cards); i++) {
        array_push(slots, deck.cards[i].slot)
    }
    for (var i = 0; i < array_length(slots); i++) { 
        arcadeRaiseCardRarity(character, slots[i]) 
    }
}

function arcadeStartBattle() {
    var a = arcadeData().arcade
    var index = a.battleIndex
    var enc = makeEncounter(arcadeEnemyCreators(index), arcadeRewardPool())
    enc.mode = new ArcadeBattleMode(index)
    enc.canFlee = false
    enc.ignited = arcadeIsIgniteBattle(index)
    launchBattle(enc)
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
    if (a.battleIndex >= a.total && a.lastOutcome != ArcadeOutcome.Lose) { arcadeUnlockFira() }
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
    } catch (e) {
        file_delete(ARCADE_SAVE_FILE)
        return false
    }
    if (!variable_struct_exists(global.arcadeRun, "arcade")) {
        file_delete(ARCADE_SAVE_FILE)
        return false
    }
    arcadeEnterContext()
    decksDropUnknownCards()
    room_goto(ArcadeRoom)
    return true
}
