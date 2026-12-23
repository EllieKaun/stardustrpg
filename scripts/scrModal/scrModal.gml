#macro MODAL_DEPTH -15000

enum ModalLayout { Center, Bottom, Avoiding, FullScreen }

function modalMerge(target, source) {
    var names = variable_struct_get_names(source)
    for (var nameIndex = 0; nameIndex < array_length(names); nameIndex++) {
        target[$ names[nameIndex]] = source[$ names[nameIndex]]
    }
    return target
}

function modalSpec(overrides = {}) {
    var spec = {
        tag: "",
        layout: ModalLayout.Center,
        widthFraction: 0.5,
        heightFraction: 0.34,
        panelAspect: undefined,
        padding: 0.12,
        paddingXScale: 1,
        blockGap: 0.03,
        dim: 0.6,
        background: undefined,
        contentArea: undefined,
        initialCursor: 0,
        spotlight: undefined,
        navAxis: "horizontal",
        charsPerStep: 0.8,
        inputGuard: 1,
        canCancel: false,
        pages: [],
        drawUnderPanel: undefined,
        drawOverPanel: undefined, 
        advanceWhen: undefined,
        stepInput: undefined, // свой обработчик ввода вместо курсора по items
        onOpen: undefined,
        onClose: undefined,
        onCancel: undefined
    }
    return modalMerge(spec, overrides)
}

function modalEnsureBlocks() {
    if (!variable_global_exists("modalBlocks")) { modalBlockInit() }
}

function modalOpen(spec, overrides = undefined) {
    modalEnsureBlocks()
    if (overrides != undefined) { modalMerge(spec, overrides) }
    if (!instance_exists(oModal)) { instance_create_depth(0, 0, MODAL_DEPTH, oModal) }
    var modalWindow = new ModalWindow(spec)
    with (oModal) {
        pushWindow(modalWindow)
    }
    return modalWindow
}

function modalIsOpen(tag = undefined) {
    if (!instance_exists(oModal)) { return false }
    return oModal.hasWindow(tag)
}

// Окно открыто или только что закрыто и ещё не вернуло global.uiModal
function modalHoldsInput() {
    if (!instance_exists(oModal)) { return false }
    return array_length(oModal.windows) > 0 || oModal.releasePending
}

function modalClose(tag = undefined) {
    if (!instance_exists(oModal)) { return }
    with (oModal) {
        for (var windowIndex = 0; windowIndex < array_length(windows); windowIndex++) {
            if (tag == undefined || windows[windowIndex].spec.tag == tag) { 
                windows[windowIndex].close() 
            }
        }
    }
}

