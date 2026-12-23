function characterKey(character) {
    switch (character) {
        case Characters.Lana: return "lana"
        case Characters.Viv: return "viv"
        case Characters.Safar: return "safar"
        case Characters.Fox: return "fox"
        default: return "lana"
    }
}

// Нужно мапить айди карты и редкость карты в одну строку, чтобы потом восстанавливать карты как структуры 
// и не создавать много айдишек для каждой редкости
function collectionKey(cardIdentifier, rarity) {
    return cardIdentifier + "@" + string(rarity)
}

// Достать деку по персонажу
function deckOf(character) {
    var key = characterKey(character)
    if (!variable_struct_exists(global.playerData.decks, key)) { companionEnsureDeck(character) }
    return global.playerData.decks[$ key]
}

function deckCharacters() {
    if (variable_struct_exists(global.playerData, "party")) { return global.playerData.party }
    var characters = [Characters.Lana, Characters.Viv]
    var companion = activeCompanion()
    if (companion != COMPANION_NONE) { array_push(characters, companion) }
    return characters
}

//// Работа с картами

// Открыть карту для пользователя 
function unlockCard(cardIdentifier, rarity = CardsRarity.Default, count = 1) {
    if (!cardExists(cardIdentifier)) { 
        show_debug_message("unlockCard: unknown id " + string(cardIdentifier))
        return 
    }
    if (!cardCanVaryRarity(cardIdentifier)) { rarity = CardsRarity.Default }
        
    var keyOfCard = collectionKey(cardIdentifier, rarity)
    var collection = global.playerData.collection
    if (variable_struct_exists(collection, keyOfCard)) {
        collection[$ keyOfCard].count += count
    } else {
        collection[$ keyOfCard] = { id: cardIdentifier, rarity: rarity, count: count }
    }
}

// пометить карту как новая
function markCardNew(cardIdentifier, rarity = CardsRarity.Default) {
    var keyOfCard = collectionKey(cardIdentifier, rarity)
    var collection = global.playerData.collection
    if (variable_struct_exists(collection, keyOfCard)) { 
        collection[$ keyOfCard][$ "new"] = true 
    }
}

// снять метку новая
function clearCardNew(cardIdentifier, rarity = CardsRarity.Default) {
    var keyOfCard = collectionKey(cardIdentifier, rarity)
    var collection = global.playerData.collection
    if (variable_struct_exists(collection, keyOfCard)) { 
        collection[$ keyOfCard][$ "new"] = false
    }
}

// Забрать карту у пользователя
function removeOwnedCard(cardIdentifier, rarity = CardsRarity.Default, count = 1) {
    var keyOfCard = collectionKey(cardIdentifier, rarity)
    var collection = global.playerData.collection
    if (!variable_struct_exists(collection, keyOfCard)) { return }
    collection[$ keyOfCard].count -= count
    if (collection[$ keyOfCard].count <= 0) { variable_struct_remove(collection, keyOfCard) }
}

// Проверка, есть ли карта с ид
function isCardOwned(cardIdentifier, rarity = CardsRarity.Default) {
    return getOwnedCount(cardIdentifier, rarity) > 0
}

// Количество карт по ид
function getOwnedCount(cardIdentifier, rarity = CardsRarity.Default) {
    var keyOfCard = collectionKey(cardIdentifier, rarity)
    var collection = global.playerData.collection
    return variable_struct_exists(collection, keyOfCard) ? collection[$ keyOfCard].count : 0
}

// Массив ссылок на карты (разница в том, что тут не целые структуры картб, а ид) [{ id, rarity, count }]
function getCollectionRefs() {
    var result  = []
    var collection  = global.playerData.collection
    var cardKeys = variable_struct_get_names(collection);
    for (var keyIndex = 0; keyIndex < array_length(cardKeys); keyIndex++) array_push(result, collection[$ cardKeys[keyIndex]])
    return result
}

// Массив структур кард
function getCollectionCards() {
    var references = getCollectionRefs()
    var result  = []
    for (var refIndex = 0; refIndex < array_length(references); refIndex++) {
        var card = cardFromRef(references[refIndex])
        if (card != undefined) { array_push(result, card) }
    }
    return result
}

//// Работа с деками

// Количество кард в деке персонажа
function countCardInDeck(character, cardIdentifier, rarity) {
    var cards = deckOf(character).cards
    var count = 0
    for (var cardIndex = 0; cardIndex < array_length(cards); cardIndex++)
        if (cards[cardIndex].id == cardIdentifier && cards[cardIndex].rarity == rarity) { count++ }
    return count
}

// Карта персонажа в слоте в деке персонажа, если есть 
function deckSlotRef(character, slot) {
    var cards = deckOf(character).cards
    for (var cardIndex = 0; cardIndex < array_length(cards); cardIndex++)
        if (cards[cardIndex].slot == slot) { return cards[cardIndex] }
    return undefined
}

