// Мой фреймворк для верстки диалогов с готовыми отрисовщиками независимо от использования

function modalBlockInit() {
    global.modalBlocks = {}

    variable_struct_set(
        global.modalBlocks, 
        "column", 
        {
            draw: function(block, modalWindow, rect) {
                modalLayoutBlocks(modalWindow, block.children, rect, false, modalBlockGap(block), block.justify)
            }
        }
    )

    variable_struct_set(
        global.modalBlocks, 
        "row", 
        {
            draw: function(block, modalWindow, rect) {
                modalLayoutBlocks(modalWindow, block.children, rect, true, modalBlockGap(block), block.justify)
            }
        }
    )

    variable_struct_set(global.modalBlocks, "custom", {
        draw: function(block, modalWindow, rect) { block.drawFn(modalWindow, rect) }
    })

    variable_struct_set(global.modalBlocks, "spacer", {
        draw: function(block, modalWindow, rect) {}
    })

    // title — одна строка, подгоняется под высоту блока
    variable_struct_set(global.modalBlocks, "title", {
        draw: function(block, modalWindow, rect) { 
            var text = uiValue(block.text)
            if (text == "") { return }
            draw_set_color(block.color)
            draw_set_halign(block.align)
            draw_set_valign(fa_middle)
            var titleX = modalAlignX(rect, block.align)
            var titleY = rect.y + rect.height * 0.5
            if (block.outline) {
                drawUiTextOutline(titleX, titleY, text, rect.height * block.size, c_black, block[$ "outlineSize"] ?? max(2, round(guiScale())), rect.width)
                return
            }
            drawUiText(titleX, titleY, text, rect.height * block.size, rect.width)
        }
    })

    // панель со своими отступами, внутри столбик блоков
    variable_struct_set(global.modalBlocks, "box", {
        draw: function(block, modalWindow, rect) {
            draw_sprite_stretched(block.sprite, 0, rect.x, rect.y, rect.width, rect.height)
            var inset = block.inset * guiScale()
            modalLayoutBlocks(modalWindow, block.children, {
                x: rect.x + inset,
                y: rect.y + inset,
                width: rect.width - inset * 2,
                height: rect.height - inset * 2
            }, false)
        }
    })

    // text — абзац с переносами, если нужно для диалогов печатается по буквам
    variable_struct_set(global.modalBlocks, "text", {
        draw: function(block, modalWindow, rect) { 
            var text = uiValue(block.text)
            if (text == "" || rect.height <= 0) { return }
            var fitted = fitWrappedText(text, rect.width, rect.height, block.maxLineHeight * guiScale())
            if (fitted == undefined) { return }
            block.revealLength = string_length(fitted.text)
            var shown = block.typewriter 
                ? string_copy(fitted.text, 1, floor(modalWindow.charProgress)) 
                : fitted.text
                
            var previousFont = draw_get_font()
            draw_set_font(fitted.font)
            var fullWidth = string_width(fitted.text) * fitted.scale
            var fullHeight = string_height(fitted.text) * fitted.scale
            var textX = modalAlignX(rect, block.align, fullWidth)
            var textY = (block.valign == fa_middle) ? rect.y + (rect.height - fullHeight) * 0.5 : rect.y
            draw_set_color(block.color)
            draw_text_transformed(floor(textX), floor(textY), shown, fitted.scale, fitted.scale, 0)
            draw_set_font(previousFont)
        }
    })

    variable_struct_set(global.modalBlocks, "sprite", {
        draw: function(block, modalWindow, rect) {
            var side = min(rect.width, rect.height)
            if (block.frame) {
                draw_set_color(c_white)
                draw_rectangle(rect.x, rect.y, rect.x + side, rect.y + side, false)
            }
            if (block.sprite == undefined || !sprite_exists(block.sprite)) { return }
            if (block.stretch) {
                draw_sprite_stretched(block.sprite, 0, rect.x, rect.y, side, side)
                return
            }
            var spriteScale = min(side / sprite_get_width(block.sprite), 
                                    side / sprite_get_height(block.sprite))
            draw_sprite_ext(block.sprite, 
                            0, 
                            rect.x + side / 2, 
                            rect.y + side / 2, 
                            spriteScale, 
                            spriteScale, 
                            0, 
                            c_white, 
                            1)
        }
    })  

    // карта по центру 
    variable_struct_set(global.modalBlocks, "card", {
        draw: function(block, modalWindow, rect) {
            if (block.card == undefined) { return }
            var cardHeight = min(rect.height, rect.width * 3 / 2)
            drawCardFace(block.card, rect.x + rect.width * 0.5, rect.y + rect.height * 0.5, cardHeight * 2 / 3, cardHeight, 0, 1, 1, false)
        }
    })  

    // несколько кнопок подряд
    variable_struct_set(global.modalBlocks, "buttons", {
        draw: function(block, modalWindow, rect) {
            var scaleToGui = guiScale()
            var count = array_length(block.items)
            var vertical = block.vertical
            var buttonGap = block.gap * scaleToGui
            var buttonWidth = (block.buttonWidthFraction != undefined) ? rect.width * block.buttonWidthFraction : block.buttonWidth * scaleToGui
            var buttonHeight = (block.buttonHeightFraction != undefined) ? rect.height * block.buttonHeightFraction : block.buttonHeight * scaleToGui
            if (vertical) {
                buttonWidth = min(rect.width, buttonWidth)
                buttonHeight = min(buttonHeight, (rect.height - buttonGap * (count - 1)) / max(1, count))
            } else {
                buttonHeight = min(rect.height, buttonHeight)
            }
            var stepX = vertical ? 0 : buttonWidth + buttonGap
            var stepY = vertical ? buttonHeight + buttonGap : 0
            var groupWidth = vertical ? buttonWidth : buttonWidth * count + buttonGap * (count - 1)
            var groupHeight = vertical ? buttonHeight * count + buttonGap * (count - 1) : buttonHeight
            var startX = rect.x + (rect.width - groupWidth) / 2
            var startY = rect.y + (rect.height - groupHeight) / 2
            draw_set_halign(fa_center)
            draw_set_valign(fa_middle)
            for (var buttonIndex = 0; buttonIndex < count; buttonIndex++) {
                var item = block.items[buttonIndex]
                var buttonX = floor(startX + buttonIndex * stepX)
                var buttonY = floor(startY + buttonIndex * stepY)
                var enabled = modalItemEnabled(item)
                var isSelected = modalSelectable(modalWindow, item, buttonX, buttonY, buttonWidth, buttonHeight)
                var isCancel = item[$ "cancel"] ?? (count > 1 && buttonIndex == 0)
                var buttonSprite = item[$ "sprite"] ?? (isCancel ? sprDialogButton : sprDialogConfirm)
                if (isSelected) { drawSelectionOutline(buttonSprite, buttonX, buttonY, buttonWidth, buttonHeight, 0.5) }
                draw_sprite_stretched_ext(buttonSprite, 0, buttonX, buttonY, buttonWidth, buttonHeight, c_white, enabled ? 1 : 0.5)
                draw_set_color(enabled ? (isCancel ? DIALOG_NAVY : c_white) : c_gray)
                drawUiText(buttonX + buttonWidth / 2, buttonY + buttonHeight / 2, uiValue(item.label), buttonHeight * block.textSize, buttonWidth * 0.85)
            }
        }
    })

    // ответы в диалоге столбиком, появляются после печати текста
    variable_struct_set(global.modalBlocks, "options", {
        draw: function(block, modalWindow, rect) {
            if (!modalWindow.fullyRevealed()) { return }
            var count = array_length(block.items)
            var lineHeight = rect.height / max(count, block.minLines)
            if (block.maxLineHeight != undefined) { lineHeight = min(lineHeight, block.maxLineHeight * guiScale()) }
            for (var optionIndex = 0; optionIndex < count; optionIndex++) {
                var item = block.items[optionIndex]
                var optionY = rect.y + optionIndex * lineHeight
                var isSelected = modalSelectable(modalWindow, item, rect.x, optionY, rect.width, lineHeight)
                draw_set_color(isSelected ? c_yellow : c_white)
                drawUiText(rect.x, optionY, (isSelected ? "> " : "   ") + item.label, lineHeight * 0.8, rect.width)
            }
        }
    })

    variable_struct_set(global.modalBlocks, "cardRow", {
        draw: function(block, modalWindow, rect) {
            var scaleToGui = guiScale()
            var count = array_length(block.items)
            var cardGap = 16 * scaleToGui
            var noteHeight = 12 * scaleToGui
            var noteGap = 5 * scaleToGui
            var noteSpace = block.reserveNote ? noteHeight + noteGap : 0
            var headroom = block.tileHeadroom ? rewardTileHeadroom() : 0
            var cardHeight = (rect.height - noteSpace) * block.heightShare / (1 + headroom)
            var cardWidth = floor(min(cardHeight * 2 / 3, (rect.width - (count - 1) * cardGap) / count))
            cardHeight = floor(cardWidth * 3 / 2)
            var startX = rect.x + (rect.width - (count * cardWidth + (count - 1) * cardGap)) / 2
            var startY = floor(rect.y + (rect.height - cardHeight - noteSpace) / 2 + cardHeight * headroom / 2)
            for (var itemIndex = 0; itemIndex < count; itemIndex++) {
                var item = block.items[itemIndex]
                var cardX = floor(startX + itemIndex * (cardWidth + cardGap))
                var isSelected = modalSelectable(modalWindow, item, cardX, startY, cardWidth, cardHeight)
                var cardY = isSelected ? startY - 3 * scaleToGui : startY
                if (item[$ "card"] != undefined) {
                    drawCard(item.card, cardX, cardY, cardWidth, cardHeight, isSelected, 1)
                } else {
                    drawRewardTile(item, cardX, cardY, cardWidth, cardHeight, isSelected)
                }
                if (item[$ "note"] != undefined) {
                    var noteWidth = cardWidth * 0.8
                    var noteX = cardX + (cardWidth - noteWidth) / 2
                    var noteY = startY + cardHeight + noteGap
                    draw_sprite_stretched(sprDialogButton, 0, noteX, noteY, noteWidth, noteHeight)
                    draw_set_halign(fa_center)
                    draw_set_valign(fa_middle)
                    draw_set_color(DIALOG_NAVY)
                    drawUiText(noteX + noteWidth / 2, noteY + noteHeight / 2, item.note, noteHeight * 0.55, noteWidth * 0.85)
                    draw_set_color(c_white)
                }
            }
        }
    })

    variable_struct_set(global.modalBlocks, "price", {
        draw: function(block, modalWindow, rect) {
            drawPriceTag(rect.x, rect.y, rect.width, rect.height, uiValue(block.value), block)
        }
    })

    // выбор персонажа по портрету
    variable_struct_set(global.modalBlocks, "portraitChoice", {
        draw: function(block, modalWindow, rect) {
            var scaleToGui = guiScale()
            var count = array_length(block.items)
            var portraitGap = 14 * scaleToGui
            var nameHeight = 14 * scaleToGui
            var boxSize = floor(min(rect.height - nameHeight, (rect.width - portraitGap * (count - 1)) / count))
            var frameSize = ceil(boxSize / sprite_get_width(sprBoxPortraitBig))
            var startX = rect.x + (rect.width - (boxSize * count + portraitGap * (count - 1))) / 2
            var boxY = floor(rect.y + (rect.height - boxSize - nameHeight) / 2)
            draw_set_halign(fa_center)
            draw_set_valign(fa_middle)
            for (var itemIndex = 0; itemIndex < count; itemIndex++) {
                var item = block.items[itemIndex]
                var boxX = floor(startX + itemIndex * (boxSize + portraitGap))
                var isSelected = modalSelectable(modalWindow, item, boxX, boxY, boxSize, boxSize + nameHeight)
                if (isSelected) { drawSelectionOutline(sprBoxPortraitBig, boxX, boxY, boxSize, boxSize) }
                draw_sprite_stretched(sprBoxPortraitBig, 0, boxX, boxY, boxSize, boxSize)
                draw_sprite_stretched(item.sprite, 0, boxX + frameSize, boxY + frameSize, boxSize - frameSize * 2, boxSize - frameSize * 2)
                draw_set_color(isSelected ? c_yellow : c_white)
                drawUiText(boxX + boxSize / 2, boxY + boxSize + nameHeight * 0.6, item.label, nameHeight * 0.85, boxSize + portraitGap)
            }
        }
    })

    // инфо панель в бою
    variable_struct_set(global.modalBlocks, "lines", {
        draw: function(block, modalWindow, rect) {
            var scaleToGui = guiScale()
            var lineHeight = block.lineHeight * scaleToGui
            var textHeight = lineHeight * 0.72
            var textWidth = rect.width
            var previousFont = draw_get_font()

            var layout = []
            var contentHeight = 0
            for (var rowIndex = 0; rowIndex < array_length(block.rows); rowIndex++) {
                var row = block.rows[rowIndex]
                if (row[$ "gap"] ?? false) {
                    contentHeight += lineHeight * 0.5
                    continue
                }
                var entry = { row: row, y: contentHeight, height: lineHeight, fitted: undefined }
                if (row[$ "wrap"] ?? false) {
                    entry.fitted = fitWrappedText(row.text, textWidth, lineHeight * 2, textHeight)
                    draw_set_font(entry.fitted.font)
                    entry.height = string_height(entry.fitted.text) * entry.fitted.scale + 2 * scaleToGui
                    draw_set_font(previousFont)
                }
                array_push(layout, entry)
                contentHeight += entry.height
            }

            var maxScroll = max(0, contentHeight - rect.height)
            var scrollY = block[$ "scrollY"] ?? 0
            if (maxScroll > 0) {
                var mouseX = device_mouse_x_to_gui(0)
                var mouseY = device_mouse_y_to_gui(0)
                var hovered = pointInRect(mouseX, mouseY, rect.x, rect.y, rect.width, rect.height)
                if (hovered) {
                    if (mouse_wheel_down()) { scrollY += lineHeight * 2 }
                    if (mouse_wheel_up()) { scrollY -= lineHeight * 2 }
                }
                if (keyboard_check(vk_down) || keyboard_check(ord("S"))) { scrollY += lineHeight * 0.25 }
                if (keyboard_check(vk_up) || keyboard_check(ord("W"))) { scrollY -= lineHeight * 0.25 }
                if (mouse_check_button_pressed(mb_left)) {
                    block.dragLastY = hovered ? mouseY : undefined
                }
                if (mouse_check_button(mb_left) && block[$ "dragLastY"] != undefined) {
                    scrollY -= mouseY - block.dragLastY
                    block.dragLastY = mouseY
                }
            }
            scrollY = clamp(scrollY, 0, maxScroll)
            block.scrollY = scrollY

            var viewTop = rect.y
            var viewBottom = rect.y + rect.height
            for (var entryIndex = 0; entryIndex < array_length(layout); entryIndex++) {
                var entry = layout[entryIndex]
                var rowY = rect.y + entry.y - scrollY
                if (rowY < viewTop - 1 || rowY + entry.height > viewBottom + 1) { continue }
                var row = entry.row
                draw_set_color(row[$ "color"] ?? c_white)
                if (entry.fitted != undefined) {
                    draw_set_font(entry.fitted.font)
                    draw_text_transformed(floor(rect.x), floor(rowY), entry.fitted.text, entry.fitted.scale, entry.fitted.scale, 0)
                    draw_set_font(previousFont)
                    continue
                }
                var textX = rect.x
                var icon = row[$ "icon"] ?? noone
                if (icon != noone) {
                    draw_sprite_stretched(icon, 0, rect.x, rowY, textHeight, textHeight)
                    textX += textHeight + 4 * scaleToGui
                }
                drawUiText(textX, rowY, row.text, textHeight, rect.x + textWidth - textX)
            }

            draw_set_color(c_white)
        }
    })
}

