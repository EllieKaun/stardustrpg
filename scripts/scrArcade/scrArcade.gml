enum ArcadeButton { Cards, Next, Exit }
enum ArcadeState { Resume, Intermission, Launch, Won, Lost }
enum ArcadeOutcome { None, Win, Lose }

// Правила боя в аркаде
function ArcadeBattleMode(battleIndex) : BattleMode() constructor {
    self.battleIndex = battleIndex

    static createHeroes = function() { return [arcadeBuildHero()] }
    static enemyStatMult = function() { return arcadeEnemyStatMult(self.battleIndex) }
    static igniteStatMult = function() { return { strength: ARCADE_IGNITE_BOSS_ATK_MULT, intelligence: ARCADE_IGNITE_BOSS_ATK_MULT, hp: ARCADE_IGNITE_BOSS_HP_MULT, maxHp: ARCADE_IGNITE_BOSS_HP_MULT } }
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
    var progress = arcadeProgress(battleIndex)
    var hp = lerp(1, ARCADE_ENEMY_HP_MULT_MAX, progress) * power(ARCADE_ENEMY_HP_TIER_MULT, arcadeIgniteTier(battleIndex))
    var atk = lerp(1, ARCADE_ENEMY_ATK_MULT_MAX, progress)
    return { strength: atk, intelligence: atk, hp: hp, maxHp: hp }
}

