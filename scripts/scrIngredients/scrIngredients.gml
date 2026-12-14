function ingredientAdd(character, ingredient) {
    while (array_length(character.ingredients) >= INGREDIENT_MAX) {
        array_delete(character.ingredients, 0, 1)
    }
    array_push(character.ingredients, ingredient)
    refreshDynamicCards(character)
}

function ingredientAddRandom(character) {
    ingredientAdd(character, choose(
        Ingredient.Flower,
        Ingredient.Leaf,
        Ingredient.Mushroom
    ))
}

function  ingredientPeek(character) {
    var n = array_length(character.ingredients)
    if (n == 0) { return undefined }
        
    return character.ingredients[n - 1]
}

function ingredientTake(character) {
    if (array_length(character.ingredients) == 0) { return undefined }
    var taken = array_pop(character.ingredients)
    refreshDynamicCards(character)
    return taken
}

function ingredientTakeAll(character) {
    var takeAll = character.ingredients
    character.ingredients = []
    refreshDynamicCards(character)
    return takeAll
}

function ingredientFitsCard(ingredient, card) {
    var effects = card.effects
    for (var index = 0; index < array_length(effects); index++) {
        var effect = effects[index]
        var effectType = variable_struct_exists(effect, "type") ? effect.type : undefined
        if (ingredient == Ingredient.Flower && effectType == EffectTypes.Heal) {
            return true
        }
        if (ingredient == Ingredient.Mushroom && effectType == EffectTypes.Damage) {
            return true 
        }
        if (ingredient == Ingredient.Leaf) {
            if (variable_struct_exists(effect, "chance")) { return true }

            if (effectType == EffectTypes.Debuff
                || effectType == EffectTypes.Weakening
                || effectType == EffectTypes.CreateTemporaryWeakness) {
                    return true
            }
        }
    }
    return false
}


// Ингредиенты, которые потратит карта, если сыграть её сейчас: колба берёт все, обычная карта - последний подходящий
function ingredientsForCard(character, card) {
    if (card.isFlask) { return character.ingredients }
    var topIngredient = ingredientPeek(character)
    if (topIngredient == undefined || !ingredientFitsCard(topIngredient, card)) { return [] }
    return [topIngredient]
}

#macro CARD_INGREDIENT_SIZE 0.28 // размер значка относительно ширины карты
#macro CARD_INGREDIENT_OVERLAP 0.25 // какая часть значка заходит на карту

// Значки ингредиентов над верхним краем карты
function drawCardIngredients(cardIngredients, centerX, centerY, cardW, cardH, angle) {
    var count = array_length(cardIngredients)
    if (count == 0) { return }
    var outline = max(1, round(guiScale()))
    var iconSize = round(cardW * CARD_INGREDIENT_SIZE)
    var step = iconSize + outline * 3
    var localY = -cardH * 0.5 - iconSize * (0.5 - CARD_INGREDIENT_OVERLAP)
    localY += sin(current_time / 250) * outline // лёгкое покачивание

    for (var index = 0; index < count; index++) {
        var icon = ingredientIcon(cardIngredients[index])
        if (icon == noone) { continue }
        var localX = (index - (count - 1) / 2) * step
        var point = cardLocalToScreen(centerX, centerY, localX, localY, angle)
        var iconX = round(point.x - iconSize * 0.5)
        var iconY = round(point.y - iconSize * 0.5)
        // обводка силуэта, чтобы значок читался на любом фоне
        gpu_set_fog(true, c_black, 0, 0)
        draw_sprite_stretched(icon, 0, iconX - outline, iconY, iconSize, iconSize)
        draw_sprite_stretched(icon, 0, iconX + outline, iconY, iconSize, iconSize)
        draw_sprite_stretched(icon, 0, iconX, iconY - outline, iconSize, iconSize)
        draw_sprite_stretched(icon, 0, iconX, iconY + outline, iconSize, iconSize)
        gpu_set_fog(false, c_black, 0, 0)
        draw_sprite_stretched(icon, 0, iconX, iconY, iconSize, iconSize)
    }
}

// Сколько ходов ингредиент добавит карте, если сыграть её сейчас. Колба тратит ингредиенты по-своему
function ingredientBonusTurns(ingredient, card) {
    if (ingredient != Ingredient.Leaf || card.isFlask) { return 0 }
    return ingredientFitsCard(ingredient, card) ? 1 : 0
}

// Перестроить все динамические карты персонажа под текущие условия
function refreshDynamicCards(character) {
    var lists = [ character.getCardsInHand(), character.getOriginalDeck(), character.getShuffeledDeck() ]
    for (var l = 0; l < array_length(lists); l++) {
        var cards = lists[l]
        for (var i = 0; i < array_length(cards); i++) {
            if (variable_struct_exists(cards[i], "isFlask") && cards[i].isFlask) {
                flaskRefresh(cards[i], character)
            }
        }
    }
}

// Иконка ингредиента 
function ingredientIcon(ingredient) {
    switch (ingredient) {
        case Ingredient.Flower: return sprIngredientFlower
        case Ingredient.Mushroom: return sprIngredientMushroom
        case Ingredient.Leaf: return sprIngredientPineCone
    }
    return noone
}