function modalBlockGap(block) {
    var gap = block[$ "gap"]
    return (gap != undefined) ? gap * guiScale() : undefined
}

function modalSelectable(modalWindow, item, rectX, rectY, rectWidth, rectHeight) {
    if (!modalItemEnabled(item)) { return false }
    modalWindow.addItemRect(item, rectX, rectY, rectWidth, rectHeight)
    return (modalWindow[$ "focused"] ?? true) && modalWindow.cursor == item.index
}

function drawSelectionOutline(sprite, boxX, boxY, boxWidth, boxHeight, thicknessScale = 1) {
    drawStretchedOutline(sprite, boxX, boxY, boxWidth, boxHeight, c_yellow, max(2, round(guiScale() * thicknessScale)))
}

function drawPriceTag(rectX, rectY, rectWidth, rectHeight, value, params = {}) {
    var icon = params[$ "icon"] ?? CoinIcon
    var align = params[$ "align"] ?? fa_left
    var text = string(value)
    var iconScale = rectHeight / sprite_get_height(icon)
    var iconWidth = sprite_get_width(icon) * iconScale
    var gap = iconWidth * (params[$ "gapFraction"] ?? 0.3)
    var textScale = uiTextScale(text, rectHeight * (params[$ "textSize"] ?? 0.9), max(1, rectWidth - iconWidth - gap))
    var textWidth = string_width(text) * textScale
    var startX = modalAlignX({ x: rectX, width: rectWidth }, align, textWidth + gap + iconWidth)
    var centerY = rectY + rectHeight * 0.5
    draw_set_halign(fa_left)
    draw_set_valign(fa_middle)
    if (params[$ "shadow"] ?? false) {
        draw_set_color(c_black)
        draw_text_transformed(floor(startX + textScale), floor(centerY + textScale), text, textScale, textScale, 0)
    }
    draw_set_color(params[$ "color"] ?? c_white)
    draw_text_transformed(floor(startX), floor(centerY), text, textScale, textScale, 0)
    draw_sprite_stretched(icon, 0, startX + textWidth + gap, centerY - rectHeight * 0.5, iconWidth, rectHeight)
    draw_set_valign(fa_top)
    draw_set_color(c_white)
}

