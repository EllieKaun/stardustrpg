setCrispGui(guiBaseWidth(), guiBaseHeight())

var screenWidth  = display_get_gui_width()
var screenHeight = display_get_gui_height()
var scaleToGui = guiScale()

// Хит-боксы для мыши
cardHitRects = []
menuHitRects = []
cancelHitRect = undefined

// Стол
var desk = cardDeskGeometry()
var cardDeskHeight = desk.deskH
var cardDeskWidth = desk.deskW
var cardDeskStartX = desk.deskX
var cardDeskStartY = desk.deskY
tutorialCardsRect = { x: cardDeskStartX, y: cardDeskStartY, width: cardDeskWidth, height: cardDeskHeight }

var currentState = stateAt(battleState)
if (currentState != undefined) {
    var drawUnder = currentState[StateHook.DrawUnder]
    if (drawUnder != undefined) { drawUnder() }
}

// Рисуем карты
var hasSelected = instance_exists(selectedCharacter) // Проверка на существование персонажа
var opponentTurn = (hasSelected
    && (selectedCharacter.isEnemy || selectedCharacter.isPuppet))
var battleLost = (battleState == BattleStates.GameOver)
if (!battleLost && (opponentTurn 
                    || battleState == BattleStates.EnemysTurn 
                    || battleState == BattleStates.PuppetTurn 
                    || battleState == BattleStates.StunnedTurn)) {
    draw_set_color(c_white)
    draw_set_halign(fa_center)
    draw_set_valign(fa_middle)
    var waitLabel = (hasSelected && battleState == BattleStates.StunnedTurn) 
                    ? unitDisplayName(selectedCharacter.name) + loc("battle.stunnedSuffix")
                    : loc("battle.waiting")
    var deskCenterX = cardDeskStartX + cardDeskWidth / 2
    var deskCenterY = cardDeskStartY + cardDeskHeight / 2
    var showPlay = (is_struct(opponentPlay) && hasSelected && opponentPlay.actor == selectedCharacter
                    && battleState != BattleStates.StunnedTurn)
    if (showPlay) {
        // *иконка врага* разыгрывает *карта*
        var playIcon = enemyIconSprite(selectedCharacter)
        var playText = " " + loc("battle.opponentPlays") + " " + cardDisplayName(opponentPlay.card)
        var iconSize = (playIcon != noone) ? floor(cardDeskHeight * 0.3) : 0
        var textScale = uiTextScale(playText, cardDeskHeight * 0.18, cardDeskWidth * 0.9 - iconSize)
        var rowWidth = iconSize + string_width(playText) * textScale
        var rowLeft = floor(deskCenterX - rowWidth / 2)
        if (playIcon != noone) {
            draw_sprite_stretched(playIcon, 0, rowLeft, floor(deskCenterY - iconSize / 2), iconSize, iconSize)
        }
        draw_set_halign(fa_left)
        draw_text_transformed(floor(rowLeft + iconSize), floor(deskCenterY), playText, textScale, textScale, 0)
    } else {
        drawUiText(deskCenterX, deskCenterY, waitLabel, cardDeskHeight * 0.18)
    }
    draw_set_halign(fa_left)
    draw_set_valign(fa_top)
} else if (!battleLost) {
    if (hasSelected) {
        var hand = selectedCharacter.getCardsInHand()
        var handSize = min(array_length(hand), maxCardsOnDeskNumber)
        var topIngredient = ingredientPeek(selectedCharacter) // выбор карт, которым подходит ингредиент

        var handLeft = infinity
        var handTop = infinity
        var handRight = -infinity
        var handBottom = -infinity
        var ingredientMarks = [] // рисуем после всех карт, чтобы соседние карты не закрывали значки

        // Рисуем карты в две фазы, невыбранные, затем выбранная, чтобы поверх рисовать выбранную
        for (var pass = 0; pass < 2; pass++) {
            for (var i = 0; i < handSize; i++) {
                var isSelected = (selectedCard == i)
                if ((pass == 0) == isSelected) { continue }

                var card = hand[i]
                if (cardIsAnimating(card)) { continue } // летит — не рисуем в руке
                var slot = handSlotTransform(i, handSize, isSelected)
                var cardCenterX = slot.x
                var cardCenterY = slot.y
                var angle = slot.angle
                var scale = slot.scale
                var drawCardW = slot.w
                var drawCardH = slot.h

                card.bonusTurns = ingredientBonusTurns(topIngredient, card) // длительность на карте с учётом листа
                drawCardFace(card, cardCenterX, cardCenterY, drawCardW, drawCardH, angle, scale, 1, isSelected)

                array_push(ingredientMarks, {
                    ingredients: ingredientsForCard(selectedCharacter, card),
                    x: cardCenterX, y: cardCenterY,
                    width: drawCardW * scale, height: drawCardH * scale,
                    angle: angle
                })

                // хит-бокс карты для мыши (координаты окна, с учётом наклона)
                array_push(cardHitRects, {
                    x: cardCenterX, y: cardCenterY,
                    width: drawCardW * scale, height: drawCardH * scale,
                    angle: angle, index: i
                })

                var bounds = rotatedRectHalfExtents(drawCardW * scale, drawCardH * scale, angle)
                handLeft = min(handLeft, cardCenterX - bounds.halfW)
                handRight = max(handRight, cardCenterX + bounds.halfW)
                handTop = min(handTop, cardCenterY - bounds.halfH)
                handBottom = max(handBottom, cardCenterY + bounds.halfH)

                if (isSelected && focusArea == FocusArea.Deck && battleState == BattleStates.CharacterPlay) {
                    var selectedCardWidth = drawCardW * scale
                    draw_sprite_ext(sPointer, 0, cardCenterX - selectedCardWidth / 2, cardCenterY, scaleToGui, scaleToGui, 0, c_white, 1)
                }
            }
        }
        for (var markIndex = 0; markIndex < array_length(ingredientMarks); markIndex++) {
            var mark = ingredientMarks[markIndex]
            drawCardIngredients(mark.ingredients, mark.x, mark.y, mark.width, mark.height, mark.angle)
        }
        if (handRight > handLeft) {
            tutorialCardsRect = { x: handLeft, y: handTop, width: handRight - handLeft, height: handBottom - handTop }
        }

        var deckCount = array_length(selectedCharacter.getShuffeledDeck())
        if (deckCount > 0) {
            var pile = deckPileGeometry()
            for (var i = 0; i < deckCount; i++) {
                var pileCard = deckPileCardPos(pile, i)
                draw_sprite_stretched(CardBack, 0, pileCard.x, pileCard.y, pile.w, pile.h)
            }
        }
    }
}

if (battleState != BattleStates.Victory && battleState != BattleStates.GameOver) {
    drawPartyPanels(heroes, selectedCharacter)
}

if (currentState != undefined) {
    var drawOver = currentState[StateHook.DrawOver]
    if (drawOver != undefined) { drawOver() }
}

// Летящие карты
for (var i = 0; i < array_length(activeCardAnims); i++) {
    activeCardAnims[i].draw()
}

drawWeakSpotImpact(screenWidth, screenHeight)

drawFpsDebug()
