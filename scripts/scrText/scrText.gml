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

// Во сколько раз текст должен стать крупнее, чтобы ради этого взять дробный масштаб вместо чёткого размера
#macro TEXT_FIT_SCALED_GAIN 1.25
#macro TEXT_FIT_SCALE_STEPS 7

// Наибольший масштаб текущего шрифта, при котором текст с переносами влезает в область
function fitTextScaled(text, areaW, areaH) {
    var low = 0
    var high = 1
    var fitted = undefined
    for (var step = 0; step < TEXT_FIT_SCALE_STEPS; step++) {
        var textScale = (low + high) / 2
        var wrapped = wrapTextToWidth(text, areaW / textScale)
        if (string_width(wrapped) * textScale <= areaW && string_height(wrapped) * textScale <= areaH) {
            fitted = { scale: textScale, text: wrapped }
            low = textScale
        } else {
            high = textScale
        }
    }
    if (fitted != undefined) { return fitted }
    var wrappedText = wrapTextToWidth(text, areaW)
    return {
        scale: min(1, areaW / max(1, string_width(wrappedText)), areaH / max(1, string_height(wrappedText))),
        text: wrappedText
    }
}

// Подбор шрифта под область: самый крупный размер лесенки, который влезает без масштаба.
// Размеры лесенки отличаются вдвое (16 -> 32), поэтому с allowScaled следующий размер ужимается под область,
// если так текст заметно крупнее. Рисовать такой текст нужно со сглаживанием (texfilter)
function fitWrappedText(text, areaW, areaH, maxLineH = 1000000, allowScaled = false) {
    if (!variable_global_exists("uiFontLadder")) { uiFontInit() }
    var ladder = global.uiFontLadder
    var prevFont = draw_get_font()
    var best = undefined
    var bestLineH = 0
    for (var index = 0; index < array_length(ladder); index++) {
        var entry = ladder[index]
        if (entry.lineH > maxLineH && best != undefined) { break }
        draw_set_font(entry.font)
        var wrapped = wrapTextToWidth(text, areaW)
        if (string_width(wrapped) <= areaW && string_height(wrapped) <= areaH) {
            best = { font: entry.font, scale: 1, text: wrapped }
            bestLineH = entry.lineH
            continue
        }
        // первый невлезший размер: дальше шрифты только крупнее
        if (best == undefined || allowScaled) {
            var scaled = fitTextScaled(text, areaW, areaH)
            if (best == undefined || scaled.scale * entry.lineH >= bestLineH * TEXT_FIT_SCALED_GAIN) {
                best = { font: entry.font, scale: scaled.scale, text: scaled.text }
            }
        }
        break
    }
    draw_set_font(prevFont)
    return best
}

function drawUiText(textX, textY, text, targetHeight, maxWidth = 1000000) {
    var textScale = uiTextScale(text, targetHeight, maxWidth)
    draw_text_transformed(floor(textX), floor(textY), text, textScale, textScale, 0)
    return textScale
}

// Цифры и заглавные буквы стоят в строке шрифта выше середины (снизу место под хвосты букв).
// На сколько опустить текст с fa_middle, чтобы он встал ровно по центру. Шрифт должен быть уже выбран
#macro TEXT_INK_SHIFT (3 / 32)
function textInkShift(textScale) {
    return string_height("0") * textScale * TEXT_INK_SHIFT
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
