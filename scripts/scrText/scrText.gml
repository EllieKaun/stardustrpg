//// Текстовые хелперы: шрифтовая лесенка, подбор размера, перенос и отрисовка

function uiFontInit() {
    // Один пиксельный шрифт (Pixellari), только кратные нативным 16 px размеры, чтобы не мылился
    var candidates = ["fnPix_16", "fnPix_32", "fnPix_48", "fnPix_64", "fnPix_80", "fnPix_96"]
    var ladder = []
    var prevFont = draw_get_font()
    for (var index = 0; index < array_length(candidates); index++) {
        var fontAsset = asset_get_index(candidates[index])
        if (fontAsset >= 0 && font_exists(fontAsset)) {
            draw_set_font(fontAsset)
            array_push(ladder, { font: fontAsset, lineH: max(1, string_height("0")) })
        }
    }
    if (array_length(ladder) == 0) {
        draw_set_font(fnPix_16)
        array_push(ladder, { font: fnPix_16, lineH: max(1, string_height("0")) })
    }
    if (prevFont >= 0) { draw_set_font(prevFont) }
    array_sort(ladder, function(first, second) { return first.lineH - second.lineH })
    global.uiFontLadder = ladder
    global.uiFontCurrent = ladder[array_length(ladder) - 1].font
}

function uiFont() {
    if (!variable_global_exists("uiFontLadder")) { uiFontInit() }
    return global.uiFontCurrent
}

function uiTextScale(text, targetH, maxW) {
    if (!variable_global_exists("uiFontLadder")) { uiFontInit() }
    var ladder = global.uiFontLadder
    var pickIndex = 0
    for (var index = 0; index < array_length(ladder); index++) {
        if (ladder[index].lineH <= targetH) { pickIndex = index }
    }

    if (ladder[pickIndex].lineH > targetH) {
        var pick = ladder[pickIndex]
        global.uiFontCurrent = pick.font
        draw_set_font(pick.font)
        var textScale = targetH / pick.lineH
        var textWidth = string_width(text) * textScale
        if (textWidth > maxW) { textScale *= maxW / max(1, textWidth) }
        return textScale
    }

    while (pickIndex > 0) {
        draw_set_font(ladder[pickIndex].font)
        if (string_width(text) <= maxW) { break }
        pickIndex--
    }
    var pick = ladder[pickIndex]
    global.uiFontCurrent = pick.font
    draw_set_font(pick.font)
    var overflowWidth = string_width(text)
    if (overflowWidth > maxW) { return maxW / max(1, overflowWidth) }
    return 1
}

// Общий размер для группы подписей (табы): берём самую тесную и подгоняем под неё остальные
// Возвращает { font, scale } и сразу ставит этот шрифт
function uiTextFitCommon(texts, targetH, maxW) {
    var common = undefined
    for (var textIndex = 0; textIndex < array_length(texts); textIndex++) {
        var textScale = uiTextScale(texts[textIndex], targetH, maxW)
        var lineHeight = string_height("0") * textScale
        if (common == undefined || lineHeight < common.lineHeight) {
            common = { font: global.uiFontCurrent, scale: textScale, lineHeight: lineHeight }
        }
    }
    if (common == undefined) { return { font: uiFont(), scale: 1 } }
    draw_set_font(common.font)
    for (var textIndex = 0; textIndex < array_length(texts); textIndex++) {
        var textWidth = string_width(texts[textIndex]) * common.scale
        if (textWidth > maxW) { common.scale *= maxW / max(1, textWidth) }
    }
    global.uiFontCurrent = common.font
    return { font: common.font, scale: common.scale }
}

// Ручной перенос строк под ширину maxW текущим шрифтом
function wrapTextToWidth(text, maxW) {
    var wrappedText = ""
    var currentLine = ""
    var word = ""
    var textLength = string_length(text)
    for (var index = 1; index <= textLength + 1; index++) {
        var currentChar = (index <= textLength) ? string_char_at(text, index) : "\n"
        if (currentChar == " " || currentChar == "\n") {
            if (word != "") {
                var candidateLine = (currentLine == "") ? word : currentLine + " " + word
                if (currentLine != "" && string_width(candidateLine) > maxW) {
                    wrappedText += currentLine + "\n"
                    currentLine = word
                } else {
                    currentLine = candidateLine
                }
                word = ""
            }
            if (currentChar == "\n") {
                wrappedText += currentLine
                if (index <= textLength) { wrappedText += "\n" }
                currentLine = ""
            }
        } else {
            word += currentChar
        }
    }
    return wrappedText
}

