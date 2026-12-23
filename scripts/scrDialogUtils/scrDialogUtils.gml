enum DialogSide { Left, Right }

// Основной метод для вызова диалогов
function say(lines, onComplete = undefined) {
    if (array_length(lines) == 0) { return }
    modalOpen(modalDialog(lines, onComplete))
}

// Сторона портрета
function dialogSideFor(speaker) {
    return (speaker == "Lana" || speaker == "Viv") ? DialogSide.Left : DialogSide.Right
}

// Создать диалоговую линию
// Спикер - имя, портрет - спрайт (noone - без портрета, текст по центру)
// он ентер - коллбэк для каждой линии на всякий случай
function dialogLine(speaker, portrait, text, onEnter = undefined) {
    return { speaker: speaker, portrait: portrait, side: dialogSideFor(speaker), text: text, onEnter: onEnter }
}

// Диалоговая строка с выбором ответа
// options — массив { text, onSelect }
function dialogChoice(speaker, portrait, text, options) {
    return { speaker: speaker, portrait: portrait, side: dialogSideFor(speaker), text: text, onEnter: undefined, options: options }
}

function activeSpeaker() {
    var leader = oGameController.selected_character
    switch (leader) {
    	case oViv: return { id: "Viv", portrait: portraitViv }
        default: return { id: "Lana", portrait: portraitLana }
    }
}

function activeLine(text) {
    var speaker = activeSpeaker()
    return dialogLine(speaker.id, speaker.portrait, text)
}

function foxLine(text) {
    var portrait = asset_get_index("portraitFira")
    return dialogLine("Fox", sprite_exists(portrait) ? portrait : noone, text)
}

//// Сюжетные диалоги

// Первая покупка слота деки
function storySlotUpgradeLines() {
    return [
        dialogLine("Viv", portraitViv, loc("dlg.story.slot1")),
        dialogLine("Lana", portraitLana, loc("dlg.story.slot2")),
        dialogLine("Lana", portraitLana, loc("dlg.story.slot3"))
    ]
}

// Первая встреча с Мастером Марионеток, перед боем
function storyBossMeetLines() {
    return [
        dialogLine("Viv", portraitViv, loc("dlg.story.boss1")),
        dialogLine("PuppetMaster", noone, loc("dlg.story.boss2")),
        dialogLine("Lana", portraitLana, loc("dlg.story.boss3")),
        dialogLine("Viv", portraitViv, loc("dlg.story.boss4"))
    ]
}

// Первая победа над Мастером Марионеток, по возвращении в мир
function storyBossVictoryLines() {
    return [
        dialogLine("Viv", portraitViv, loc("dlg.story.win1")),
        dialogLine("Lana", portraitLana, loc("dlg.story.win2"))
    ]
}

// Финальная заставка с благодарностью за игру
function showThanksForPlaying() {
    modalOpen(modalConfirm(loc("ui.thanksTitle"), loc("ui.thanksBody"), [
        { label: loc("ui.thanksOk"), onSelect: undefined }
    ], { tag: "thanks", heightFraction: 0.55, textMaxLineHeight: 16 }))
}

function showWeaknessRevealModal(target, weakness) {
    var body = (weakness == undefined) ? loc("ui.weaknessNone") : weaknessLabel(weakness)
    modalOpen(modalConfirm(loc("ui.weaknessFoundTitle"), body, [
        { label: loc("ui.close"), onSelect: undefined }
    ], { tag: "weaknessReveal", heightFraction: 0.45, textMaxLineHeight: 16 }))
}
