enum Panels { Collection, Deck }

enum SlotState { Empty, Locked, Filled }

// Индексы слотов что рисуются с паутиной
#macro EMPTY_WEB_SLOT_INDICES [6, 9, 11]
#macro DECK_PANEL_WIDTH_SHARE 0.45
#macro TAB_INACTIVE_SHADE make_color_rgb(150, 150, 150)
#macro SIDE_TAB_POINTER_SIZE 0.8
#macro CARD_DIMMED_TINT make_color_rgb(115, 115, 115)

// Конструктор слотов, который используется для отрисовки в дек билдере
function Slot(initialState, initialCard = undefined) constructor {
    state = initialState // SlotState.Empty | SlotState.Locked | SlotState.Filled
    card = initialCard
    ref = undefined
    selected = false
    count = 1 // сколько одинаковых карт в этом слоте
    dimmed = false // затемнить
    ownerIcon = noone // иконка-метка владельца (LanaIcon или VivIcon)
    addable = true // можно ли добавить эту карту в деку
    dragging = false // перетаскиваемая ли карта
    fixed = false
    isNew = false // новая карта
}

function slotAt(panel, guiX, guiY) {
    var slots = panel.slots
    for(var index = 0; index < array_length(slots); index++) {
        var slotRect = panel.getSlotRect(index)
        if (pointInRect(guiX, guiY, slotRect.sx, slotRect.sy, slotRect.sw, slotRect.sh)
            && pointInRect(guiX, guiY, panel.x, panel.y, panel.w, panel.h)) {
                return index
        }
    }
    return -1
}


// Попадание точки в прямоугольник
function pointInRect(pointX, pointY, rectX, rectY, rectWidth, rectHeight) {
    return (pointX >= rectX && pointX < rectX + rectWidth && pointY >= rectY && pointY < rectY + rectHeight)
}