// Подбор шрифта под область
function fitWrappedText(text, areaW, areaH, maxLineH = 1000000) {
    if (!variable_global_exists("uiFontLadder")) { uiFontInit() }
    var ladder = global.uiFontLadder
    var prevFont = draw_get_font()
    var best = undefined
    var fallback = undefined
    var fallbackSize = -1
    for (var index = 0; index < array_length(ladder); index++) {
        if (ladder[index].lineH > maxLineH && (best != undefined || fallback != undefined)) { break }
        draw_set_font(ladder[index].font)
        var wrapped = wrapTextToWidth(text, areaW)
        var textWidth = string_width(wrapped)
        var textHeight = string_height(wrapped)
        if (textWidth <= areaW && textHeight <= areaH) {
            best = { font: ladder[index].font, scale: 1, text: wrapped }
            continue
        }
        var fitScale = min(1, min(areaW / max(1, textWidth), areaH / max(1, textHeight)))
        // После уменьшения по высоте остаётся пустая ширина: переносим строки шире
        // с учётом масштаба, чтобы было меньше строк и текст получился крупнее
        if (fitScale < 1) {
            var widerWrapped = wrapTextToWidth(text, areaW / fitScale)
            var widerScale = min(1, min(areaW / max(1, string_width(widerWrapped)), areaH / max(1, string_height(widerWrapped))))
            if (widerScale > fitScale) {
                fitScale = widerScale
                wrapped = widerWrapped
            }
        }
        var effective = fitScale * ladder[index].lineH // итоговая высота строки на экране
        if (effective >= fallbackSize) {
            fallbackSize = effective
            fallback = { font: ladder[index].font, scale: fitScale, text: wrapped }
        }
    }
    draw_set_font(prevFont)
    return best ?? fallback
}

function drawUiText(textX, textY, text, targetHeight, maxWidth = 1000000) {
    var textScale = uiTextScale(text, targetHeight, maxWidth)
    draw_text_transformed(floor(textX), floor(textY), text, textScale, textScale, 0)
    return textScale
}

// Чуть более жирный текст: рисуем дважды со смещением вдоль оси X карты
function drawTextBold(textX, textY, text, scale, angle, color, alpha) {
    textX = floor(textX)
    textY = floor(textY)
    draw_text_transformed_colour(textX, textY, text, scale, scale, angle, color, color, color, color, alpha)

    var lineHeightOnScreen = string_height("0") * scale
    if (lineHeightOnScreen < 16) { return }
    var boldOffset = max(1, round(scale * 0.4))
    draw_text_transformed_colour(textX + dcos(angle) * boldOffset, textY - dsin(angle) * boldOffset, text, scale, scale, angle, color, color, color, color, alpha)
}

function drawTextTransformedOutline(textX, textY, text, scale, angle, mainColor, outlineColor, outlineSize, alpha = 1) {
    textX = floor(textX)
    textY = floor(textY)
    var px = max(1, round(outlineSize))
    for (var i = 0; i < 8; i++) {
        draw_text_transformed_colour(textX + dcos(i * 45) * px, textY - dsin(i * 45) * px, text, scale, scale, angle, outlineColor, outlineColor, outlineColor, outlineColor, alpha)
    }
    draw_text_transformed_colour(textX, textY, text, scale, scale, angle, mainColor, mainColor, mainColor, mainColor, alpha)
}

function drawUiTextOutline(textX, textY, text, targetHeight, outlineColor = c_black, outlineSize = 2, maxWidth = 1000000) {
    var textScale = uiTextScale(text, targetHeight, maxWidth)
    var mainColor = draw_get_colour()
    drawTextTransformedOutline(textX, textY, text, textScale, 0, mainColor, outlineColor, max(1, round(textScale * outlineSize)))
    return textScale
}

function drawFitTextInArea(
    text,
    areaX,
    areaY,
    areaWidth,
    areaHeight
) {
    var fonts = UI_FONT_STACK

    for (var index = 0; index < array_length(fonts); index++) {
        draw_set_font(fonts[index])

        if (string_width_ext(text, -1, areaWidth) <= areaWidth &&
            string_height_ext(text, -1, areaHeight) <= areaHeight) {
            draw_text(areaX, areaY, text)
            break
        }
    }
}

// Подобрать шрифт и отрисовать текст центрировано
function drawFitTextCentered(text, areaX, areaY, areaW, areaH, fonts = undefined) {
    if (fonts != undefined && array_length(fonts) > 0) {
        for (var fontIndex = 0; fontIndex < array_length(fonts); fontIndex++) {
            draw_set_font(fonts[fontIndex]);
            if (string_width(text) <= areaW && string_height(text) <= areaH) { break }
        }
    }
    draw_set_halign(fa_center)
    draw_set_valign(fa_middle)

    draw_text(floor(areaX + areaW / 2), floor(areaY + areaH / 2), text)
    draw_set_halign(fa_left)
    draw_set_valign(fa_top)
}