// Очистить слот в деке персонажа
function clearDeckSlot(character, slot) {
    var deck = deckOf(character)
    for (var cardIndex = 0; cardIndex < array_length(deck.cards); cardIndex++) {
        if (deck.cards[cardIndex].slot == slot) { 
            array_delete(deck.cards, cardIndex, 1)
            return 
        }
    }
}

// Не занятые ни одной декой копии карты
function freeCopies(cardIdentifier, rarity = CardsRarity.Default) {
    var used = 0
    var characters = deckCharacters()
    for (var characterIndex = 0; characterIndex < array_length(characters); characterIndex++) {
        used += countCardInDeck(characters[characterIndex], cardIdentifier, rarity)
    }
    return getOwnedCount(cardIdentifier, rarity) - used
}

// Добавить карту в деку персонажа
function setDeckSlot(character, slot, cardIdentifier, rarity = CardsRarity.Default) {
    if (!cardCanVaryRarity(cardIdentifier)) { rarity = CardsRarity.Default }

    var deck = deckOf(character)
    if (slot < deckFixedSlots(character) || slot >= deck.unlocked) {
        return false
    }
    if (!isCardOwned(cardIdentifier, rarity)) {
        return false
    }
    if (freeCopies(cardIdentifier, rarity) <= 0) {
        return false
    }
    var existing = deckSlotRef(character, slot)
    var alreadyHere = (existing != undefined && existing.id == cardIdentifier && existing.rarity == rarity)

    if (alreadyHere) {
        return false
    }
    clearDeckSlot(character, slot)
    array_push(deck.cards, { slot: slot, id: cardIdentifier, rarity: rarity })
    return true
}

// Первый разблокированный и пустой слот деки, иначе -1
function firstFreeDeckSlot(character) {
    var deck = deckOf(character)
    for (var slotIndex = deckFixedSlots(character); slotIndex < deck.unlocked; slotIndex++) {
        if (deckSlotRef(character, slotIndex) == undefined) { return slotIndex }
    }
    return -1
}

// Разблокировать слот в деке персонажа
function unlockDeckSlot(character, _count = 1) {
    var deck = deckOf(character)
    deck.unlocked = min(deckSlotLimitFor(character), deck.unlocked + _count)
}

function unlockDeckSlotForHeroes(_count = 1) {
    unlockDeckSlot(Characters.Lana, _count)
    unlockDeckSlot(Characters.Viv, _count)
}

// Индекс текущей зоны. Пока в игре одна зона
function currentZoneIndex() {
    return 0
}

// Максимум слотов деки, которые можно открыть в текущей зоне
function deckSlotLimit() {
    var limits = ZONE_DECK_SLOT_LIMITS
    return min(DECK_CAPACITY, limits[min(currentZoneIndex(), array_length(limits) - 1)])
}

function deckSlotLimitFor(character) {
    if (!isCompanion(character)) { return deckSlotLimit() }
    return min(DECK_CAPACITY, deckSlotLimit() + deckDefaultUnlocked(character) - DECK_DEFAULT_UNLOCKED)
}

// Убрать из дек карты, которых больше нет в игре
function decksDropUnknownCards() {
    if (!variable_global_exists("cardRegistry")) { return }
    var decks = global.playerData.decks
    var deckKeys = variable_struct_get_names(decks)
    for (var keyIndex = 0; keyIndex < array_length(deckKeys); keyIndex++) {
        var cards = decks[$ deckKeys[keyIndex]].cards
        for (var cardIndex = array_length(cards) - 1; cardIndex >= 0; cardIndex--) {
            if (!cardExists(cards[cardIndex].id)) { array_delete(cards, cardIndex, 1) }
        }
    }
}

// Очистить деку персонажа 
function clearDeck(character) {
    deckOf(character).cards = []
}

//// Работа с UI декбилдера

// Иконка персонажа
function characterIcon(character) {
    switch (character) {
        case Characters.Lana: return LanaIcon
        case Characters.Viv: return VivIcon
        case Characters.Safar: return SafarIcon
        case Characters.Fox: return FiraIcon
        default: return noone
    }
}

function deckPutCard(character, slot, ref) {
    var isDeckSlotSet = setDeckSlot(character, slot, ref.id, ref.rarity)
    if (isDeckSlotSet) {
        clearCardNew(ref.id, ref.rarity)
        analyticsAddToDeck(characterKey(character), ref.id, ref.rarity)
    }
    return isDeckSlotSet
}

