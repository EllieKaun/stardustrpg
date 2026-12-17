#macro MODAL_RESULT_TEXT_LINE_HEIGHT 16
#macro DIALOG_NAVY #3F3F74
#macro DIALOG_PORTRAIT_SIZE 66
#macro DIALOG_PORTRAIT_INSET 15
#macro DIALOG_PORTRAIT_OVERHANG 33
#macro REWARD_TILE_TEXT_LINE_HEIGHT 16 // максимальная высота строки на плитке награды
#macro DIALOG_FRAME_PIXELS 4 // толщина рамки диалога (nine-slice)
#macro DIALOG_TEXT_BOTTOM_PADDING 9 // нижний отступ текста диалога, в нём живёт указатель

// общее содержимое диалогового окно с зголвком, звездами по углам, кнопками и тд
function modalPopupBlocks(title, bodyBlocks, buttons, heightFraction) {
    var edgeHeight = 0.08 / heightFraction
    var blocks = []
    if (title != "") { array_push(blocks, ModalTitle(title, { height: edgeHeight, size: 1, outline: true })) }
    array_push(blocks, ModalBox(bodyBlocks))
    if (array_length(buttons) > 0) { array_push(blocks, ModalButtons(buttons, { height: edgeHeight })) }
    return blocks
}

// настройки диалогового окна
function modalPopupOptions(heightFraction) {
    return {
        layout: ModalLayout.Center,
        widthFraction: 0.46,
        heightFraction: heightFraction,
        panelAspect: undefined,
        background: undefined,
        contentArea: undefined,
        padding: 0,
        blockGap: 0.02
    }
}

// диалоговое окно
function modalPopup(title, bodyBlocks, buttons, overrides = {}) {
    var heightFraction = overrides[$ "heightFraction"] ?? 0.5
    return modalSpec(
        modalMerge(
            modalMerge(modalPopupOptions(heightFraction), {
                tag: "popup",
                pages: [{ blocks: modalPopupBlocks(title, bodyBlocks, buttons, heightFraction) }]
            }),
            overrides
        )
    )
}

// диалоговое окно с кнопками подтвердения и отмены
function modalConfirm(title, text, buttons, overrides = {}) {
    var bodyBlocks = (text != "") ? [ModalText(text, { maxLineHeight: overrides[$ "textMaxLineHeight"] ?? 11 })] : []
    return modalPopup(title, bodyBlocks, buttons, modalMerge({ tag: "confirm" }, overrides))
}

// попап с диалогами персонажей или открытие сундука
function modalDialogPage(line) {
    var hasPortrait = (line.portrait != undefined && sprite_exists(line.portrait))
    var options = line[$ "options"]
    var textBlock = ModalText(line.text, { typewriter: true, maxLineHeight: 16 })
    var blocks = [textBlock]
    if (options != undefined) {
        textBlock.height = (line.text == "") ? 0 : 0.3
        var items = []
        for (var optionIndex = 0; optionIndex < array_length(options); optionIndex++) {
            array_push(items, { label: options[optionIndex].text, onSelect: options[optionIndex].onSelect })
        }
        array_push(blocks, ModalOptions(items, { minLines: 2, maxLineHeight: 20 }))
    }
    var page = { portrait: line.portrait, side: line.side, speaker: line.speaker, onEnter: line.onEnter }
    if (hasPortrait) {
        page.blocks = blocks
        return page
    }
    var heightFraction = 0.42
    modalMerge(page, modalPopupOptions(heightFraction))
    page.blocks = modalPopupBlocks(speakerDisplayName(line.speaker), blocks, [], heightFraction)
    return page
}

// расчет размера контента диалога
function modalDialogContentArea(modalWindow, panel) {
    var scaleToGui = guiScale()
    var portraitSpace = (DIALOG_PORTRAIT_INSET + DIALOG_PORTRAIT_SIZE + 5) * scaleToGui
    var paddingX = 10 * scaleToGui
    var paddingY = 5 * scaleToGui
    var bottomPadding = DIALOG_TEXT_BOTTOM_PADDING * scaleToGui // место под указатель следующей страницы
    var line = modalWindow.page()
    var onLeft = (line[$ "side"] != DialogSide.Right)
    return {
        x: panel.x + (onLeft ? portraitSpace : paddingX),
        y: panel.y + paddingY,
        width: panel.width - portraitSpace - paddingX,
        height: panel.height - paddingY - bottomPadding
    }
}

// бэк диалогового окна
function modalDialogBackground(modalWindow) {
    return (modalWindow.panel.width >= display_get_gui_width() * 0.99) ? sprBoxDialogBig : sprBoxBig
}

