dbBaseW = camera_get_view_width(view_camera[0])
dbBaseH = camera_get_view_height(view_camera[0])

activePanel = 0 // 0 = коллекция всех карт, 1 = дека

var tabFonts = UI_TAB_FONT_STACK

// Смена фокуса панели на определнную строку
switchFocusTo = function(target, row) {
    with (oDeckBuilder) {
        var sourcePanel = (target.tag == Panels.Collection) ? deckPanel : collectionPanel
        collectionPanel.focused = (target.tag == Panels.Collection)
        deckPanel.focused = (target.tag == Panels.Deck)
        activePanel = (target.tag == Panels.Collection) ? Panels.Collection : Panels.Deck
        if (target.x < sourcePanel.x) { target.enterFromRight(row) }
        else { target.enterFromLeft(row) }
    }
}

// Смена фокуса панелей
panelSwitchCallback = function(panel, direction) {
    with (oDeckBuilder) {
        var otherPanel = (panel.tag == Panels.Collection) ? deckPanel : collectionPanel
        if ((direction > 0 && panel.x < otherPanel.x) 
            || (direction < 0 && panel.x > otherPanel.x)) {
            switchFocusTo(otherPanel, panel.cursorRow)
        }
    }
}

editingCharacter = Characters.Lana // Персонаж, чья дека отображается/редактируется
deckTabCharacters = [Characters.Lana, Characters.Viv]