function deckMoveCard(character, slotA, slotB) {
    if (slotA == slotB) { return false }
    var fixedSlots = deckFixedSlots(character)
    if (slotA < fixedSlots || slotB < fixedSlots) { return false }
    var refA = deckSlotRef(character, slotA)
    var refB = deckSlotRef(character, slotB)
    if (refA == undefined) { return false }
        
    clearDeckSlot(character, slotA)
    clearDeckSlot(character, slotB)
    var isDeckSlotSet = setDeckSlot(character, slotB, refA.id, refA.rarity)
    if (refB != undefined) {
        isDeckSlotSet = isDeckSlotSet && setDeckSlot(character, slotA, refB.id, refB.rarity)
    }
    if (!isDeckSlotSet) {
        // вернуть как было
        clearDeckSlot(character, slotA)
        clearDeckSlot(character, slotB)
        setDeckSlot(character, slotA, refA.id, refA.rarity)
        if (refB != undefined) { setDeckSlot(character, slotB, refB.id, refB.rarity) }
    }
    return isDeckSlotSet
}

function deckRemoveCard(charcter, slot) {
    if (deckSlotRef(charcter, slot) == undefined) { return false }

    clearDeckSlot(charcter, slot)
    return true
}

// Построение слотов панели всех карт.
// Одинаковые карты (id+редкость) группируются в один слот с числом.
// Если часть копий занята деками — они выделяются в отдельные слоты:
// свободные, занятые текущей декой, занятые чужими деками.
// currentCharacter — чья дека сейчас открыта.
function buildCollectionSlots(category = undefined, cols = 4, currentCharacter = Characters.Lana, cardSet = undefined) {
    var refs = getCollectionRefs()
    var otherCharacters = []
    var characters = deckCharacters()
    for (var characterIndex = 0; characterIndex < array_length(characters); characterIndex++) {
        if (characters[characterIndex] != currentCharacter) { array_push(otherCharacters, characters[characterIndex]) }
    }
    var slots = []

    for (var refIndex = 0; refIndex < array_length(refs); refIndex++) {
        var cardRef = refs[refIndex]
        var card = cardFromRef(cardRef)
        if (card == undefined) { continue }
        if (category != undefined && cardCategoryOf(card) != category) { continue }
        if (cardSet != undefined && cardSetOfCard(card) != cardSet) { continue }

        var total = cardRef.count
        var inCurrent = countCardInDeck(currentCharacter, cardRef.id, cardRef.rarity)
        var inOthers = array_create(array_length(otherCharacters), 0)
        var inOther = 0
        for (var otherIndex = 0; otherIndex < array_length(otherCharacters); otherIndex++) {
            inOthers[otherIndex] = countCardInDeck(otherCharacters[otherIndex], cardRef.id, cardRef.rarity)
            inOther += inOthers[otherIndex]
        }
        var freeCount = max(0, total - inCurrent - inOther)

        // свободные копии — обычный слот с числом, можно добавлять
        if (freeCount > 0) {
            var newSlot = new Slot(SlotState.Filled, card)
            newSlot.ref = { id: cardRef.id, rarity: cardRef.rarity }
            newSlot.count = freeCount
            newSlot.addable = true
            newSlot.isNew = (cardRef[$ "new"] == true)
            array_push(slots, newSlot)
        }
        // копии в текущей деке — иконка владельца, добавлять нельзя
        if (inCurrent > 0) {
            var newSlot = new Slot(SlotState.Filled, card)
            newSlot.ref = { id: cardRef.id, rarity: cardRef.rarity }
            newSlot.count = inCurrent
            newSlot.ownerIcon = characterIcon(currentCharacter)
            newSlot.addable = false
            array_push(slots, newSlot)
        }
        // копии в чужих деках — затемнены, добавлять нельзя
        for (var otherIndex = 0; otherIndex < array_length(otherCharacters); otherIndex++) {
            if (inOthers[otherIndex] <= 0) { continue }
            var newSlot = new Slot(SlotState.Filled, card)
            newSlot.ref = { id: cardRef.id, rarity: cardRef.rarity }
            newSlot.count = inOthers[otherIndex]
            newSlot.dimmed = true
            newSlot.ownerIcon = characterIcon(otherCharacters[otherIndex])
            newSlot.addable = false
            array_push(slots, newSlot)
        }
    }

    // добить пустыми до минимум 20 слотов
    var count = array_length(slots)
    var totalSlots = max(ceil(20 / cols) * cols, ceil(count / cols) * cols)
    repeat (totalSlots - count) array_push(slots, new Slot(SlotState.Empty))

    return slots
}

function cardSetOfCard(card) {
    return variable_struct_exists(card, "cardSet") ? card.cardSet : CardSet.Base
}

function ownedCardSets() {
    var sets = [CardSet.Base]
    var refs = getCollectionRefs()
    for (var refIndex = 0; refIndex < array_length(refs); refIndex++) {
        var set = cardSetById(refs[refIndex].id)
        if (!array_contains(sets, set)) { array_push(sets, set) }
    }
    array_sort(sets, true)
    return sets
}