function ModalWindow(spec) constructor {
    self.spec = spec 
    if (array_length(self.spec.pages) == 0) {
        self.spec.pages = [ { blocks: [] } ]
    }
    self.pageIndex = 0
    self.charProgress = 0
    self.cursor = 0 
    self.items = []
    self.itemRects = []
    self.inputGuard = spec.inputGuard
    self.closed = false
    self.focused = true
    self.age = 0
    self.panel = { x: 0, y: 0, width: 0, height: 0 }

    self.page = function() {
        return self.spec.pages[self.pageIndex]
    }

    self.option = function(name) {
        var current = self.page()
        return variable_struct_exists(current, name) ? current[$ name] : self.spec[$ name]
    }

    self.enterPage = function(index) {
        self.pageIndex = index
        self.charProgress = 0
        self.cursor = self.option("initialCursor")
        self.itemRects = []
        var current = self.page()
        self.items = modalCollectItems(current.blocks, [])
        self.ensureCursorEnabled()
        var onEnter = current[$ "onEnter"]
        if (onEnter != undefined) { onEnter(self) }
    }

    self.revealLength = function() {
        return modalRevealLength(self.page().blocks)
    }

    self.fullyRevealed = function() {
        return floor(self.charProgress) >= self.revealLength() 
    }

    self.revealAll = function() {
        self.charProgress = self.revealLength()
    }

    self.next = function() {
        if (self.pageIndex + 1 >= array_length(self.spec.pages)) {
            self.close()
            return
        }
        self.enterPage(self.pageIndex + 1)
    }

    self.close = function() {
        if (self.closed) { return }
        self.closed = true
        if (self.spec.onClose != undefined) {
            self.spec.onClose(self)
        }
    }

    self.cancel = function() {
        self.close()
        if (self.spec.onCancel != undefined) {
            self.spec.onCancel(self)
        }
    }

    self.itemEnabled = function(itemIndex) {
        return itemIndex >= 0 && itemIndex < array_length(self.items) && modalItemEnabled(self.items[itemIndex])
    }

    self.ensureCursorEnabled = function() {
        if (self.itemEnabled(self.cursor)) { return }
        for (var itemIndex = 0; itemIndex < array_length(self.items); itemIndex++) {
            if (self.itemEnabled(itemIndex)) {
                self.cursor = itemIndex
                return
            }
        }
    }

    self.select = function(itemIndex) {
        if (!self.itemEnabled(itemIndex)) { return }
        var item = self.items[itemIndex]
        if (item[$ "closes"] ?? true) { self.close() }
        if (item[$ "onSelect"] != undefined) { item.onSelect(self, item) }
    }

    self.addItemRect = function(item, rectX, rectY, rectWidth, rectHeight) {
        array_push(self.itemRects, 
                    { x: rectX, y: rectY, width: rectWidth, height: rectHeight, index: item.index })
    }

    self.step = function(input) {
        if(self.closed) { return }
        self.age++
        if (!self.fullyRevealed()) {
            self.charProgress += self.option("charsPerStep") 
        }
        if (self.inputGuard > 0) {
            self.inputGuard--
            return 
        }
        if (input.cancel && self.option("canCancel")) {
            self.cancel()
            return
        }
        var stepInput = self.option("stepInput")
        if (stepInput != undefined) {
            stepInput(self, input)
            return
        }
        var advanceWhen = self.option("advanceWhen")
        if (advanceWhen != undefined) {
            if (advanceWhen(self)) {
                self.next()
            }
            return 
        }
        if (!self.fullyRevealed()) {
            if (input.confirm || input.clicked) {
                self.revealAll()
                return 
            }
        }
        if (array_length(self.items) == 0) {
            if (input.confirm || input.clicked) { 
                self.next() 
            }
            return
        }
        self.stepCursor(input)
    }

    self.moveCursorLinear = function(step) {
        var count = array_length(self.items)
        var next = self.cursor
        repeat (count) {
            next = (next + step + count) mod count
            if (self.itemEnabled(next)) {
                self.cursor = next
                return
            }
        }
    }

    self.stepCursor = function(input) {
        self.ensureCursorEnabled()
        var navAxis = self.option("navAxis")
        if (navAxis == "grid") {
            var directionX = input.right - input.left
            var directionY = input.down - input.up
            if (directionX != 0 || directionY != 0) {
                self.cursor = modalNearestItem(self.itemRects, self.cursor, sign(directionX), (directionX != 0) ? 0 : sign(directionY))
            }
        } else {
            var vertical = (navAxis == "vertical")
            if (vertical ? input.up : input.left) { self.moveCursorLinear(-1) }
            if (vertical ? input.down : input.right) { self.moveCursorLinear(1) }
        }
        var confirm = input.confirm
        for (var rectIndex = 0; rectIndex < array_length(self.itemRects); rectIndex++) {
            var itemRect = self.itemRects[rectIndex]
            if (pointInRect(input.guiX, input.guiY, itemRect.x, itemRect.y, itemRect.width, itemRect.height)) {
                if (input.moved || input.clicked) {
                    self.cursor = itemRect.index
                }
                if (input.clicked) {
                    confirm = true
                }
                break
            }
        }
        if (confirm) {
            self.select(self.cursor)
        }
    }

    self.draw = function () {
        var spotlight = self.option("spotlight")
        var focusRect = (spotlight != undefined) ? spotlight() : undefined
        if (focusRect != undefined) {
            drawTutorialSpotlight(focusRect)
        } else if (self.option("dim") > 0) {
            drawScreenDim(self.option("dim"))
        }

        self.panel = modalPanelRect(self, focusRect)
        var drawUnder = self.option("drawUnderPanel")
        if (drawUnder != undefined) {
            drawUnder(self, self.panel)
        }
        var background = self.option("background")
        if (is_callable(background)) { background = background(self) }
        if (background != undefined) {
            draw_sprite_stretched(background, 0, self.panel.x, self.panel.y, self.panel.width, self.panel.height)
        }

        var paddingY = self.panel.height * self.option("padding")
        var paddingX = paddingY * self.option("paddingXScale")
        var contentArea = self.option("contentArea")
        var area = (contentArea != undefined) ? contentArea(self, self.panel) : {
            x: self.panel.x + paddingX,
            y: self.panel.y + paddingY,
            width: self.panel.width - paddingX * 2,
            height: self.panel.height - paddingY * 2
        }
        self.itemRects = []
        modalLayoutBlocks(self, self.page().blocks, area, false)

        var drawOver = self.option("drawOverPanel")
        if (drawOver != undefined) { drawOver(self, self.panel) }
        draw_set_halign(fa_left)
        draw_set_valign(fa_top)
        draw_set_color(c_white)
        draw_set_alpha(1)
    }
}