// Конфигурация панели, которая отвечает за отрисовку в дек билдере
function Panel(config) constructor {
    x = config[$ "x"] ?? 0
    y = config[$ "y"] ?? 0
    w = config[$ "w"] ?? 200
    h = config[$ "h"] ?? 200

    bgSprite = config[$ "bgSprite"]
    slotSpriteEmpty = config[$ "slotSpriteEmpty"]
    slotSpriteLocked = config[$ "slotSpriteLocked"]
    slotSpriteEmptyWeb = config[$ "slotSpriteEmptyWeb"] // вместо пустого слота для слотов из webSlotIndices
    webSlotIndices = config[$ "webSlotIndices"] ?? [] // индексы слотов (с нуля), у которых пустой слот в паутине
    selectSprite = config[$ "selectSprite"]
    pointerSprite = config[$ "pointerSprite"]

    tabs = config[$ "tabs"] ?? []
    tabFonts = config[$ "tabFonts"] ?? undefined
    tabOffsetX = config[$ "tabOffsetX"] ?? 0 // отступ ряда вкладок слева
    activeTab = 0

    sideTabs = config[$ "sideTabs"] ?? []
    sideTabWidthFraction = config[$ "sideTabWidthFraction"] ?? 0.22
    sideTabW = config[$ "sideTabW"]
    sideTabOffsetX = config[$ "sideTabOffsetX"] ?? 0
    activeSideTab = 0
    onSideTabs = false

    cols = config[$ "cols"] ?? 4
    cardRatio = 2 / 3
    slots = config[$ "slots"] ?? []
    padding = config[$ "padding"] ?? 8
    cardGapFactor = config[$ "cardGapFactor"] ?? 0.5
    sideGapFactor = config[$ "sideGapFactor"]
    tabH = config[$ "tabH"] ?? 18
    tabGap = config[$ "tabGap"] ?? 2
    tabPadding = config[$ "tabPadding"] ?? 4

    onSlotClick = config[$ "onSlotClick"] ?? undefined
    onTabClick = config[$ "onTabClick"] ?? undefined
    onPanelSwitch = config[$ "onPanelSwitch"] ?? undefined
    onSideTabClick = config[$ "onSideTabClick"] ?? undefined

    // Кастомный рендер слота карт (для переиспользования)
    cardRenderer = config[$ "cardRenderer"] ?? undefined

    scrollY = 0 // пиксельный скролл сетки 
    scrollable = config[$ "scrollable"] ?? true
    totalRows = ceil(array_length(slots) / cols)

    cursorCol = 0
    cursorRow = 0
    selectedSlot = -1
    hoverSlot = -1 // слот под курсором мыши
    uiScale = 1 
    focused = false
    onTabRow = false
    justGainedFocus = false
    tag = ""
    clipSurface = -1

    // Шаг между строками карт (высота карты + вертикальный отступ)
    static rowPitch = function() {
        var layout = computeLayout()
        return layout.cardHeight + layout.gapY
    }

    // Максимальный пиксельный скролл
    static scrollMax = function() {
        var layout = computeLayout()
        var pitch = layout.cardHeight + layout.gapY
        var contentBottom = layout.gridY + (totalRows - 1) * pitch + layout.cardHeight
        var visibleBottom = y + h - padding
        return max(0, contentBottom - visibleBottom)
    }

    // Пересчёт строк для скролла
    static refreshScroll = function() {
        totalRows = ceil(array_length(slots) / cols)
        if (!scrollable) { 
            scrollY = 0
            return 
        }
        scrollY = clamp(scrollY, 0, scrollMax())
    }

    // Доскроллить так, чтобы строка row была видна целиком
    static scrollToRow = function(row) {
        if (!scrollable) { return }
        var layout = computeLayout()
        var pitch = layout.cardHeight + layout.gapY
        var rowTop = layout.gridY + row * pitch
        var rowBottom = rowTop + layout.cardHeight
        var visTop = layout.gridY
        var visBottom = y + h - padding
        if (rowTop - scrollY < visTop) { scrollY = rowTop - visTop }
        else if (rowBottom - scrollY > visBottom) { scrollY = rowBottom - visBottom }
        refreshScroll()
    }

    // Адаптивный лэайут
   static computeLayout = function() {
        var topPad = padding * 1.1 // место над первым рядом под значки количества и владельца
        var sideW = sideColumnWidth()
        var gridX = x + padding + sideW
        var gridY = y + topPad

        var gridW = w - padding * 2 - sideW
        var gridH = h - topPad - padding

        var ratio = 2 / 3
        var minGap = padding * cardGapFactor
        var sideGap = padding * (sideGapFactor ?? cardGapFactor)
        var gapY = 6 * uiScale

        // Размер карты
        var reservedW = minGap * (cols - 1) + sideGap * 2
        var cardWidth = (gridW - reservedW) / cols
        var cardHeight = cardWidth / ratio

        // Статичная панель 
        if (!scrollable) {
            var rowCount = max(1, ceil(array_length(slots) / cols))
            var neededH = rowCount * cardHeight + (rowCount - 1) * gapY
            if (neededH > gridH) {
                var scaleFactor = gridH / neededH
                cardHeight *= scaleFactor
                cardWidth *= scaleFactor
            }
        }

        // Горизонтальные промежутки
        var freeW = gridW - (cardWidth * cols)
        var gapX = (sideGapFactor == undefined) ? max(minGap, freeW / (cols + 1)) : minGap
        var sideX = (sideGapFactor == undefined) ? gapX : (freeW - gapX * (cols - 1)) / 2

        return {
            gridX : gridX,
            gridY : gridY,
            cardWidth: cardWidth,
            cardHeight : cardHeight,
            gapX : gapX,
            sideX : sideX,
            gapY : gapY
        }
    }
    
    static sideTabWidth = function() {
        return sideTabW ?? (w * sideTabWidthFraction - padding * 0.5)
    }

    static sideColumnWidth = function() {
        if (array_length(sideTabs) == 0) { return 0 }
        return sideTabWidth() + padding * 0.5 + sideTabOffsetX
    }

    static getSideTabRect = function(index) {
        var tabX = x + padding + sideTabOffsetX
        var tabW = sideTabWidth()
        var tabY = y + padding * 0.75 + index * (tabH + tabGap * 2)
        return { tx: tabX, ty: tabY, tw: tabW, th: tabH }
    }

    static selectSideTab = function(index) {
        activeSideTab = clamp(index, 0, max(0, array_length(sideTabs) - 1))
        if (onSideTabClick != undefined) { onSideTabClick(self, activeSideTab) }
    }

    // Данные о позиции и размере слота по индексу
    static getSlotRect = function(index) {
        var layout = computeLayout()
        var column = index mod cols
        var row = index div cols
        var slotX = layout.gridX + layout.sideX + column * (layout.cardWidth + layout.gapX)
        var slotY = layout.gridY + row * (layout.cardHeight + layout.gapY) - scrollY
        return { sx: slotX, sy: slotY, sw: layout.cardWidth, sh: layout.cardHeight }
    }

    static drawTabArt = function(tab, artX, artY, artW, artH, isActive) {
        var shade = isActive ? c_white : TAB_INACTIVE_SHADE
        var tint = tab[$ "tint"]
        if (tint == undefined) {
            var tabSubimage = min(isActive ? 1 : 0, sprite_get_number(tab.sprite) - 1)
            draw_sprite_stretched_ext(tab.sprite, tabSubimage, artX, artY, artW, artH, shade, 1)
            return
        }
        var fillColor = isActive ? tint : merge_color(tint, c_black, 1 - colour_get_value(TAB_INACTIVE_SHADE) / 255)
        draw_sprite_stretched_ext(TabFill, 0, artX, artY, artW, artH, fillColor, 1)
        draw_sprite_stretched_ext(TabBorder, 0, artX, artY, artW, artH, shade, 1)
    }

    static getTabWidths = function() {
        var tabsCount = array_length(tabs)
        var widths = array_create(tabsCount, 0)
        var total = 0
        var prevFont = draw_get_font()
        for (var tabIndex = 0; tabIndex < tabsCount; tabIndex++) {
            var tabSprite = tabs[tabIndex][$ "sprite"]
            var textScale = uiTextScale(tabs[tabIndex].name, tabH * 0.8, 1000000)
            var inset = (tabs[tabIndex][$ "textInset"] ?? 0) * tabH
            var textWidth = inset + string_width(tabs[tabIndex].name) * textScale + tabPadding
            var tabWidth
            if (tabSprite != undefined) {
                var buttonOffsetX = (tabs[tabIndex][$ "btnOffsetX"] ?? 0) * tabH
                var artWidth = buttonOffsetX + tabH * sprite_get_width(tabSprite) / sprite_get_height(tabSprite)
                tabWidth = max(artWidth, textWidth)
            } else {
                tabWidth = textWidth
            }
            widths[tabIndex] = tabWidth
            total += tabWidth
        }
        draw_set_font(prevFont)
        var avail = w - tabOffsetX - tabGap * max(0, tabsCount - 1)
        var scaleFactor = (total > avail && total > 0) ? avail / total : 1
        return { widths: widths, k: scaleFactor }
    }

    // Данные о позиции и размере таба по индексу
    static getTabRect = function(index) {
        var tabsCount = array_length(tabs)
        if (tabsCount == 0) { return { tx: x, ty: y - tabH, tw: 0, th: tabH } }
        var tabWidths = getTabWidths()
        var tabX = x + tabOffsetX
        for (var tabIndex = 0; tabIndex < index; tabIndex++) tabX += tabWidths.widths[tabIndex] * tabWidths.k + tabGap
        return { tx: tabX, ty: y - tabH, tw: tabWidths.widths[index] * tabWidths.k, th: tabH }
    }

    //// Фокус и выделение
    
    // выделить текущий слот
    static selectAtCursor = function() {
        var slotsInRow = array_length(slots) - cursorRow * cols
        if (slotsInRow <= 0) {
            cursorRow = max(0, totalRows - 1)
            slotsInRow = array_length(slots) - cursorRow * cols
        }
        cursorCol = clamp(cursorCol, 0, max(0, slotsInRow - 1))
        selectedSlot = cursorRow * cols + cursorCol
        scrollToRow(cursorRow) 
    }

    // вход в панель слева
    static enterFromLeft = function(row) { 
        focused = true
        onTabRow = false
        onSideTabs = false
        cursorCol = 0
        cursorRow = clamp(row, 0, max(0, totalRows - 1))
        selectAtCursor()
        justGainedFocus = true
    }

    // Вход в панель справа
    static enterFromRight = function(row) {
        focused = true
        onTabRow = false
        onSideTabs = false
        cursorCol = cols - 1
        cursorRow = clamp(row, 0, max(0, totalRows - 1))
        selectAtCursor()
        justGainedFocus = true
    }

    // Метод для обновления состояния панели в степе
    static step = function() {
        if (!focused) {
            return
        }
        stepKeyboard()
    }

    
    
    // Считывание и обновление данных с клавиатуры
    static stepKeyboard = function() {
        if (justGainedFocus) { 
            justGainedFocus = false
            return
        }

        var tabCount = array_length(tabs)

        // Когда выделены таьы
        if (onTabRow) {
            if (keyboard_check_pressed(vk_left) || keyboard_check_pressed(ord("A"))) {
                if (tabCount > 0) { 
                    activeTab = max(0, activeTab - 1)
                    if (onTabClick != undefined) { 
                        onTabClick(self, activeTab)
                    }
                }
            }
            if (keyboard_check_pressed(vk_right) || keyboard_check_pressed(ord("D"))) {
                if (tabCount > 0) { 
                    activeTab = min(tabCount - 1, activeTab + 1)
                    if (onTabClick != undefined) { 
                        onTabClick(self, activeTab)
                    }
                }
            }
            if (keyboard_check_pressed(vk_down)  || keyboard_check_pressed(ord("S")) ||
                keyboard_check_pressed(vk_enter) || keyboard_check_pressed(vk_space)) {
                onTabRow  = false
                // первая видимая строка при текущем скролле
                cursorRow = max(0, floor(scrollY / rowPitch()))
                selectAtCursor()
            }
            return;
        }

        if (onSideTabs) {
            if (keyboard_check_pressed(vk_up) || keyboard_check_pressed(ord("W"))) {
                selectSideTab(activeSideTab - 1)
            }
            if (keyboard_check_pressed(vk_down) || keyboard_check_pressed(ord("S"))) {
                selectSideTab(activeSideTab + 1)
            }
            if (keyboard_check_pressed(vk_right) || keyboard_check_pressed(ord("D")) ||
                keyboard_check_pressed(vk_enter) || keyboard_check_pressed(vk_space)) {
                onSideTabs = false
                cursorCol = 0
                selectAtCursor()
            }
            return
        }

        // Когда выделены карты
        var moveX = 0, moveY = 0, moved = false
        if (keyboard_check_pressed(vk_up) || keyboard_check_pressed(ord("W"))) { 
            moveY = -1
            moved = true
        }
        if (keyboard_check_pressed(vk_down) || keyboard_check_pressed(ord("S"))) { 
            moveY =  1
            moved = true
        }
        if (keyboard_check_pressed(vk_left) || keyboard_check_pressed(ord("A"))) {
            moveX = -1
            moved = true
        }
        if (keyboard_check_pressed(vk_right) || keyboard_check_pressed(ord("D"))) {
             moveX =  1
             moved = true
        }

        if (moved) {
            if (selectedSlot < 0) { 
                cursorCol = 0
                cursorRow = 0
                selectAtCursor() 
            }

            // Переход в режим табов
            if (moveY < 0 && cursorRow == 0 && tabCount > 0) {
                onTabRow = true
                return
            }

            var newCol = cursorCol + moveX
            var newRow = cursorRow + moveY

            if (newCol < 0) { 
                if (array_length(sideTabs) > 0) {
                    onSideTabs = true
                    return
                }
                if (onPanelSwitch != undefined) { 
                    onPanelSwitch(self, -1)
                }
                return
            }
            if (newCol >= cols) { 
                if (onPanelSwitch != undefined) { 
                    onPanelSwitch(self,  1)
                }
                return
            }

            newRow = clamp(newRow, 0, max(0, totalRows - 1))

            var slotsInRow = array_length(slots) - newRow * cols
            if (slotsInRow <= 0) { return }
            newCol = clamp(newCol, 0, slotsInRow - 1)

            cursorCol = newCol
            cursorRow = newRow
            selectedSlot = cursorRow * cols + cursorCol
            scrollToRow(cursorRow) // плавная докрутка к курсору
        }

        // Обработка ентера
        if (keyboard_check_pressed(vk_enter) || keyboard_check_pressed(vk_space)) {
            if (selectedSlot >= 0 && selectedSlot < array_length(slots)) {
                var slot = slots[selectedSlot]
                if (slot.state != SlotState.Locked && onSlotClick != undefined) { onSlotClick(self, selectedSlot) }
            }
        }

        // На всякий случай переключение табов горячими клавишами
        if (tabCount > 0) {
            if (keyboard_check_pressed(ord("Q"))) { 
                activeTab = max(0, activeTab - 1)     
                if (onTabClick != undefined) { 
                    onTabClick(self, activeTab)
                }
            }
            if (keyboard_check_pressed(ord("E"))) { 
                activeTab = min(tabCount - 1, activeTab + 1) 
                if (onTabClick != undefined) { 
                    onTabClick(self, activeTab)
                }
            }
        }
    }

    // Считывание и обработка мыши (наведение +
    // клик по табам/слотам). Возвращает true, если курсор над этой панелью
    static stepMouse = function() {
        if (instance_exists(oDragManager) 
            && (oDragManager.state == DragState.Dragging || oDragManager.state == DragState.Returning)) {
            return 
        }
        hoverSlot = -1
        // панель свёрстана прямо в координатах GUI (окна), поэтому мышь берём как есть
        var mouseX = device_mouse_x_to_gui(0)
        var mouseY = device_mouse_y_to_gui(0)

        // область панели вместе со строкой табов над ней
        var overhangLeft = (array_length(sideTabs) > 0) ? max(0, -(padding + sideTabOffsetX)) : 0
        if (!pointInRect(mouseX, mouseY, x - overhangLeft, y - tabH, w + overhangLeft, h + tabH)) { return false }

        // Прокрутка колесом
        if (scrollable) {
            var wheelStep = rowPitch() * 0.5
            if (mouse_wheel_down()) { scrollY = clamp(scrollY + wheelStep, 0, scrollMax()) }
            if (mouse_wheel_up()) { scrollY = clamp(scrollY - wheelStep, 0, scrollMax()) }
        }

        var clicked = mouse_check_button_pressed(mb_left)

        // Табы
        for (var tabIndex = 0; tabIndex < array_length(tabs); tabIndex++) {
            var tabRect = getTabRect(tabIndex)
            if (pointInRect(mouseX, mouseY, tabRect.tx, tabRect.ty, tabRect.tw, tabRect.th)) {
                if (clicked) {
                    if (instance_exists(oDeckBuilder)) { oDeckBuilder.focusPanel(self) }
                    onTabRow = true
                    activeTab = tabIndex
                    if (onTabClick != undefined) { onTabClick(self, tabIndex) }
                }
                return true
            }
        }
        // Боковые табы с наборами
        for (var sideIndex = 0; sideIndex < array_length(sideTabs); sideIndex++) {
            var sideRect = getSideTabRect(sideIndex)
            if (pointInRect(mouseX, mouseY, sideRect.tx, sideRect.ty, sideRect.tw, sideRect.th)) {
                if (clicked) {
                    if (instance_exists(oDeckBuilder)) { oDeckBuilder.focusPanel(self) }
                    onTabRow = false
                    onSideTabs = true
                    selectSideTab(sideIndex)
                }
                return true
            }
        }
        var slotClicked = instance_exists(oDragManager) ? oDragManager.didClick
                                                        : clicked
        // Видимость слотов
        for (var slotIndex = 0; slotIndex < array_length(slots); slotIndex++) {
            var slotRect = getSlotRect(slotIndex)
            if (pointInRect(mouseX, mouseY, slotRect.sx, slotRect.sy, slotRect.sw, slotRect.sh)
                && pointInRect(mouseX, mouseY, x, y, w, h)) {
                hoverSlot = slotIndex
                if (slotClicked) {
                    if (instance_exists(oDeckBuilder)) { oDeckBuilder.focusPanel(self) }
                    onTabRow = false
                    onSideTabs = false
                    cursorRow = slotIndex div cols
                    cursorCol = slotIndex mod cols
                    selectedSlot = slotIndex
                    var slot = slots[slotIndex]
                    if (slot.state != SlotState.Locked && onSlotClick != undefined) { onSlotClick(self, slotIndex) }
                }
                return true
            }
        }

        return true
    }

    // Метод отрисовки панели (нужно вызывать в Draw GUI)
    static draw = function() {
        var oldFont = draw_get_font()

        // Бэк
        if (bgSprite != undefined) { draw_sprite_stretched(bgSprite, 0, x, y, w, h) }

        // Клип сетки по прямоугольнику фона
        var clipInset = 4 * uiScale
        var clipX = x
        var clipY = y + clipInset
        var clipW = w
        var clipH = h - clipInset * 2
        clipSurface = guiClipBegin(clipSurface, clipX, clipY, clipW, clipH)

        // все слоты
        var first = 0
        var last  = array_length(slots)
        for (var slotIndex = first; slotIndex < last; slotIndex++) {
            var slot = slots[slotIndex]
            var slotRect = getSlotRect(slotIndex)
            switch (slot.state) {
                case SlotState.Locked:
                    if (slotSpriteLocked != undefined) {
                        draw_sprite_stretched(slotSpriteLocked, 
                            0, 
                            slotRect.sx, 
                            slotRect.sy, 
                            slotRect.sw, 
                            slotRect.sh)
                    }
                    break
                case SlotState.Empty:
                    var emptySprite = (slotSpriteEmptyWeb != undefined && array_contains(webSlotIndices, slotIndex)) ? slotSpriteEmptyWeb : slotSpriteEmpty
                    if (emptySprite != undefined) { 
                        draw_sprite_stretched(emptySprite, 
                            0, 
                            slotRect.sx,
                            slotRect.sy, 
                            slotRect.sw,
                            slotRect.sh)
                    }
                    break
                case SlotState.Filled:
                    if (cardRenderer != undefined) {
                        cardRenderer(slot, slotRect, selectedSlot == slotIndex)
                        break
                    }
                    if (slotSpriteEmpty != undefined) {
                        draw_sprite_stretched(slotSpriteEmpty,
                            0,
                            slotRect.sx,
                            slotRect.sy,
                            slotRect.sw,
                            slotRect.sh)
                    }
                    if (slot.card != undefined) {
                         var cardAlpha = slot.dragging ? 0.3 : 1
                         drawCard(slot.card,
                            slotRect.sx,
                            slotRect.sy,
                            slotRect.sw,
                            slotRect.sh,
                            selectedSlot == slotIndex,
                            cardAlpha,
                            slot.dimmed ? CARD_DIMMED_TINT : c_white)
                    }
                    if (!slot.dragging) {
                        drawSlotOverlays(slot, slotRect)
                        if (slot.isNew) { drawSlotNewMarker(slot.card, slotRect) }
                    }
                    break
            }
        }

        // Выделение
        if (selectedSlot >= first && selectedSlot < last) {
            var slotRect = getSlotRect(selectedSlot)
             
            if (pointerSprite != undefined && focused && !onTabRow && !onSideTabs) {
                var pointerX = slotRect.sx + slotRect.sw * 0.10
                var pointerY = slotRect.sy + (slotRect.sh) / 2
                draw_sprite_ext(pointerSprite, 0, pointerX, pointerY, uiScale, uiScale, 0, c_white, 1)
            }
        }

        // конец клипа сетки
        guiClipEnd(clipSurface, clipX, clipY)
        
        // Боковые табы категорий: у всех подписей один размер
        var sideLabels = []
        var sideLabelMaxW = infinity
        var sideLabelH = infinity
        for (var sideIndex = 0; sideIndex < array_length(sideTabs); sideIndex++) {
            var labelRect = getSideTabRect(sideIndex)
            array_push(sideLabels, sideTabs[sideIndex].name)
            sideLabelMaxW = min(sideLabelMaxW, labelRect.tw - tabPadding) // половина отступа с краёв, чтобы длинные подписи влезли крупным шрифтом
            sideLabelH = min(sideLabelH, labelRect.th * 0.8)
        }
        var sideLabelFit = uiTextFitCommon(sideLabels, sideLabelH, sideLabelMaxW)
        for (var sideIndex = 0; sideIndex < array_length(sideTabs); sideIndex++) {
            var sideTab = sideTabs[sideIndex]
            var sideRect = getSideTabRect(sideIndex)
            var sideActive = (sideIndex == activeSideTab)
            if (sideTab[$ "sprite"] != undefined) {
                drawTabArt(sideTab, sideRect.tx, sideRect.ty, sideRect.tw, sideRect.th, sideActive)
            }

            draw_set_font(sideLabelFit.font)
            draw_set_color(sideTab[$ "textColor"] ?? c_white)
            draw_set_halign(fa_center)
            draw_set_valign(fa_middle)
            var sideLabelScale = sideLabelFit.scale
            draw_text_transformed(sideRect.tx + sideRect.tw / 2, sideRect.ty + sideRect.th / 2,
                sideTab.name, sideLabelScale, sideLabelScale, 0)
            draw_set_halign(fa_left)
            draw_set_valign(fa_top)

            if (sideActive && focused && onSideTabs && pointerSprite != undefined) {
                var sidePointerScale = sideRect.th * SIDE_TAB_POINTER_SIZE / sprite_get_height(pointerSprite)
                draw_sprite_ext(pointerSprite, 0, sideRect.tx, sideRect.ty + sideRect.th / 2, sidePointerScale, sidePointerScale, 0, c_white, 1)
            }
        }

        // Табы
        for (var tabIndex = 0; tabIndex < array_length(tabs); tabIndex++) {
            var tab = tabs[tabIndex]
            var tabRow = getTabRect(tabIndex)
            var isActive = (tabIndex == activeTab)
            if (tab[$ "sprite"] != undefined) {
                // кнопка может быть сдвинута вправо
                var buttonOffsetX = (tab[$ "btnOffsetX"] ?? 0) * tabRow.th
                drawTabArt(tab, tabRow.tx + buttonOffsetX, tabRow.ty, tabRow.tw - buttonOffsetX, tabRow.th, isActive)

                // иконка поверх кнопки
                var tabIcon = tab[$ "icon"]
                if (tabIcon != undefined) {
                    var artScale = tabRow.th / sprite_get_height(tab.sprite)
                    var iconW = sprite_get_width(tabIcon) * artScale
                    var iconH = sprite_get_height(tabIcon) * artScale
                    var iconX = tabRow.tx + (tab[$ "iconOffsetX"] ?? 0) * tabRow.th
                    var iconY = tabRow.ty + (tabRow.th - iconH) * 0.5
                    draw_sprite_stretched_ext(tabIcon, 0, iconX, iconY, iconW, iconH, isActive ? c_white : TAB_INACTIVE_SHADE, 1)
                }
                draw_set_alpha(1.0)
            } else {
                draw_set_color(tab[$ "color"] ?? c_gray)
                draw_set_alpha(isActive ? 1.0 : 0.6)
                draw_rectangle(tabRow.tx, tabRow.ty, tabRow.tx + tabRow.tw - 1, tabRow.ty + tabRow.th - 1, false)
                draw_set_alpha(1.0)
            }

            // Подпись вкладки
            var labelInset = (tab[$ "textInset"] ?? 0) * tabRow.th
            draw_set_font(uiFont())
            draw_set_color(tab[$ "textColor"] ?? c_white)
            draw_set_valign(fa_middle)
            var labelMaxW = tabRow.tw - labelInset - tabPadding
            var labelScale = uiTextScale(tab.name, tabRow.th * 0.8, labelMaxW)
            if (labelInset > 0) {
                draw_set_halign(fa_left)
                draw_text_transformed(tabRow.tx + labelInset, tabRow.ty + tabRow.th / 2,
                    tab.name, labelScale, labelScale, 0)
            } else {
                draw_set_halign(fa_center)
                draw_text_transformed(tabRow.tx + tabRow.tw / 2, tabRow.ty + tabRow.th / 2,
                    tab.name, labelScale, labelScale, 0)
            }
            draw_set_halign(fa_left)
            draw_set_valign(fa_top)
        }

        draw_set_color(c_white)
        draw_set_font(oldFont)
    }
}