function modalBlock(kind, params) {
    params.kind = kind
    if (!variable_struct_exists(params, "height")) {
        params.height = "fill" 
    }
    if (!variable_struct_exists(params, "width")) { 
        params.width = "fill" 
    }
    return params
}

function modalAlignX(rect, align, contentWidth = 0) {
    if (align == fa_left) {
        return rect.x
    }
    if (align == fa_right) {
        return rect.x + rect.width - contentWidth
    }
    return rect.x + (rect.width - contentWidth) * 0.5
}

// Блоки UI элементов 

function ModalTitle(text, params = {}) {
    return modalBlock(
        "title",
        modalMerge({
            text: text,
            height: 0.2,
            size: 0.8,
            align: fa_center,
            color: c_white,
            outline: false
        },
        params)
    )
}

function ModalBox(children, params = {}) {
    return modalBlock("box", modalMerge({ children: children, sprite: sprDialogBig, inset: 10 }, params))
}

function ModalText(text, params = {}) {
    return modalBlock("text", modalMerge({
        text: text, align: fa_left, valign: fa_top, color: c_white, typewriter: false, maxLineHeight: 11 }, params))
}

function ModalSprite(sprite, params = {}) {
    return modalBlock("sprite", modalMerge({ sprite: sprite, frame: false, stretch: false }, params))
}