function arcadeEnemyCount(battleIndex) {
    var counts = ARCADE_ENEMIES_PER_TIER
    return counts[min(array_length(counts) - 1, arcadeIgniteTier(battleIndex))]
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
        return { firaUnlocked: false, safarUnlocked: false } 
    }
    try {
        var buf = buffer_load(ARCADE_META_FILE)
        var str = buffer_read(buf, buffer_string)
        buffer_delete(buf)
        var meta = json_parse(str)
        if (!variable_struct_exists(meta, "firaUnlocked")) { 
            meta.firaUnlocked = false 
        }
        if (!variable_struct_exists(meta, "safarUnlocked")) { 
            meta.safarUnlocked = false 
        }
        return meta
    } catch (e) { 
        return { 
            firaUnlocked: false,
            safarUnlocked: false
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

function arcadeSafarUnlocked() { 
    return arcadeMetaLoad().safarUnlocked 
}

function arcadeRegisterRunWon(character) { 
    var meta = arcadeMetaLoad() 
    meta.firaUnlocked = true
    if (character == Characters.Fox) { meta.safarUnlocked = true }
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
        case Characters.Safar: return { 
            maxHp: 55, 
            maxMana: 40 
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
        case Characters.Safar:
            return [c.physicalDamageStunChanceSingleTarget,
                    c.physicalDamageSingleTarget,
                    c.magicalDamageSingleTarget,
                    c.instantHealSingleTarget,
                    c.buffPhysicalDamageSingleTarget ]
        default:
            return [c.magicalDamageSingleTarget,
                    c.magicalDamageStunChanceSingleTarget,
                    c.instantManaGainSingleTarget,
                    c.instantHealSingleTarget,
                    c.buffMagicalDamageSingleTarget ]
    }
}

function arcadeGrantStartingDeck(character) {
    var refs = companionStoryFixedRefs(character)
    var ids = arcadeStartingDeck(character)
    for (var i = 0; i < array_length(ids); i++) {
        array_push(refs, { id: ids[i], rarity: CardsRarity.Default })
    }
    var key = characterKey(character)
    global.playerData.decks[$ key].unlocked = min(DECK_CAPACITY, array_length(refs) - array_length(ids) + ARCADE_START_SLOTS)
    for (var i = 0; i < array_length(refs); i++) {
        unlockCard(refs[i].id, refs[i].rarity, 1)
        setDeckSlot(character, i, refs[i].id, refs[i].rarity)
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
    if (arcadeSafarUnlocked()) {
        array_push(options, { label: loc("arcade.pickSafar"), sprite: portraitSafar, onSelect: method(undefined, function() { arcadeStartRun(Characters.Safar) }) })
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

function arcadeEnemyCreators(index) {
    return enemyComposition(arcadeEnemyCount(index))
}

// Здоровье сохраняется в боях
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
    h.mana = hero.maxMana // мана после каждого боя восстанавливается полностью

    if (arcade.battleIndex >= arcade.total) {
        arcade.rewardPending = false
        playerDataSave()
        arcadeAfterReward()
        return
    }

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

function arcadeRollBattleRewards() {
    var rewards = arcadeRollRewardOptions(2)
    var seenLabels = []
    for (var rewardIndex = 0; rewardIndex < array_length(rewards); rewardIndex++) {
        array_push(seenLabels, rewards[rewardIndex].label)
    }
    var attempts = 0
    while (attempts < 100) {
        attempts++
        var cardReward = arcadeCommonReward("card")
        if (array_contains(seenLabels, cardReward.label)) { continue }
        array_push(rewards, cardReward)
        break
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
    var rewards = arcadeRollBattleRewards()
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
    return array_length(deckOf(hero).cards)
}

function arcadeDeckValid() {
    return arcadeDeckCardCount() >= ARCADE_MIN_DECK
}

function arcadeAfterReward() {
    arcadeData().arcade.rewardPending = false
    playerDataSave()
    if (instance_exists(oArcade)) { oArcade.resumeArcade() }
    else { returnToOverworld() }
}

// Карты, доступные в забеге
function arcadeCardIds() {
    var excluded = [global.CardId.resurrection] // исключения из наград по ид 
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
            var stats = arcadeRewardStats()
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

function arcadeRewardStats() {
    var offStat = (arcadeData().arcade.character == Characters.Viv) ? "intelligence" : "strength"
    var stats = []
    var allStats = ["maxHp", "maxMana", "strength", "intelligence", "guts", "aura"]
    for (var i = 0; i < array_length(allStats); i++) {
        if (allStats[i] != offStat) { array_push(stats, allStats[i]) }
    }
    return stats
}

// доступные хай реварды: 0 - слот, 1 - воскрешение, 2 - улучшение карты
function arcadeHighRewardKinds() {
    var kinds = []
    if (deckOf(arcadeData().arcade.character).unlocked < DECK_CAPACITY) { array_push(kinds, 0) }
    array_push(kinds, 1)
    if (arcadeDeckCanUpgrade()) { array_push(kinds, 2) }
    return kinds
}

function arcadeDeckCanUpgrade() {
    var deck = deckOf(arcadeData().arcade.character)
    for (var i = 0; i < array_length(deck.cards); i++) {
        if (cardRefCanUpgrade(deck.cards[i])) { return true }
    }
    return false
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
    if (!arcadeDeckCanUpgrade()) {
        arcadeGrantRewardCard(arcadeRollRewardCardRef())
        arcadeAfterReward()
        return
    }
    modalOpen(modalCardUpgrade(character, method({ character: character }, function(slot) {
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

function arcadeCheatKeyChar() {
    if (!keyboard_check_pressed(vk_anykey) || keyboard_check_pressed(ord("Y"))) { return "" }
    if (keyboard_check_pressed(ord("L"))) { return "l" }
    if (keyboard_check_pressed(ord("V"))) { return "v" }
    for (var i = 0; i <= 9; i++) {
        if (keyboard_check_pressed(ord(string(i))) || keyboard_check_pressed(vk_numpad0 + i)) { return string(i) }
    }
    if (keyboard_check_pressed(vk_shift) || keyboard_check_pressed(vk_control) || keyboard_check_pressed(vk_alt)) { return "" }
    return "_"
}

function arcadeCheatLevel(buffer) {
    buffer = string_replace_all(string_lower(buffer), "дмд", "lvl")
    var pos = string_last_pos("lvl", buffer)
    if (pos == 0) { return -1 }
    var digits = string_delete(buffer, 1, pos + 2)
    if (digits == "" || string_digits(digits) != digits) { return -1 }
    return real(digits)
}

function arcadeCheatSkipTo(battleNumber) {
    var arcade = arcadeData().arcade
    var target = clamp(battleNumber - 1, 0, arcade.total - 1)
    if (target <= arcade.battleIndex) { return false }
    while (arcade.battleIndex < target) {
        arcade.battleIndex += 1
        if (arcade.battleIndex mod ARCADE_IGNITE_EVERY == 0) {
            arcadeRaiseDeckRarity()
            var kinds = arcadeHighRewardKinds()
            var kind = kinds[irandom(array_length(kinds) - 1)]
            if (kind == 2) { arcadeRaiseLowestCard() } else { arcadeHighReward(kind).apply() }
        } else {
            var options = arcadeRollBattleRewards()
            var reward = options[irandom(array_length(options) - 1)]
            if (reward[$ "deferAfter"] ?? false) { arcadeRaiseLowestCard() } else { reward.apply() }
        }
    }
    arcade.lastOutcome = ArcadeOutcome.Win
    arcade.rewardPending = false
    arcade.hero.hp = arcadeHeroMaxHp()
    arcade.hero.mana = arcadeHeroMaxMana()
    playerDataSave()
    return true
}

function arcadePressButton(action) {
    with (oArcade) { pressIntermissionButton(action) }
}

function arcadeIntermissionButton(action, label, enabled = true) {
    return {
        label: label,
        cancel: false,
        closes: false,
        enabled: enabled,
        onSelect: method({ action: action }, function() { arcadePressButton(action) })
    }
}

function arcadeIntermissionScreen() {
    var buttonParams = { height: 0.12, buttonWidthFraction: 0.26, buttonHeightFraction: 1, textSize: 0.5 }
    return uiScreen(modalSpec({
        tag: "arcadeIntermission",
        layout: ModalLayout.FullScreen,
        padding: 0,
        blockGap: 0.02,
        dim: 0,
        inputGuard: 1,
        navAxis: "grid",
        initialCursor: arcadeDeckValid() ? ArcadeButton.Next : ArcadeButton.Cards,
        pages: [{ blocks: [
            ModalSpacer({ height: 0.055 }),
            ModalTitle(method(undefined, function() {
                var arcade = arcadeData().arcade
                return loc("arcade.battleOf") + string(arcade.battleIndex + 1) + "/" + string(arcade.total)
            }), { height: 0.09, size: 1, outline: true }),
            ModalSpacer(),
            ModalTitle(method(undefined, function() {
                return arcadeDeckValid() ? "" : loc("arcade.deckTooSmall")
            }), { height: 0.06, size: 0.75, outline: true }),
            ModalButtons([
                arcadeIntermissionButton(ArcadeButton.Cards, loc("arcade.btnCards")),
                arcadeIntermissionButton(ArcadeButton.Next, loc("arcade.btnNextBattle"), method(undefined, arcadeDeckValid))
            ], buttonParams),
            ModalButtons([
                arcadeIntermissionButton(ArcadeButton.Exit, loc("arcade.btnExit"))
            ], buttonParams),
            ModalSpacer({ height: 0.02 })
        ] }]
    }))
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
    if (a.battleIndex >= a.total && a.lastOutcome != ArcadeOutcome.Lose) { arcadeRegisterRunWon(a.character) }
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