// Вкладка панели деки с именем и иконкой героя
function characterDeckTab(character) {
    switch (character) {
        case Characters.Viv:
            return { name: loc("deck.viv"), sprite: VivBtn, icon: VivIcon, iconOffsetX: 0, btnOffsetX: 0.5,
                     color: #44CC88, textInset: 1.3 }
        case Characters.Safar:
            return { name: loc("deck.safar"), sprite: LanaBtn, icon: characterIcon(character), iconOffsetX: 0, btnOffsetX: 0.5,
                     color: #3C91AE, textInset: 1.3 }
        case Characters.Fox:
            return { name: loc("deck.fox"), sprite: VivBtn, icon: characterIcon(character), iconOffsetX: 0, btnOffsetX: 0.5,
                     color: #D67E3C, textInset: 1.3 }
        default:
            return { name: loc("deck.lana"), sprite: LanaBtn, icon: LanaIcon, iconOffsetX: 0, btnOffsetX: 0.5,
                     color: #4488CC, textInset: 1.3 }
    }
}

// Панель деки героя: общий вид для декбилдера и выбора улучшения
function createDeckPanel(overrides = {}) {
    var config = {
        x: 0, y: 0, w: 0, h: 0,
        bgSprite: box3,
        slotSpriteEmpty: EmptyCard,
        slotSpriteEmptyWeb: EmptyCardWeb,
        webSlotIndices: EMPTY_WEB_SLOT_INDICES,
        slotSpriteLocked: LockedCard,
        selectSprite: sprCardSelected,
        pointerSprite: sPointer,
        tabFonts: UI_TAB_FONT_STACK,
        cols: 3
    }
    return new Panel(modalMerge(config, overrides))
}

// Высота вкладок: 44 px арта при окне шириной 1366, дальше скейлится пропорционально окну
function deckPanelTabHeight() {
    return 44 * (display_get_gui_width() / 1366)
}

// Отступы и размеры вкладок панелей декбилдера
function applyDeckPanelStyle(panel, uiScale) {
    panel.padding = 8 * uiScale
    panel.tabH = deckPanelTabHeight()
    panel.tabGap = 2 * uiScale
    panel.tabPadding = 4 * uiScale
    panel.uiScale = uiScale
    panel.cardGapFactor = 1
    panel.sideGapFactor = 0.3
}

// Отрисовка карты
function drawCard(card, cardX, cardY, cardW, cardH, isSelected = false, alpha = 1, tint = c_white) {
    if (card.cardBaseSpr == undefined) {
        return
    }
    drawCardFace(card, cardX + cardW * 0.5, cardY + cardH * 0.5, cardW, cardH, 0, 1, alpha, isSelected, tint)
}

// подпись NEW для новых карт для аркадного режима
function drawSlotNewMarker(card, rect) {
    var token = (card.energy >= 2) ? sprCostTwoEnergy : sprCostEnergy
    var scaleX = rect.sw / sprite_get_width(card.cardBaseSpr)
    var scaleY = rect.sh / sprite_get_height(card.cardBaseSpr)
    var tokenLeft = sprite_get_bbox_left(token) - sprite_get_xoffset(token)
    var tokenBottom = sprite_get_bbox_bottom(token) + 1 - sprite_get_yoffset(token) - CARD_COST_TOKEN_RAISE_PX
    var labelX = rect.sx + rect.sw / 2 + (tokenLeft + 4) * scaleX
    var labelY = rect.sy + rect.sh / 2 + (tokenBottom + 2) * scaleY
    var prevFont = draw_get_font()
    var prevHalign = draw_get_halign()
    var prevValign = draw_get_valign()
    draw_set_font(uiFont())
    draw_set_halign(fa_left)
    draw_set_valign(fa_top)
    draw_set_color(c_white)
    drawUiTextOutline(labelX, labelY, loc("deck.newBadge"), rect.sh * 0.16, c_black, 2)
    draw_set_halign(prevHalign)
    draw_set_valign(prevValign)
    draw_set_font(prevFont)
    draw_set_color(c_white)
}

// затемнение, иконка владельца и число копий
function drawSlotOverlays(slot, rect) {
    // иконка владельца 
    if (slot.ownerIcon != noone && sprite_exists(slot.ownerIcon)) {
        var iconHeight = rect.sh * 0.2
        var iconScale = iconHeight / sprite_get_height(slot.ownerIcon)
        var iconWidth = sprite_get_width(slot.ownerIcon) * iconScale
        var iconX = rect.sx + rect.sw * 0.95
        var iconY = rect.sy + rect.sh * 0.04 
        draw_sprite_ext(slot.ownerIcon, 0, iconX, iconY, iconScale, iconScale, 0, c_white, 1)
    }

    // число копий (показываем при count > 1) 
    if (slot.count > 1) {
        var badgeH = rect.sh * 0.2
        var badgeScale = badgeH / sprite_get_height(AmountBtn)
        var badgeW = sprite_get_width(AmountBtn) * badgeScale
        var badgeX = rect.sx + rect.sw * 0.05
        var badgeY = rect.sy + rect.sh * 0.04 
        draw_sprite_ext(AmountBtn, 0, badgeX, badgeY, badgeScale, badgeScale, 0, c_white, 1)

        var prevFont = draw_get_font()
        draw_set_font(uiFont())
        draw_set_halign(fa_center)
        draw_set_valign(fa_middle)
        draw_set_color(c_black)
        var countText = string(slot.count)
        var countTextScale = uiTextScale(countText, badgeH * 0.8, badgeW * 0.8)
        draw_text_transformed(badgeX, badgeY, countText, countTextScale, countTextScale, 0)
        draw_set_halign(fa_left)
        draw_set_valign(fa_top)
        draw_set_font(prevFont)
    }
}