function ModalCard(card, params = {}) {
    return modalBlock("card", modalMerge({ card: card }, params))
}

function ModalButtons(items, params = {}) {
    return modalBlock("buttons", modalMerge({
        items: items,
        buttonWidth: 40,
        buttonHeight: 12,
        buttonWidthFraction: undefined,
        buttonHeightFraction: undefined,
        gap: 8,
        vertical: false,
        textSize: 0.55
    }, params))
}

function ModalOptions(items, params = {}) {
    return modalBlock("options", modalMerge({ items: items, minLines: 3, maxLineHeight: undefined }, params))
}

function ModalCardChoice(items, params = {}) {
    return modalBlock("cardRow", modalMerge({ items: items, heightShare: 0.5, reserveNote: true, tileHeadroom: false }, params))
}

// items: { card } или { title, icon, amount }, при amount > 0 рисуется +1, плюс onSelect
function ModalRewardChoice(items, params = {}) {
    return modalBlock("cardRow", modalMerge({ items: items, heightShare: 0.8, reserveNote: false, tileHeadroom: true }, params))
}

function ModalPrice(value, params = {}) {
    return modalBlock("price", modalMerge({ value: value, icon: CoinIcon, align: fa_center, textSize: 0.9, gapFraction: 0.3, shadow: false }, params))
}