// рисование портрета для диалогов в попапе
function modalDrawDialogPortrait(modalWindow, panel) {
    var line = modalWindow.page()
    var portrait = line[$ "portrait"]
    if (portrait == undefined || !sprite_exists(portrait)) { return }
    var scaleToGui = guiScale()
    var boxSize = DIALOG_PORTRAIT_SIZE * scaleToGui
    var inset = DIALOG_PORTRAIT_INSET * scaleToGui
    var onLeft = (line[$ "side"] != DialogSide.Right)
    var boxX = floor(onLeft ? panel.x + inset : panel.x + panel.width - inset - boxSize)
    var boxY = floor(panel.y - DIALOG_PORTRAIT_OVERHANG * scaleToGui)
    draw_sprite_stretched(sprBoxPortraitBig, 0, boxX, boxY, boxSize, boxSize)
    var frameSize = ceil(boxSize / sprite_get_width(sprBoxPortraitBig))
    var innerSize = boxSize - frameSize * 2
    draw_sprite_stretched(portrait, 0, boxX + frameSize, boxY + frameSize, innerSize, innerSize)

    var area = modalDialogContentArea(modalWindow, panel)
    draw_set_color(c_white)
    draw_set_halign(onLeft ? fa_left : fa_right)
    draw_set_valign(fa_bottom)
    drawUiTextOutline(onLeft ? area.x : area.x + area.width, panel.y - scaleToGui * 2, 
                        speakerDisplayName(line[$ "speaker"]),
                        15 * scaleToGui, c_black,
                         max(2, round(scaleToGui * 0.75)), 
                         area.width)
    draw_set_halign(fa_left)
    draw_set_valign(fa_top)
}

// иконка переключения на следующую страницу
function modalDrawNextPointer(modalWindow, panel) {
    if (!modalWindow.fullyRevealed() || array_length(modalWindow.items) > 0) { return }
    if (modalWindow.option("advanceWhen") != undefined) { return }
    var scaleToGui = guiScale()
    var pointerScale = max(1, floor(scaleToGui * 0.5))
    var contentArea = modalWindow.option("contentArea")
    var right = panel.x + panel.width - scaleToGui * 12
    if (contentArea != undefined) {
        var area = contentArea(modalWindow, panel)
        right = area.x + area.width
    }
    // Указатель в нижнем отступе под текстом: низ спрайта у рамки, покачивается только вверх
    var pointerBottom = (sprite_get_bbox_bottom(sPointer) + 1 - sprite_get_yoffset(sPointer)) * pointerScale
    var bob = floor(pointerScale * (1 + sin(current_time / 200)))
    var pointerY = panel.y + panel.height - DIALOG_FRAME_PIXELS - scaleToGui * 0.5 - pointerBottom - bob
    draw_sprite_ext(sPointer, 0, right, pointerY, pointerScale, pointerScale, 0, c_white, 1)
}

// полное рисование разговора в диалоге
function modalDrawDialogOverlay(modalWindow, panel) {
    modalDrawDialogPortrait(modalWindow, panel)
    modalDrawNextPointer(modalWindow, panel)
}

// полная настройка диалога
function modalDialogSpec(pages, overrides) {
    return modalSpec(modalMerge({
        tag: "dialog",
        layout: ModalLayout.Bottom,
        widthFraction: 1,
        heightFraction: 0.267,
        background: modalDialogBackground,
        contentArea: modalDialogContentArea,
        navAxis: "vertical",
        pages: pages,
        drawOverPanel: modalDrawDialogOverlay,
        onOpen: function() { guiSyncCrisp() }
    }, overrides))
}

// конструтор диалога
function modalDialog(lines, onComplete = undefined) {
    var pages = []
    for (var lineIndex = 0; lineIndex < array_length(lines); lineIndex++) {
        array_push(pages, modalDialogPage(lines[lineIndex]))
    }
    return modalDialogSpec(pages, { onClose: onComplete })
}

// обучение с подсвеченной областью
function modalTutorial(steps, onComplete = undefined) {
    var pages = []
    for (var stepIndex = 0; stepIndex < array_length(steps); stepIndex++) {
        var tutorialStep = steps[stepIndex]
        var page = modalDialogPage(
            dialogLine(tutorialStep.speaker, tutorialStep[$ "portrait"] ?? noone, tutorialStep.text, tutorialStep[$ "onEnter"])
        )
        if (variable_struct_exists(tutorialStep, "getRect")) {
             page.spotlight = tutorialStep.getRect
             page.layout = ModalLayout.Avoiding // окно без портрета по умолчанию встаёт в центр и закрывает подсветку
        }
        if (variable_struct_exists(tutorialStep, "advanceWhen")) {
            page.advanceWhen = tutorialStep.advanceWhen
        }
        array_push(pages, page)
    }
    return modalDialogSpec(pages, {
        tag: "tutorial",
        layout: ModalLayout.Avoiding,
        dim: 0.55,
        onClose: onComplete
    })
}

