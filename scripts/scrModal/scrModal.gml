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
        widthFrac: 0.5,
        heightFrac: 0.34,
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

function modalOpen(spec, overrides = undefined) {
    if (!variable_global_exists("modalBlocks")) { modalBlockInit() }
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

// Окно открыто или только что закрыто и ещё не вернуло global.uiModal.
// Пока это так, нельзя закрывать то, что лежит под окном: после закрытия окна ввод останется заблокирован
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
    self.age = 0
    self.panel = { x: 0, y: 0, w: 0, h: 0 }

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

    self.select = function(itemIndex) {
        var item = self.items[itemIndex]
        if (item[$ "closes"] ?? true) { self.close() }
        if (item[$ "onSelect"] != undefined) { item.onSelect(self, item) }
    }

    self.addItemRect = function(item, rectX, rectY, rectW, rectH) {
        array_push(self.itemRects, 
                    { x: rectX, y: rectY, w: rectW, h: rectH, index: item.index })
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

    self.stepCursor = function(input) {
        var count = array_length(self.items)
        var vertical = (self.option("navAxis") == "vertical")
        if (vertical ? input.up : input.left) {
            self.cursor = (self.cursor - 1 + count) mod count 
        }
        if (vertical ? input.down : input.right) {
            self.cursor = (self.cursor + 1) mod count
        }
        var confirm = input.confirm
        for (var rectIndex = 0; rectIndex < array_length(self.itemRects); rectIndex++) {
            var itemRect = self.itemRects[rectIndex]
            if (pointInRect(input.guiX, input.guiY, itemRect.x, itemRect.y, itemRect.w, itemRect.h)) {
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
            draw_sprite_stretched(background, 0, self.panel.x, self.panel.y, self.panel.w, self.panel.h)
        }

        var padY = self.panel.h * self.option("padding")
        var padX = padY * self.option("paddingXScale")
        var contentArea = self.option("contentArea")
        var area = (contentArea != undefined) ? contentArea(self, self.panel) : {
            x: self.panel.x + padX,
            y: self.panel.y + padY,
            w: self.panel.w - padX * 2,
            h: self.panel.h - padY * 2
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
    var panelW = screenWidth * modalWindow.option("widthFrac")
    var panelH = screenHeight * modalWindow.option("heightFrac")
    var panelAspect = modalWindow.option("panelAspect")
    if (panelAspect != undefined) { panelW = panelH * panelAspect }
    switch (modalWindow.option("layout")) {
        case ModalLayout.Bottom:
            return { x: (screenWidth - panelW) * 0.5, 
            y: screenHeight - panelH - round(screenWidth * 0.02), 
            w: panelW, 
            h: panelH }
        case ModalLayout.Avoiding:
            return modalPanelAvoiding(panelW, panelH, avoidRect, guiScale() * DIALOG_PORTRAIT_OVERHANG)
        case ModalLayout.FullScreen:
            return { x: 0,
            y: 0, 
            w: screenWidth, 
            h: screenHeight }
        default:
            return { x: (screenWidth - panelW) * 0.5, 
            y: (screenHeight - panelH) * 0.5, 
            w: panelW, 
            h: panelH }
    }
}

function modalRectsOverlapY(panel, rect, overhang) {
    return (panel.y - overhang < rect.y + rect.h) && (panel.y + panel.h > rect.y)
}

function modalPanelAvoiding(panelW, panelH, avoidRect, overhang) {
    var screenWidth = display_get_gui_width()
    var screenHeight = display_get_gui_height()
    var margin = (screenWidth - panelW) * 0.5
    var panel = { x: margin, y: screenHeight - panelH - round(screenWidth * 0.02), w: panelW, h: panelH }
    if (avoidRect == undefined || !modalRectsOverlapY(panel, avoidRect, overhang)) {
        return panel
    }
    panel.y = overhang + screenHeight * 0.03
    if (!modalRectsOverlapY(panel, avoidRect, overhang)) { return panel }
    var gapLeft = avoidRect.x
    var gapRight = screenWidth - (avoidRect.x + avoidRect.w)
    var onRight = (gapRight >= gapLeft)
    var sideGap = onRight ? gapRight : gapLeft
    var sidePadding = screenWidth * 0.03
    panel.h = max(panelH, screenHeight * 0.32)
    panel.y = (screenHeight - panel.h) * 0.5
    panel.w = clamp(sideGap - sidePadding * 2, screenWidth * 0.22, screenWidth * 0.46)
    panel.x = onRight ? (avoidRect.x + avoidRect.w) + (sideGap - panel.w) * 0.5 : (sideGap - panel.w) * 0.5
    return panel
}

function modalBlockLength(size, total, cross, fillSize) {
    if (is_string(size)) {
        return (size == "square") ? cross : fillSize
    }
    return total * size
}

function modalLayoutBlocks(modalWindow, blocks, area, horizontal) {
    var count = array_length(blocks)
    if (count == 0) { return }
    var total = horizontal ? area.w : area.h
    var cross = horizontal ? area.h : area.w
    var gap = modalWindow.panel.h * modalWindow.option("blockGap")
    var fixedSize = 0
    var fillCount = 0
    for (var blockIndex = 0; blockIndex < count; blockIndex++) {
        var size = horizontal ? blocks[blockIndex].w : blocks[blockIndex].h
        if (is_string(size) && size == "fill") {
            fillCount++
        } else {
            fixedSize += modalBlockLength(size, total, cross, 0)
        }
    }
    var fillSize = max(0, (total - fixedSize - gap * (count - 1)) / max(1, fillCount))
    var offset = 0
    for (var blockIndex = 0; blockIndex < count; blockIndex++) {
        var block = blocks[blockIndex]
        var length = modalBlockLength(horizontal ? block.w : block.h, total, cross, fillSize)
        var rect = horizontal ? { x: area.x + offset, y: area.y, w: length, h: area.h }
                    : { x: area.x, y: area.y + offset, w: area.w, h: length }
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