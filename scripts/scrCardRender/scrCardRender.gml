// Все координаты ниже в пикселях спрайта cardBaseSpr

//// Прямоугольник описания на лице карты
#macro CARD_DESC_X1 28
#macro CARD_DESC_Y1 138
#macro CARD_DESC_X2 124
#macro CARD_DESC_Y2 193


//// Лицо карты с текстом
// Шаг округления высоты карты
#macro CARD_FACE_BUCKET_PX 6
// Середина звезды (мана) и сердца (хп) относительно центра карты
#macro CARD_COST_MP_X 39
#macro CARD_COST_MP_Y -75
#macro CARD_COST_HP_X 41
#macro CARD_COST_HP_Y -78

function cardFaceLayout(card, faceW, faceH) {
    locEnsure()
    if (!variable_global_exists("cardFaceLayouts")) { global.cardFaceLayouts = {} }

    var bucketH = max(CARD_FACE_BUCKET_PX, round(faceH / CARD_FACE_BUCKET_PX) * CARD_FACE_BUCKET_PX)
    var cacheKey = string(card.name) + "|" + string(card.rarity) + "|" + global.language + "|" + string(bucketH) + "|" + string(cardDurationTurns(card)) + "|" + string(card[$ "flaskForm"])
    if (variable_struct_exists(global.cardFaceLayouts, cacheKey)) { return global.cardFaceLayouts[$ cacheKey] }

    var baseW = sprite_get_width(card.cardBaseSpr)
    var baseH = sprite_get_height(card.cardBaseSpr)
    var bucketW = (faceH != 0) ? faceW * bucketH / faceH : faceW
    // прямоугольник описания
    var areaW = (CARD_DESC_X2 - CARD_DESC_X1) / baseW * bucketW
    var areaH = (CARD_DESC_Y2 - CARD_DESC_Y1) / baseH * bucketH

    var prevFont = draw_get_font()
    // описание с карты 
    var descText = cardDisplayDesc(card)
    var fittedText = fitWrappedText(descText, areaW, areaH, undefined, true)

    var costTxt = string(card.costValue())
    var costScale = uiTextScale(costTxt, bucketH * 0.16, bucketW * 0.24)
    var layout = {
        descFont: fittedText.font, descScale: fittedText.scale, descText: fittedText.text,
        costTxt: costTxt, costFont: draw_get_font(), costScale: costScale
    }
    draw_set_font(prevFont)
    global.cardFaceLayouts[$ cacheKey] = layout
    return layout
}

// Рисуем полностью карту (спрайты + описание + стоимость)
// центр centerX,centerY, целевой размер cardWidth,cardHeight, поворот angle
function drawCardFace(card, centerX, centerY, cardWidth, cardHeight, angle, scale = 1, alpha = 1, isSelected = false, tint = c_white) {
    var baseW = sprite_get_width(card.cardBaseSpr)
    var baseH = sprite_get_height(card.cardBaseSpr)
    // сколько пикселей экрана приходится на один пиксель cardBaseSpr
    var spriteScaleX = (cardWidth / baseW) * scale
    var spriteScaleY = (cardHeight / baseH) * scale

    var layers = [card.cardBaseSpr, cardSetBackground(card), card.cardIllustrationSpr, card.cardBorderSpr, card.cardTokenSpr]
    if (card.energy > 0) { array_push(layers, (card.energy >= 2) ? sprCostTwoEnergy : sprCostEnergy) }
    for (var layerIndex = 0; layerIndex < array_length(layers); layerIndex++) {
        draw_sprite_ext(layers[layerIndex], 0, centerX, centerY, spriteScaleX, spriteScaleY, angle, tint, alpha)
    }
    
    // Настройка текста
    var layout = cardFaceLayout(card, cardWidth, cardHeight)
    var prevFont = draw_get_font()
    draw_set_halign(fa_center)
    draw_set_valign(fa_middle)

    // Включение сглаживания при повороте или скейле, чтобы текст не выглядел плохо(
    var textIsTransformed = (angle != 0) || (scale != 1)
        || (layout.descScale != 1) || (layout.costScale != 1)
    var prevTexFilter = gpu_get_texfilter()
    if (textIsTransformed) { gpu_set_texfilter(true) }

    // описание
    if (layout.descText != "") {
        draw_set_font(layout.descFont)
        var descLocalX = ((CARD_DESC_X1 + CARD_DESC_X2) * 0.5 - baseW * 0.5) * spriteScaleX
        var descLocalY = ((CARD_DESC_Y1 + CARD_DESC_Y2) * 0.5 - baseH * 0.5) * spriteScaleY
        var descPoint = cardLocalToScreen(centerX, centerY, descLocalX, descLocalY, angle)
        drawTextBold(descPoint.x, descPoint.y, layout.descText, layout.descScale * scale, angle, c_black, alpha)
    }

    // стоимость
    draw_set_font(layout.costFont)
    var costIsHp = (card.cardTokenSpr == hpCostToken)
    var costTextScale = layout.costScale * scale
    var costLocalX = (costIsHp ? CARD_COST_HP_X : CARD_COST_MP_X) * spriteScaleX
    var costLocalY = (costIsHp ? CARD_COST_HP_Y : CARD_COST_MP_Y) * spriteScaleY + textInkShift(costTextScale)
    drawCardStatText(centerX, centerY, costLocalX, costLocalY, angle, layout.costTxt, tint, costTextScale)
    gpu_set_texfilter(prevTexFilter)

    draw_set_halign(fa_left)
    draw_set_valign(fa_top)
    draw_set_color(c_white)
    draw_set_font(prevFont)
    
    if (isSelected) {
        draw_sprite_ext(sprCardSelected, 0, centerX, centerY, spriteScaleX, spriteScaleY, angle, c_white, 1)
    }
}

function cardLocalToScreen(centerX, centerY, localX, localY, angle) {
    return {
        x: centerX + localX * dcos(angle) + localY * dsin(angle),
        y: centerY - localX * dsin(angle) + localY * dcos(angle)
    }
}

function drawCardStatText(centerX, centerY, localX, localY, angle, text, color, scale) {
    if (text == "") { return }
    var shadowOffset = max(1, scale)
    var mainPoint = cardLocalToScreen(centerX, centerY, localX, localY, angle)
    var shadowPoint = cardLocalToScreen(centerX, centerY, localX + shadowOffset, localY + shadowOffset, angle)
    draw_text_transformed_colour(shadowPoint.x, shadowPoint.y, text, scale, scale, angle, c_black, c_black, c_black, c_black, 0.6)
    drawTextBold(mainPoint.x, mainPoint.y, text, scale, angle, color, 1)
}

function rotatedRectHalfExtents(w, h, angle) {
    var cosA = abs(dcos(angle))
    var sinA = abs(dsin(angle))
    return { halfW: (w * cosA + h * sinA) * 0.5, halfH: (w * sinA + h * cosA) * 0.5 }
}