// новая карта
function modalNewCard(card, title = loc("ui.newCard")) {
    return modalPopup(title, [ModalCard(card)], [], {
        tag: "newCard",
        heightFraction: 0.78,
        panelAspect: 0.85,
        inputGuard: 2
    })
}

// инфо о враге
function modalEnemyInfoRows(target) {
    var rows = [
        { text: loc("battle.hp") + string(target.hp) + "/" + string(target.maxHp) },
        { text: loc("battle.mp") + string(target.mana) + "/" + string(target.maxMana) }
    ]
    if (variable_instance_exists(target, "bonusHp") && target.bonusHp > 0) {
        array_push(rows, { text: loc("battle.bonusHp") + string(target.bonusHp), icon: OverhealthIcon })
    }
    if (variable_instance_exists(target, "kind") && array_length(target.weaknesses) > 0) {
        array_push(rows, { gap: true }, { text: loc("battle.weakness") })
        for (var weaknessIndex = 0; weaknessIndex < array_length(target.weaknesses); weaknessIndex++) {
            var weakness = target.weaknesses[weaknessIndex]
            if (weaknessIsDiscovered(target.kind, weakness)) {
                array_push(rows, { text: weaknessLabel(weakness), icon: weaknessIcon(weakness) })
            } else {
                array_push(rows, { text: loc("weakness.Unknown") })
            }
        }
    }
    array_push(rows, { gap: true }, { text: loc("battle.statuses") })
    var targetEffects = target.effects
    if (array_length(targetEffects) == 0) { array_push(rows, { text: loc("ui.none") }) }
    for (var effectIndex = 0; effectIndex < array_length(targetEffects); effectIndex++) {
        var targetEffect = targetEffects[effectIndex]
        var nameText = effectDisplayName(targetEffect)
        if (variable_struct_exists(targetEffect, "duration")) {
            nameText += " (" + loc("status.turnsPre") + string(targetEffect.duration) + loc("status.turnsPost") + ")"
        }
        array_push(rows, { text: nameText, icon: effectIcon(targetEffect) })
        var descText = effectDescription(targetEffect)
        if (descText != "") { 
            array_push(rows, { text: descText, wrap: true }) 
        }
    }
    return rows
}

function modalEnemyInfo(target, onClose) {
    var targetName = unitDisplayName(target.name)
    if (variable_instance_exists(target, "isIgnited") && target.isIgnited) { targetName = loc("unit.ignitePrefix") + targetName }
    return modalPopup(
        targetName,
        [ModalLines(modalEnemyInfoRows(target))],
        [{ label: loc("ui.close"), onSelect: onClose, cancel: true }],
        { tag: "enemyInfo", heightFraction: 0.72, canCancel: true, onCancel: onClose }
    )
}

// выбор карты при победе
// Выбор из наград-плиток (аркада): заголовок победы и ряд карточек
function modalRewardChoice(subtitle, items) {
    return modalSpec({
        tag: "rewardChoice",
        layout: ModalLayout.Center,
        widthFraction: 1,
        heightFraction: 0.96,
        padding: 0,
        blockGap: 0.02,
        dim: 0.8,
        pages: [{ blocks: [
            ModalTitle(loc("ui.victory"), { height: 0.13, size: 1, outline: true }),
            ModalTitle(subtitle, { height: 0.05, color: c_white, outline: false }),
            ModalRewardChoice(items, { height: 0.75 })
        ] }]
    })
}

//// Выбор карты для улучшения

function modalCardUpgrade(character, onPick) {
    var slots = buildDeckSlots(character, deckOf(character).unlocked)
    var firstSlot = 0
    var found = false
    for (var slotIndex = 0; slotIndex < array_length(slots); slotIndex++) {
        var slot = slots[slotIndex]
        slot.addable = (slot.state == SlotState.Filled) && !slot.fixed && cardRefCanUpgrade(slot.ref)
        slot.dimmed = !slot.addable
        if (slot.addable && !found) {
            firstSlot = slotIndex
            found = true
        }
    }
    var panel = createDeckPanel({ tabs: [characterDeckTab(character)], slots: slots })
    var upgrade = {
        panel: panel,
        onPick: onPick,
        button: undefined,
        buttonHovered: false
    }
    cardUpgradeLayout(upgrade)
    panel.focused = true
    panel.cursorRow = firstSlot div panel.cols
    panel.cursorCol = firstSlot mod panel.cols
    panel.selectAtCursor()

    return modalSpec({
        tag: "cardUpgrade",
        layout: ModalLayout.FullScreen,
        padding: 0,
        dim: 0.8,
        inputGuard: 2,
        upgrade: upgrade,
        stepInput: cardUpgradeStep,
        onClose: function(modalWindow) {
            var closedPanel = modalWindow.spec.upgrade.panel
            if (surface_exists(closedPanel.clipSurface)) { surface_free(closedPanel.clipSurface) }
            closedPanel.clipSurface = -1
        },
        pages: [{ blocks: [ModalCustom(cardUpgradeDraw)] }]
    })
}