function ModalSpacer(params = {}) {
    return modalBlock("spacer", params)
}

// Доля высоты карты над ней, которую занимает надпись +1 у плитки награды
function rewardTileHeadroom() {
    var bodyTop = sprite_get_bbox_top(sprSurvivalRewardCard)
    return bodyTop / (sprite_get_height(sprSurvivalRewardCard) - bodyTop)
}

// Плитка награды по шаблону: тело карты в cardX..cardHeight, значок +1 выступает над ним
function drawRewardTile(item, cardX, cardY, cardWidth, cardHeight, isSelected) {
    var tile = sprSurvivalRewardCard
    var bodyTop = sprite_get_bbox_top(tile)
    var unitX = cardWidth / sprite_get_width(tile)
    var unitY = cardHeight / (sprite_get_height(tile) - bodyTop)
    var spriteY = cardY - bodyTop * unitY
    var spriteHeight = sprite_get_height(tile) * unitY
    if (isSelected) {
        drawSelectionOutline(tile, cardX, spriteY, cardWidth, spriteHeight)
    }
    draw_sprite_stretched(tile, 0, cardX, spriteY, cardWidth, spriteHeight)

    var icon = item[$ "icon"] ?? noone
    var hasIcon = (icon != noone && sprite_exists(icon))
    var centerX = cardX + cardWidth / 2

    // подпись
    var title = item[$ "title"] ?? ""
    var fitted = fitWrappedText(title, cardWidth * 0.8, cardHeight * 0.3, REWARD_TILE_TEXT_LINE_HEIGHT * guiScale())
    if (fitted != undefined) {
        var previousFont = draw_get_font()
        draw_set_font(fitted.font)
        draw_set_halign(fa_center)
        draw_set_valign(fa_middle)
        draw_set_color(c_white)
        var titleY = cardY + cardHeight * (hasIcon ? 0.4 : 0.45)
        draw_text_transformed(floor(centerX), floor(titleY), fitted.text, fitted.scale, fitted.scale, 0)
        draw_set_font(previousFont)
    }

    // иконка, центрируем по видимой части спрайта
    if (hasIcon) {
        var iconCenterX = (sprite_get_bbox_left(icon) + sprite_get_bbox_right(icon) + 1) / 2 - sprite_get_xoffset(icon)
        var iconCenterY = (sprite_get_bbox_top(icon) + sprite_get_bbox_bottom(icon) + 1) / 2 - sprite_get_yoffset(icon)
        draw_sprite_ext(icon, 0,
            centerX - iconCenterX * unitX,
            cardY + cardHeight * 0.66 - iconCenterY * unitY,
            unitX, unitY, 0, c_white, 1)
    }

    // Любая прибавка показывается значком +1
    if ((item[$ "amount"] ?? 0) > 0) {
        draw_sprite_stretched(sprSurvivalPlusOne, 0, cardX, spriteY, cardWidth, spriteHeight)
    }
    draw_set_halign(fa_left)
    draw_set_valign(fa_top)
    draw_set_color(c_white)
}

function ModalPortraitChoice(items, params = {}) {
    return modalBlock("portraitChoice", modalMerge({ items: items }, params))
}

function ModalLines(rows, params = {}) {
    return modalBlock("lines", modalMerge({ rows: rows, lineHeight: 14 }, params))
}

function ModalRow(children, params = {}) {
    return modalBlock("row", modalMerge({ children: children, gap: undefined, justify: "start" }, params))
}

function ModalColumn(children, params = {}) {
    return modalBlock("column", modalMerge({ children: children, gap: undefined, justify: "start" }, params))
}

function ModalCustom(drawFn, params = {}) {
    return modalBlock("custom", modalMerge({ drawFn: drawFn }, params))
}