deckTabFor = function(character) {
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

refreshDeckTabs = function() {
    deckTabCharacters = deckCharacters()
    var tabs = []
    for (var tabIndex = 0; tabIndex < array_length(deckTabCharacters); tabIndex++) {
        array_push(tabs, deckTabFor(deckTabCharacters[tabIndex]))
    }
    deckPanel.tabs = tabs
    var editingIndex = array_get_index(deckTabCharacters, editingCharacter)
    if (editingIndex < 0) {
        editingCharacter = deckTabCharacters[0]
        editingIndex = 0
    }
    deckPanel.activeTab = editingIndex
}

categoryTabCategories = [undefined, CardCategory.Magic, CardCategory.Attack,
                         CardCategory.Buff, CardCategory.Heal, CardCategory.Special]

categoryForTab = function(tab) { // Мап индекса таба фильтра в категорию карт
    return categoryTabCategories[clamp(tab, 0, array_length(categoryTabCategories) - 1)]
}

packTabSets = [CardSet.Base]
collectionCounterText = ""

currentPack = function() {
    return packTabSets[clamp(collectionPanel.activeTab, 0, array_length(packTabSets) - 1)]
}

refreshPackTabs = function() {
    var selectedPack = (array_length(collectionPanel.tabs) > 0) ? currentPack() : CardSet.Base
    packTabSets = ownedCardSets()
    var tabs = []
    for (var packIndex = 0; packIndex < array_length(packTabSets); packIndex++) {
        array_push(tabs, cardSetTab(packTabSets[packIndex]))
    }
    collectionPanel.tabs = tabs
    collectionPanel.activeTab = max(0, array_get_index(packTabSets, selectedPack))
}

refreshCategoryTabs = function() {
    var sideTabs = []
    for (var categoryIndex = 0; categoryIndex < array_length(categoryTabCategories); categoryIndex++) {
        array_push(sideTabs, cardCategoryTab(categoryTabCategories[categoryIndex]))
    }
    collectionPanel.sideTabs = sideTabs
}

refreshCollectionCounter = function() {
    var progress = collectionProgress(categoryForTab(collectionPanel.activeSideTab), currentPack())
    collectionCounterText = loc("deck.cardsCounter") + " " + progressText(progress)
}

applyChanges = function () {
    // Если добавился, обновляем коллекцию сотов текущего персонажа
    deckPanel.slots = buildDeckSlots(editingCharacter)
    deckPanel.refreshScroll()
    refreshCollection() // Обновляем визуал
    playerDataSave() // Сохраняем все
}

// Панель коллекции всех карт 
collectionPanel = new Panel({
    x: 0, y: 0, w: 0, h: 0,
    bgSprite: box2,
    slotSpriteEmpty: EmptyCard,
    slotSpriteEmptyWeb: EmptyCardWeb,
    webSlotIndices: EMPTY_WEB_SLOT_INDICES,
    slotSpriteLocked: LockedCard,
    selectSprite: sprCardSelected,
    pointerSprite: sPointer,
    tabFonts: tabFonts,
    tabs: [cardSetTab(CardSet.Base)],
    visibleRows: 3,
    cols: 3,
    sideTabs: [],
    slots: buildCollectionSlots(undefined, 3, Characters.Lana, CardSet.Base),
    onTabClick: function(panel, tabIndex) {
        with (oDeckBuilder) {
            refreshCollection()
            refreshCollectionCounter()
            panel.scrollY = 0
            panel.cursorRow = 0
            panel.cursorCol = 0
            panel.refreshScroll()
            panel.selectAtCursor()
        }
    },
    // Клик/Enter по карте коллекции добавляет в первый свободный слот деки
    onSlotClick: function(panel, slotIndex) {
        with (oDeckBuilder) {
            if (slotIndex < 0 || slotIndex >= array_length(panel.slots)) { // Если индекс слота не существует
                return
            }
            var sourceSlot = panel.slots[slotIndex]
            // Если в слоте нет карты, или карта не существует, или слот залоченный
            if (sourceSlot.state != SlotState.Filled || sourceSlot.ref == undefined || !sourceSlot.addable) { 
                return
            }

            var freeSlot = firstFreeDeckSlot(editingCharacter) // Ищем свободный слот в деке
            if (freeSlot < 0) {
                return // свободных слотов деки нет
            } 
            // Добавление карты в слот и проверка, добавился ли
            if (deckPutCard(editingCharacter, freeSlot, sourceSlot.ref)) {
                applyChanges()
            }
        }
    },
    onSideTabClick: function(panel, sideIndex) {
        with (oDeckBuilder) {
            refreshCollection()
            refreshCollectionCounter()
            panel.scrollY = 0
            panel.cursorRow = 0
            panel.cursorCol = 0
            panel.refreshScroll()
        }
    },
    onPanelSwitch: panelSwitchCallback
})
collectionPanel.tag = Panels.Collection
refreshCategoryTabs()

// Панель деки
deckPanel = new Panel({
    x: 0, y: 0, w: 0, h: 0,
    bgSprite: box3,
    slotSpriteEmpty: EmptyCard,
    slotSpriteEmptyWeb: EmptyCardWeb,
    webSlotIndices: EMPTY_WEB_SLOT_INDICES,
    slotSpriteLocked: LockedCard,
    selectSprite: sprCardSelected,
    pointerSprite: sPointer,
    tabFonts: tabFonts,
    // icon — портрет поверх кнопки
    // iconOffsetX — сдвиг иконки
    // btnOffsetX — сдвиг кнопки вправо 
    // textInset — сдвиг текста вправо
    tabs: [deckTabFor(Characters.Lana), deckTabFor(Characters.Viv)],
    cols: 3,
    slots: buildDeckSlots(Characters.Lana),
    onTabClick: function(panel, tabIndex) {
        with (oDeckBuilder) {
            editingCharacter = deckTabCharacters[tabIndex]
            panel.slots = buildDeckSlots(editingCharacter)
            panel.scrollY = 0
            panel.cursorRow = 0
            panel.cursorCol = 0
            panel.refreshScroll()
            panel.selectAtCursor()
            // при смене деки перестраиваем коллекцию
            refreshCollection()
        }
    },
    // Клик/Enter по карте в деке убирает её из деки
    onSlotClick: function(panel, slotIndex) {
        with (oDeckBuilder) {
            // Проверка на правильность индекса слота
            if (slotIndex < 0 || slotIndex >= array_length(panel.slots)) {
                return
            }
            var slot = panel.slots[slotIndex]
            // Если карты нет в слоте, ничего не делаем
            if (slot.state != SlotState.Filled || slot.fixed) {
                 return 
            }
            deckRemoveCard(editingCharacter, slotIndex)
            applyChanges()
        }
    },
    onPanelSwitch: panelSwitchCallback
})
deckPanel.tag = Panels.Deck

markSlotDragging = function(panel, slotIndex) {
    if (slotIndex >= 0 && slotIndex < array_length(panel.slots)) {
        panel.slots[slotIndex].dragging = true
    }
}

clearDragFlags = function() {
    var panels = [collectionPanel, deckPanel]
    for (var panelIndex = 0; panelIndex < array_length(panels); panelIndex++) {
        var slots = panels[panelIndex].slots
        for (var slotIndex = 0; slotIndex < array_length(slots); slotIndex++) {
            slots[slotIndex].dragging = false
        }
    }
}

// Сфокусировать конкретную панель (используется мышью)
focusPanel = function(panel) {
    collectionPanel.focused = (panel == collectionPanel)
    deckPanel.focused = (panel == deckPanel)
    activePanel = (panel == collectionPanel) ? Panels.Collection : Panels.Deck
}

// Перестроить панель коллекции под текущую категорию и открытую деку
refreshCollection = function() {
    var category = categoryForTab(collectionPanel.activeSideTab)
    collectionPanel.slots = buildCollectionSlots(category, collectionPanel.cols, editingCharacter, currentPack())
    collectionPanel.refreshScroll()
    if (collectionPanel.selectedSlot >= array_length(collectionPanel.slots)) {
        collectionPanel.selectedSlot = -1
    }
}

// Верстает обе панели
#macro DECK_PANEL_WIDTH_SHARE 0.45

layoutPanels = function() {
    var scaleUI = display_get_gui_width() / dbBaseW
    var margin  = 8  * scaleUI // внешний отступ
    // Высота вкладок: 44 px арта при окне шириной 1366, дальше скейлится пропорционально окну
    var tabHeight = 44 * (display_get_gui_width() / 1366)
    var panelWidth = (dbBaseW * scaleUI - margin * 2) / 2
    var topY = margin + tabHeight
    var panelHeight  = dbBaseH * scaleUI - topY - margin
    var panelPadding = 8 * scaleUI
    var deckWidth = panelWidth * 2 * DECK_PANEL_WIDTH_SHARE
    var collectionWidth = panelWidth * 2 - deckWidth

    var panels = [collectionPanel, deckPanel]
    for (var i = 0; i < 2; i++) {
        var panel = panels[i]
        panel.x = (i == 0) ? margin : margin + collectionWidth
        panel.y = topY
        panel.w = (i == 0) ? collectionWidth : deckWidth
        panel.h = panelHeight
        panel.padding = panelPadding
        panel.tabH = tabHeight
        panel.tabGap = 2 * scaleUI
        panel.tabPadding = 4 * scaleUI
        panel.uiScale = scaleUI 
    }
    var sideTabWidth = panelWidth * 0.22 - collectionPanel.padding * 0.5
    var sideTabOverhang = sideTabWidth * 0.3
    collectionPanel.x += sideTabOverhang
    collectionPanel.w -= sideTabOverhang
    collectionPanel.sideTabW = sideTabWidth
    collectionPanel.sideTabOffsetX = -(collectionPanel.padding + sideTabOverhang)
    collectionPanel.cardGapFactor = 1
    collectionPanel.sideGapFactor = 0.3
    deckPanel.cardGapFactor = collectionPanel.cardGapFactor
    deckPanel.sideGapFactor = collectionPanel.sideGapFactor

    // отступ вкладок слева от края панели
    collectionPanel.tabOffsetX = collectionPanel.padding * 0.5
    deckPanel.tabOffsetX = 0
}
layoutPanels()

// Инициализация панелей
collectionPanel.focused = true
deckPanel.focused = false
collectionPanel.enterFromLeft(0)
activePanel = Panels.Collection

open = false

deckTutStarted = false
var lana = asset_get_index("portraitLana")
deckTutorialSteps = [
    { speaker: "Lana", portrait: lana, text: loc("dlg.tut.db1"),
      getRect: function() { var rect = undefined; with (oDeckBuilder) rect = { x: collectionPanel.x, y: collectionPanel.y, w: collectionPanel.w, h: collectionPanel.h }; return rect } },
    { speaker: "Lana", portrait: lana, text: loc("dlg.tut.db2"),
      getRect: function() { var rect = undefined; with (oDeckBuilder) rect = { x: deckPanel.x, y: deckPanel.y, w: deckPanel.w, h: deckPanel.h }; return rect } },
    { speaker: "Lana", portrait: lana, text: loc("dlg.tut.db3") }
]

openBuilder = function() {
    guiSyncCrisp()
    layoutPanels()
    open = true
    global.uiModal = true
    refreshDeckTabs()
    refreshPackTabs()
    refreshCategoryTabs()
    refreshCollectionCounter()
    collectionPanel.slots = buildCollectionSlots(categoryForTab(collectionPanel.activeSideTab), collectionPanel.cols, editingCharacter, currentPack())
    collectionPanel.scrollY = 0
    collectionPanel.refreshScroll()
    deckPanel.slots = buildDeckSlots(editingCharacter)
    deckPanel.scrollY = 0
    deckPanel.refreshScroll()
    with (oDragManager) {
        unregisterAll() 
        register(other.collectionSource, sources)
        register(other.deckSource, sources)
        register(other.deckSlotTarget, targets)
        register(other.collectionTarget, targets)
    }
    collectionPanel.focused = true
    deckPanel.focused = false
    collectionPanel.enterFromLeft(0)
    activePanel = Panels.Collection
}

closeBuilder = function() {
    open = false
    oDragManager.cancel()
    oDragManager.unregisterAll()
    global.uiModal = false
}

collectionSource = {
    hitTest: function (guiX, guiY) {
        with (oDeckBuilder) {
            var index = slotAt(collectionPanel, guiX, guiY)
        	if (index == -1 || index >= array_length(collectionPanel.slots)) { 
                return undefined 
            }
                
            var slot = collectionPanel.slots[index]
            if (slot.state == SlotState.Filled && slot.addable) {
                return {
                    kind: "card",
                    card: slot.card, 
                    ref: slot.ref,
                    source: collectionSource,
                    data: {
                        panel: Panels.Collection,
                        slotIndex: index,
                        rect: collectionPanel.getSlotRect(index)
                    }
                }
            }
        }
    },
    onDragStart: function(payload) {
        with (oDeckBuilder) { markSlotDragging(collectionPanel, payload.data.slotIndex) }
    },
    onDragEnd: function(payload, dropped) {
        with (oDeckBuilder) { clearDragFlags() }
    }
}

deckSource = {
    hitTest: function (guiX, guiY) {
        with (oDeckBuilder) {
            var index = slotAt(deckPanel, guiX, guiY)
        	if (index == -1 || index >= array_length(deckPanel.slots)) { 
                return undefined 
            }
                
            var slot = deckPanel.slots[index]
            if (slot.state == SlotState.Filled && !slot.fixed) {
                return {
                    kind: "card",
                    card: slot.card, 
                    ref: slot.ref,
                    source: deckSource,
                    data: {
                        panel: Panels.Deck,
                        slotIndex: index,
                        rect: deckPanel.getSlotRect(index)
                    }
                }
            }
        }
    },
    onDragStart: function(payload) {
        with (oDeckBuilder) { markSlotDragging(deckPanel, payload.data.slotIndex) }
    },
    onDragEnd: function(payload, dropped) {
        with (oDeckBuilder) { clearDragFlags() }
    }
}

collectionTarget = {
    hitTest: function(guiX, guiY) {
        with (oDeckBuilder) {
            if(!pointInRect(guiX, 
            guiY, 
            collectionPanel.x,
            collectionPanel.y,
            collectionPanel.w,
            collectionPanel.h)) { return undefined }
            
            return { }
        }
    },
    accepts: function (payload, ctx) {
        with (oDeckBuilder) {
            if (payload.data.panel != Panels.Deck) { return false }
                
            return true
        }
    },
    onDrop: function (payload, ctx) {
        with (oDeckBuilder) {
            var isCardRemoved = deckRemoveCard(editingCharacter, payload.data.slotIndex)
            if (isCardRemoved) {
                applyChanges()
            }
            return isCardRemoved
        }
    }
}

deckSlotTarget = {
    hitTest: function(guiX, guiY) {
        with (oDeckBuilder) {
            var index = slotAt(deckPanel, guiX, guiY)
            if (index == -1 || index >= array_length(deckPanel.slots)) { 
                return undefined 
            }
            
            return {
                slotIndex: index
            }
        }
    },
    accepts: function(payload, ctx) {
        with (oDeckBuilder) {
            var targetSlot = deckPanel.slots[ctx.slotIndex]
            if (targetSlot.state == SlotState.Locked || targetSlot.fixed) { return false }
            if (payload.data.panel == Panels.Collection) { return true }
            if (payload.data.panel == Panels.Deck && ctx.slotIndex != payload.data.slotIndex) { return true }
            return false
        }
    },
    onDrop: function (payload, ctx) {
        with (oDeckBuilder) {
            var result = false
            
            if (payload.data.panel == Panels.Collection) {
                result = deckPutCard(editingCharacter, ctx.slotIndex, payload.ref)
            }
                
            if (payload.data.panel == Panels.Deck && ctx.slotIndex != payload.data.slotIndex) {
                result = deckMoveCard(
                    editingCharacter, 
                    payload.data.slotIndex,
                    ctx.slotIndex
                )
            }
            
            if (result) {
                applyChanges()
            }
            return result
        }
    }
}