function cardUpgradeLayout(upgrade) {
    var uiScale = guiScale()
    var guiWidth = display_get_gui_width()
    var guiHeight = display_get_gui_height()
    var margin = 8 * uiScale
    var buttonHeight = guiHeight * 0.09
    var panel = upgrade.panel
    applyDeckPanelStyle(panel, uiScale)
    panel.w = (guiWidth - margin * 2) * DECK_PANEL_WIDTH_SHARE
    panel.x = floor((guiWidth - panel.w) / 2)
    panel.y = margin + panel.tabH
    panel.h = guiHeight - panel.y - buttonHeight - margin * 2
    panel.refreshScroll()

    var buttonWidth = min(panel.w * 0.6, guiWidth * 0.26)
    upgrade.button = {
        x: floor(panel.x + (panel.w - buttonWidth) / 2),
        y: floor(panel.y + panel.h + margin),
        width: buttonWidth,
        height: buttonHeight
    }
}

function cardUpgradeCanConfirm(upgrade) {
    var panel = upgrade.panel
    if (panel.selectedSlot < 0 || panel.selectedSlot >= array_length(panel.slots)) { return false }
    return panel.slots[panel.selectedSlot].addable
}

function cardUpgradeStep(modalWindow, input) {
    var upgrade = modalWindow.spec.upgrade
    var panel = upgrade.panel
    cardUpgradeLayout(upgrade)

    // клик по карте только выбирает её, улучшение подтверждается кнопкой или Enter
    panel.stepMouse()
    panel.step()
    panel.onTabRow = false // вкладка здесь одна, переходить на неё незачем

    var button = upgrade.button
    upgrade.buttonHovered = pointInRect(input.guiX, input.guiY, button.x, button.y, button.width, button.height)
    var confirmed = input.confirm || (input.clicked && upgrade.buttonHovered)
    if (!confirmed || !cardUpgradeCanConfirm(upgrade)) { return }

    modalWindow.close()
    upgrade.onPick(panel.selectedSlot)
}

function cardUpgradeDraw(modalWindow, rect) {
    var upgrade = modalWindow.spec.upgrade
    cardUpgradeLayout(upgrade)
    upgrade.panel.draw()

    var outline = max(2, round(guiScale() * 0.5))
    var button = upgrade.button
    var enabled = cardUpgradeCanConfirm(upgrade)
    if (enabled) {
        drawStretchedOutline(sprDialogConfirm, button.x, button.y, button.width, button.height, upgrade.buttonHovered ? c_white : c_yellow, outline)
    }
    draw_sprite_stretched_ext(sprDialogConfirm, 0, button.x, button.y, button.width, button.height, c_white, enabled ? 1 : 0.5)
    draw_set_halign(fa_center)
    draw_set_valign(fa_middle)
    draw_set_color(enabled ? c_white : c_gray)
    drawUiText(button.x + button.width / 2, button.y + button.height / 2, loc("upgrade.confirm"), button.height * 0.55, button.width * 0.85)
}

function modalCardChoice(cards, onPick, onEmpty) {
    if (array_length(cards) == 0) {
        return modalPopup(loc("ui.victory"), [ModalText(loc("ui.noRewards"), { maxLineHeight: MODAL_RESULT_TEXT_LINE_HEIGHT })], [], { tag: "cardChoice", onClose: onEmpty })
    }
    var items = []
    for (var cardIndex = 0; cardIndex < array_length(cards); cardIndex++) {
        var card = cards[cardIndex]
        var owned = variable_struct_exists(card, "cardRef")
            && getOwnedCount(card.cardRef.id, card.cardRef.rarity) > 0
        array_push(items, {
            card: card,
            note: owned ? loc("reward.alreadyOwned") : undefined,
            onSelect: method({ card: card, onPick: onPick }, function() { onPick(card) })
        })
    }
    return modalSpec({
        tag: "cardChoice",
        layout: ModalLayout.Center,
        widthFraction: 1,
        heightFraction: 0.96,
        padding: 0,
        blockGap: 0.02,
        dim: 0.8,
        pages: [{ blocks: [
            ModalTitle(loc("ui.victory"), { height: 0.13, size: 1, outline: true }),
            ModalTitle(loc("ui.chooseReward"), { height: 0.05, color: c_white, outline: false }),
            ModalCardChoice(items, { height: 0.75 })
        ] }]
    })
}