function cardSetTab(cardSet) {
    switch (cardSet) {
        case CardSet.Forest: return { name: loc("deck.packForest"), sprite: TabFill, tint: #3E8E41 }
        case CardSet.Engineer: return { name: loc("deck.packEngineer"), sprite: TabFill, tint: #8A6A3A }
        default: return { name: loc("deck.packBase"), sprite: TabFill, tint: #5B4BA8 }
    }
}

function cardCategoryTab(category) {
    switch (category) {
        case CardCategory.Magic: return { name: loc("deck.magic"), sprite: MagicBtn }
        case CardCategory.Attack: return { name: loc("deck.attack"), sprite: AttackBtn }
        case CardCategory.Buff: return { name: loc("deck.buff"), sprite: BuffBtn }
        case CardCategory.Heal: return { name: loc("deck.heal"), sprite: HealBtn }
        case CardCategory.Special: return { name: loc("deck.special"), sprite: SpecialBtn, textColor: c_black }
        default: return { name: loc("deck.all"), sprite: TabFill, tint: #F0D58C, textColor: c_black }
    }
}

function collectibleCardIds() {
    if (variable_struct_exists(global.playerData, "collectibleIds")) { return global.playerData.collectibleIds }
    var content = zoneContent()
    var ids = []
    appendRewardIds(ids, content.rewardAlways)
    appendRewardIds(ids, content.rewardNightOnly)
    appendRewardIds(ids, content.rewardAfterBoss)
    appendRewardIds(ids, content.rewardForestSet)
    appendRewardIds(ids, content.questCards)
    for (var shopIndex = 0; shopIndex < array_length(content.shopCards); shopIndex++) {
        appendRewardIds(ids, [content.shopCards[shopIndex].id])
    }
    return ids
}

function ownedCardIds() {
    var ids = []
    var refs = getCollectionRefs()
    for (var refIndex = 0; refIndex < array_length(refs); refIndex++) {
        var cardRef = refs[refIndex]
        if (cardRef.count > 0 && !array_contains(ids, cardRef.id)) { array_push(ids, cardRef.id) }
    }
    return ids
}

function collectionProgress(category = undefined, cardSet = undefined) {
    var collectible = collectibleCardIds()
    var owned = ownedCardIds()
    var progress = { owned: 0, total: 0 }
    for (var idIndex = 0; idIndex < array_length(collectible); idIndex++) {
        var cardDefinition = global.cardRegistry[$ collectible[idIndex]]
        if (category != undefined && cardDefinition.category != category) { continue }
        if (cardSet != undefined && cardDefinition.cardSet != cardSet) { continue }
        progress.total++
        if (array_contains(owned, cardDefinition.id)) { progress.owned++ }
    }
    return progress
}

function progressText(progress) {
    return string(progress.owned) + "/" + string(progress.total)
}

// Построение слотов для панели деки персонажа, пустые, залоченные и заполненные картой
function buildDeckSlots(character, total = DECK_CAPACITY) {
    var deck = deckOf(character)
    var fixedRefs = companionFixedRefs(character)
    var slots = []
    for (var slotIndex = 0; slotIndex < total; slotIndex++) {
        if (slotIndex < array_length(fixedRefs)) {
            var fixedSlot = new Slot(SlotState.Filled, cardFromRef(fixedRefs[slotIndex]))
            fixedSlot.ref = fixedRefs[slotIndex]
            fixedSlot.fixed = true
            fixedSlot.ownerIcon = LockIcon
            array_push(slots, fixedSlot)
            continue
        }
        if (slotIndex >= deck.unlocked) { 
            array_push(slots, new Slot(SlotState.Locked))
            continue 
        }
        var cardRef = deckSlotRef(character, slotIndex)
        if (cardRef != undefined) { 
            var newSlot = new Slot(SlotState.Filled, cardFromRef(cardRef))
            newSlot.ref = { id: cardRef.id, rarity: cardRef.rarity }
            array_push(slots, newSlot) 
        }
        else { array_push(slots, new Slot(SlotState.Empty)) }
    }
    return slots
}

//// Вспомогательные методы

// Открыть количество карт
function unlockAllCards(count = 9) {
    var keys = variable_struct_get_names(global.cardRegistry)
    for (var keyIndex = 0; keyIndex < array_length(keys); keyIndex++) 
        unlockCard(keys[keyIndex], CardsRarity.Default, count)
}

// Ресет данных для теста
function playerDataResetForTesting() {
    global.playerData = playerDataDefault()
    playerDataSave()
}

function isBossDefeated() {
    if (!variable_struct_exists(global.playerData, "bossDefeated")) { global.playerData.bossDefeated = false }
    return global.playerData.bossDefeated
}

function markBossDefeated() {
    global.playerData.bossDefeated = true
    playerDataSave()
}

