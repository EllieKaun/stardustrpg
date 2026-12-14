setCrispGui(guiBaseWidth(), guiBaseHeight())

var screenWidth  = display_get_gui_width()
var screenHeight = display_get_gui_height()
var scaleToGui = guiScale()

// Хит-боксы для мыши
cardHitRects = []
menuHitRects = []
cancelHitRect = undefined

var cardDeskHeight = screenHeight / 3
var topSpacing = (3 + 2) * scaleToGui
var bottomSpacing = 3 * scaleToGui
var cardSpacing = 6 * scaleToGui
var cardHeight = cardDeskHeight - (topSpacing + bottomSpacing)
var cardWidth = cardHeight * 2 / 3

// Стол
var cardDeskWidth = cardWidth * maxCardsOnDeskNumber + cardSpacing * (maxCardsOnDeskNumber + 1)
var cardDeskStartX = (screenWidth - cardDeskWidth) / 2
var cardDeskStartY = screenHeight - cardDeskHeight
tutorialCardsRect = { x: cardDeskStartX, y: cardDeskStartY, w: cardDeskWidth, h: cardDeskHeight }

var currentState = stateAt(battleState)
if (currentState != undefined) {
    var drawUnder = currentState[StateHook.DrawUnder]
    if (drawUnder != undefined) { drawUnder() }
}

// Рисуем карты.
var hasSelected = instance_exists(selectedCharacter) // марионетка могла погибнуть и раствориться
var opponentTurn = (hasSelected
    && (selectedCharacter.isEnemy || selectedCharacter.isPuppet))
var battleLost = (battleState == BattleStates.GameOver)
if (!battleLost && (opponentTurn || battleState == BattleStates.EnemysTurn || battleState == BattleStates.PuppetTurn || battleState == BattleStates.StunnedTurn)) {
    draw_set_color(c_white)
    draw_set_halign(fa_center)
    draw_set_valign(fa_middle)
    var waitLabel = (hasSelected && battleState == BattleStates.StunnedTurn) ? unitDisplayName(selectedCharacter.name) + loc("battle.stunnedSuffix") : loc("battle.waiting")
    drawUiText(cardDeskStartX + cardDeskWidth / 2, cardDeskStartY + cardDeskHeight / 2, waitLabel, cardDeskHeight * 0.18)
    draw_set_halign(fa_left)
    draw_set_valign(fa_top)
} else if (!battleLost) {
    if (hasSelected) {
        var hand = selectedCharacter.getCardsInHand()
        var handSize = min(array_length(hand), maxCardsOnDeskNumber)
        var topIngredient = ingredientPeek(selectedCharacter) // выбор карт, которым подходит ингредиент

        var verticalPadding = 8 * scaleToGui
        var drawCardH = cardDeskHeight - verticalPadding * 2
        var drawCardW = drawCardH * 2 / 3

        var handCenterX = cardDeskStartX + cardDeskWidth / 2
        var handCenterY = cardDeskStartY + cardDeskHeight / 2 + cardDeskHeight * 0.08
        var spread = min(drawCardW * 0.8, (cardDeskWidth - drawCardW) / max(1, handSize))
        var middleIndex = (handSize - 1) / 2

        var arcLift = 2 * scaleToGui
        var arcTilt = 5 // поворот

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
                var offsetFromMiddle  = i - middleIndex

                // сначала расчет оффсетов и поворотов, потом по выделению оффсет, потом скейлим к ui
                var cardCenterX = handCenterX + offsetFromMiddle * spread
                var cardCenterY = handCenterY - abs(offsetFromMiddle) * arcLift
                var angle = -offsetFromMiddle * arcTilt
                var scale = 1

                if (isSelected) {
                    cardCenterY -= 6 * scaleToGui
                    scale = 1.12
                    angle = 0
                }

                card.bonusTurns = ingredientBonusTurns(topIngredient, card) // длительность на карте с учётом листа
                drawCardFace(card, cardCenterX, cardCenterY, drawCardW, drawCardH, angle, scale, 1, isSelected)

                array_push(ingredientMarks, {
                    ingredients: ingredientsForCard(selectedCharacter, card),
                    x: cardCenterX, y: cardCenterY,
                    w: drawCardW * scale, h: drawCardH * scale,
                    angle: angle
                })

                // хит-бокс карты для мыши (координаты окна, с учётом наклона)
                array_push(cardHitRects, {
                    x: cardCenterX, y: cardCenterY,
                    w: drawCardW * scale, h: drawCardH * scale,
                    angle: angle, index: i
                })

                var boundsHalfW = (drawCardW * abs(dcos(angle)) + drawCardH * abs(dsin(angle))) * scale * 0.5
                var boundsHalfH = (drawCardW * abs(dsin(angle)) + drawCardH * abs(dcos(angle))) * scale * 0.5
                handLeft = min(handLeft, cardCenterX - boundsHalfW)
                handRight = max(handRight, cardCenterX + boundsHalfW)
                handTop = min(handTop, cardCenterY - boundsHalfH)
                handBottom = max(handBottom, cardCenterY + boundsHalfH)

                if (isSelected && focusArea == FocusArea.Deck && battleState == BattleStates.CharacterPlay) {
                    var selectedCardWidth = drawCardW * scale
                    draw_sprite_ext(sPointer, 0, cardCenterX - selectedCardWidth / 2, cardCenterY, scaleToGui, scaleToGui, 0, c_white, 1)
                }
            }
        }
        for (var markIndex = 0; markIndex < array_length(ingredientMarks); markIndex++) {
            var mark = ingredientMarks[markIndex]
            drawCardIngredients(mark.ingredients, mark.x, mark.y, mark.w, mark.h, mark.angle)
        }
        if (handRight > handLeft) {
            tutorialCardsRect = { x: handLeft, y: handTop, w: handRight - handLeft, h: handBottom - handTop }
        }

        var deckCount = array_length(selectedCharacter.getShuffeledDeck())
        if (deckCount > 0) {
            var deckH = cardDeskHeight * 0.7
            var deckScale = deckH / sprite_get_height(CardBack)
            var deckW = sprite_get_width(CardBack) * deckScale
            var deckMargin = 8 * scaleToGui
            var deckStep = 2 * scaleToGui
            var deckX = screenWidth - deckMargin - deckW
            var deckBottomY = screenHeight - deckMargin

            for (var i = 0; i < deckCount; i++) {
                var deckCardX = deckX - i * deckStep
                var deckCardY = deckBottomY - deckH - i * deckStep
                draw_sprite_stretched(CardBack, 0, deckCardX, deckCardY, deckW, deckH)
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