function modalPanelRect(modalWindow, avoidRect) {
    var screenWidth = display_get_gui_width() 
    var screenHeight = display_get_gui_height()
    var panelWidth = screenWidth * modalWindow.option("widthFraction")
    var panelHeight = screenHeight * modalWindow.option("heightFraction")
    var panelAspect = modalWindow.option("panelAspect")
    if (panelAspect != undefined) { panelWidth = panelHeight * panelAspect }
    switch (modalWindow.option("layout")) {
        case ModalLayout.Bottom:
            return { x: (screenWidth - panelWidth) * 0.5, 
            y: screenHeight - panelHeight - round(screenWidth * 0.02), 
            width: panelWidth, 
            height: panelHeight }
        case ModalLayout.Avoiding:
            return modalPanelAvoiding(panelWidth, panelHeight, avoidRect, guiScale() * DIALOG_PORTRAIT_OVERHANG)
        case ModalLayout.FullScreen:
            return { x: 0,
            y: 0, 
            width: screenWidth, 
            height: screenHeight }
        default:
            return { x: (screenWidth - panelWidth) * 0.5, 
            y: (screenHeight - panelHeight) * 0.5, 
            width: panelWidth, 
            height: panelHeight }
    }
}

function modalRectsOverlapY(panel, rect, overhang) {
    return (panel.y - overhang < rect.y + rect.height) && (panel.y + panel.height > rect.y)
}

function modalPanelAvoiding(panelWidth, panelHeight, avoidRect, overhang) {
    var screenWidth = display_get_gui_width()
    var screenHeight = display_get_gui_height()
    var margin = (screenWidth - panelWidth) * 0.5
    var panel = { x: margin, y: screenHeight - panelHeight - round(screenWidth * 0.02), width: panelWidth, height: panelHeight }
    if (avoidRect == undefined || !modalRectsOverlapY(panel, avoidRect, overhang)) {
        return panel
    }
    panel.y = overhang + screenHeight * 0.03
    if (!modalRectsOverlapY(panel, avoidRect, overhang)) { return panel }
    var gapLeft = avoidRect.x
    var gapRight = screenWidth - (avoidRect.x + avoidRect.width)
    var onRight = (gapRight >= gapLeft)
    var sideGap = onRight ? gapRight : gapLeft
    var sidePadding = screenWidth * 0.03
    panel.height = max(panelHeight, screenHeight * 0.32)
    panel.y = (screenHeight - panel.height) * 0.5
    panel.width = clamp(sideGap - sidePadding * 2, screenWidth * 0.22, screenWidth * 0.46)
    panel.x = onRight ? (avoidRect.x + avoidRect.width) + (sideGap - panel.width) * 0.5 : (sideGap - panel.width) * 0.5
    return panel
}

function modalBlockLength(size, total, cross, fillSize) {
    if (is_string(size)) {
        return (size == "square") ? cross : fillSize
    }
    if (is_struct(size)) {
        return size.pixels * guiScale()
    }
    return total * size
}

function modalLayoutBlocks(modalWindow, blocks, area, horizontal, gap = undefined, justify = "start") {
    var count = array_length(blocks)
    if (count == 0) { return }
    var total = horizontal ? area.width : area.height
    var cross = horizontal ? area.height : area.width
    gap = gap ?? (modalWindow.panel.height * modalWindow.option("blockGap"))
    var fixedSize = 0
    var fillCount = 0
    for (var blockIndex = 0; blockIndex < count; blockIndex++) {
        var size = horizontal ? blocks[blockIndex].width : blocks[blockIndex].height
        if (is_string(size) && size == "fill") {
            fillCount++
        } else {
            fixedSize += modalBlockLength(size, total, cross, 0)
        }
    }
    var fillSize = max(0, (total - fixedSize - gap * (count - 1)) / max(1, fillCount))
    var offset = 0
    if (fillCount == 0) {
        var spare = max(0, total - fixedSize - gap * (count - 1))
        if (justify == "center") { offset = spare * 0.5 }
        if (justify == "end") { offset = spare }
    }
    for (var blockIndex = 0; blockIndex < count; blockIndex++) {
        var block = blocks[blockIndex]
        var length = modalBlockLength(horizontal ? block.width : block.height, total, cross, fillSize)
        var rect = horizontal ? { x: area.x + offset, y: area.y, width: length, height: area.height }
                    : { x: area.x, y: area.y + offset, width: area.width, height: length }
        modalDrawBlock(modalWindow, block, rect)
        offset += length + gap
    }
}

function modalDrawBlock(modalWindow, block, rect) {
    var handler = global.modalBlocks[$ block.kind]
    if (handler == undefined) {
        show_debug_message("Модальное окно - неизвестный блок " + string(block.kind))
        return
    }
    handler.draw(block, modalWindow, rect)
    draw_set_halign(fa_left)
    draw_set_valign(fa_top)
    draw_set_color(c_white)
    draw_set_alpha(1)
}

function modalCollectItems(blocks, items) {
    for (var blockIndex = 0; blockIndex < array_length(blocks); blockIndex++) {
        var block = blocks[blockIndex]
        if (variable_struct_exists(block, "children")) {
            modalCollectItems(block.children, items)
        }
        if (variable_struct_exists(block, "items")) {
            for (var itemIndex = 0; itemIndex < array_length(block.items); itemIndex++) {
                var item = block.items[itemIndex]
                item.index = array_length(items)
                array_push(items, item)
            }
        }
    }
    return items
}

function modalRevealLength(blocks) {
    var longest = 0
    for (var blockIndex = 0; blockIndex < array_length(blocks); blockIndex++) {
        var block = blocks[blockIndex]
        if (variable_struct_exists(block, "children")) {
            longest = max(longest, modalRevealLength(block.children))
        }
        if (block.kind == "text" && block.typewriter) {
            longest = max(longest, block[$ "revealLength"] ?? string_length(block.text))
        }
    }
    return longest
}
function modalItemEnabled(item) {
    return uiValue(item[$ "enabled"] ?? true)
}

function uiValue(value) {
    return is_method(value) ? value() : value
}

function modalNearestItem(itemRects, fromIndex, directionX, directionY) {
    var from = undefined
    for (var rectIndex = 0; rectIndex < array_length(itemRects); rectIndex++) {
        if (itemRects[rectIndex].index == fromIndex) {
            from = itemRects[rectIndex]
            break
        }
    }
    if (from == undefined) { return fromIndex }
    var fromX = from.x + from.width * 0.5
    var fromY = from.y + from.height * 0.5
    var best = fromIndex
    var bestScore = infinity
    for (var rectIndex = 0; rectIndex < array_length(itemRects); rectIndex++) {
        var candidate = itemRects[rectIndex]
        if (candidate.index == fromIndex) { continue }
        var deltaX = candidate.x + candidate.width * 0.5 - fromX
        var deltaY = candidate.y + candidate.height * 0.5 - fromY
        var along = deltaX * directionX + deltaY * directionY
        if (along <= 0) { continue }
        var across = abs(deltaX * directionY) + abs(deltaY * directionX)
        var scoreLocal = along + across * 2
        if (scoreLocal < bestScore) {
            bestScore = scoreLocal
            best = candidate.index
        }
    }
    return best
}

function uiReadInput(state) {
    var guiX = device_mouse_x_to_gui(0)
    var guiY = device_mouse_y_to_gui(0)
    var moved = (guiX != state.lastX || guiY != state.lastY)
    state.lastX = guiX
    state.lastY = guiY
    return {
        guiX: guiX,
        guiY: guiY,
        moved: moved,
        clicked: mouse_check_button_pressed(mb_left),
        confirm: uiConfirmPressed(),
        cancel: mouse_check_button_pressed(mb_right)
                || keyboard_check_pressed(vk_escape)
                || keyboard_check_pressed(ord("C")),
        left: keyboard_check_pressed(vk_left) || keyboard_check_pressed(ord("A")),
        right: keyboard_check_pressed(vk_right) || keyboard_check_pressed(ord("D")),
        up: keyboard_check_pressed(vk_up) || keyboard_check_pressed(ord("W")),
        down: keyboard_check_pressed(vk_down) || keyboard_check_pressed(ord("S"))
    }
}

function uiScreen(spec) {
    modalEnsureBlocks()
    var screen = new ModalWindow(spec)
    screen.enterPage(0)
    return screen
}

function UiBlockContext(rect, options = {}) constructor {
    self.panel = rect
    self.cursor = -1
    self.focused = false
    self.charProgress = infinity
    self.options = modalMerge({ blockGap: 0 }, options)
    self.option = function(name) { return self.options[$ name] }
    self.addItemRect = function(item, rectX, rectY, rectWidth, rectHeight) {}
    self.fullyRevealed = function() { return true }
}

function uiDrawBlocks(blocks, rect, options = {}) {
    modalEnsureBlocks()
    modalLayoutBlocks(new UiBlockContext(rect, options), blocks, rect, false)
}
