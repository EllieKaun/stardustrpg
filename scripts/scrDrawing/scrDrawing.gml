//// Battle high-res GUI helpers
// The battle draws its UI in the "logical" base resolution (global.guiBaseW/H)
// and scales it up into a higher-resolution GUI buffer with a world matrix.
// These return that base size, falling back to the raw GUI size outside battle.
function guiBaseWidth() { return variable_global_exists("guiBaseW") ? global.guiBaseW : display_get_gui_width()  }
function guiBaseHeight() { return variable_global_exists("guiBaseH") ? global.guiBaseH : display_get_gui_height() }

// Ставит GUI-слой в 16:9 аспекте
function setCrispGui(baseW, baseH) {
    var scale = max(1, min(window_get_width() / baseW, window_get_height() / baseH))
    var guiWidth = round(baseW * scale)
    var guiHeight = round(baseH * scale)
    if (display_get_gui_width() != guiWidth || display_get_gui_height() != guiHeight) {
        display_set_gui_size(guiWidth, guiHeight)
    }
}

// GUI приводится к нужному размеру
function guiSyncCrisp() {
    var camera = view_camera[0]
    global.guiBaseW = camera_get_view_width(camera)
    global.guiBaseH = camera_get_view_height(camera)
    setCrispGui(global.guiBaseW, global.guiBaseH)
}

function fpsDebugEnsure() {
    if (variable_global_exists("fpsDebug")) { return }
    global.fpsDebug = {
        hitches: 0,
        worstMs: 0,
        worstUntil: 0,
        frameStart: get_timer(),
        frameEnd: get_timer(),
        workMs: 0,
        waitMs: 0,
        vsync: true,
        modeStart: current_time,
        settleUntil: current_time + 3000,
        log: []
    }
}

// Вызывать первой строкой Step: время с конца прошлой отрисовки - это ожидание вывода на экран
function fpsDebugFrameStart() {
    fpsDebugEnsure()
    var now = get_timer()
    global.fpsDebug.waitMs = (now - global.fpsDebug.frameEnd) / 1000
    global.fpsDebug.frameStart = now
}

function drawFpsDebug() {
    if (!SHOW_FPS_DEBUG) { return }
    fpsDebugEnsure()
    var debugData = global.fpsDebug
    var modeChanged = false
    if (keyboard_check_pressed(vk_f8)) {
        debugData.vsync = !debugData.vsync
        display_reset(0, debugData.vsync)
        modeChanged = true
    }
    if (keyboard_check_pressed(vk_f9)) {
        display_set_sleep_margin((display_get_sleep_margin() >= 30) ? 10 : 30)
        modeChanged = true
    }
    if (modeChanged) {
        debugData.hitches = 0
        debugData.modeStart = current_time
        debugData.settleUntil = current_time + 1000
        debugData.log = []
    }
    var frameMs = delta_time / 1000
    if (frameMs > 25 && current_time >= debugData.settleUntil) {
        debugData.hitches++
        var gcStats = gc_get_stats()
        var gcMs = ((gcStats[$ "traversal_time"] ?? 0) + (gcStats[$ "collection_time"] ?? 0)) / 1000
        array_push(debugData.log, string(round(current_time / 1000)) + "s  frame " + string(round(frameMs))
            + "  work " + string(round(debugData.workMs)) + "  wait " + string(round(debugData.waitMs))
            + "  gc " + string_format(gcMs, 1, 1))
        if (array_length(debugData.log) > 6) { array_delete(debugData.log, 0, 1) }
    }
    if (current_time > debugData.worstUntil) {
        debugData.worstMs = 0
        debugData.worstUntil = current_time + 3000
    }
    debugData.worstMs = max(debugData.worstMs, frameMs)

    var pad = max(2, display_get_gui_height() * 0.01)
    var textH = max(10, display_get_gui_height() * 0.03)
    var lineH = textH * 1.1
    var label = "FPS " + string(fps) + "  real " + string(round(fps_real))
        + "  max " + string(round(debugData.worstMs)) + "ms  hitches " + string(debugData.hitches)
        + " за " + string(round((current_time - debugData.modeStart) / 1000)) + "s  vsync " + (debugData.vsync ? "on" : "off") + " (F8)"
        + "  margin " + string(display_get_sleep_margin()) + " (F9)"
    draw_set_halign(fa_left)
    draw_set_valign(fa_top)
    draw_set_color(c_black)
    drawUiText(pad + 2, pad + 2, label, textH)
    draw_set_color(fps_real >= game_get_speed(gamespeed_fps) - 2 ? c_lime : c_red)
    drawUiText(pad, pad, label, textH)
    for (var logIndex = 0; logIndex < array_length(debugData.log); logIndex++) {
        var logY = pad + lineH * (logIndex + 1)
        draw_set_color(c_black)
        drawUiText(pad + 2, logY + 2, debugData.log[logIndex], textH * 0.85)
        draw_set_color(c_yellow)
        drawUiText(pad, logY, debugData.log[logIndex], textH * 0.85)
    }
    draw_set_halign(fa_left)
    draw_set_valign(fa_top)
    draw_set_color(c_white)
    debugData.workMs = (get_timer() - debugData.frameStart) / 1000
    debugData.frameEnd = get_timer()
}

// Видны ли HUD-элементы мира (монеты, прогресс квеста)
function worldHudVisible() {
    var shopOpen = instance_exists(oShop) && oShop.open
    var deckOpen = instance_exists(oDeckBuilder) && oDeckBuilder.open
    return !shopOpen && !deckOpen && !global.cutsceneActive
}

// Клип прямоугольником в GUI-координатах через поверхность
function guiClipBegin(surf, clipX, clipY, clipW, clipH) {
    clipW = max(1, ceil(clipW))
    clipH = max(1, ceil(clipH))
    if (surface_exists(surf) && (surface_get_width(surf) != clipW || surface_get_height(surf) != clipH)) {
        surface_free(surf)
    }
    if (!surface_exists(surf)) { surf = surface_create(clipW, clipH) }

    surface_set_target(surf)
    draw_clear_alpha(c_black, 0)
    matrix_set(matrix_world, matrix_build(-floor(clipX), -floor(clipY), 0, 0, 0, 0, 1, 1, 1))
    gpu_set_blendmode_ext_sepalpha(bm_src_alpha, bm_inv_src_alpha, bm_one, bm_inv_src_alpha)
    return surf
}

function guiClipEnd(surf, clipX, clipY) {
    gpu_set_blendmode(bm_normal)
    matrix_set(matrix_world, matrix_build_identity())
    surface_reset_target()

    gpu_set_blendmode_ext(bm_one, bm_inv_src_alpha)
    draw_surface(surf, floor(clipX), floor(clipY))
    gpu_set_blendmode(bm_normal)
}

function drawButtonFrame(btnX, btnY, btnW, btnH) {
    draw_sprite_stretched(ShopBtn, 0, btnX, btnY, btnW, btnH)
}

function drawStretchedOutline(sprite, boxX, boxY, boxW, boxH, outlineColor, thickness) {
    gpu_set_fog(true, outlineColor, 0, 0)
    draw_sprite_stretched(sprite, 0, boxX - thickness, boxY - thickness, boxW + thickness * 2, boxH + thickness * 2)
    gpu_set_fog(false, outlineColor, 0, 0)
}

// Попадание точки в повёрнутый прямоугольник (центр centerX,centerY; размер rectWidth,rectHeight; угол angle)
function pointInRotatedRect(pointX, pointY, centerX, centerY, rectWidth, rectHeight, angle) {
    var cosAngle = dcos(angle), sinAngle = dsin(angle)
    var offsetX = pointX - centerX, offsetY = pointY - centerY
    var localX = cosAngle * offsetX - sinAngle * offsetY // точка в локальных координатах карты
    var localY = sinAngle * offsetX + cosAngle * offsetY
    return (abs(localX) <= rectWidth * 0.5 && abs(localY) <= rectHeight * 0.5)
}



function drawHealthBar(barX, barY, width, height, hp, maxHp) {
    var percent = clamp(hp / maxHp, 0, 1)
    var borderThickness = 1
    draw_sprite_stretched(healthbar, 0, barX, barY, width, height)

    var barColor;

    if (percent >= 0.5) {
        var blend = (percent - 0.5) / 0.5
        barColor = merge_colour(c_yellow, c_lime, blend)
    } else {
        var blend = percent / 0.5
        barColor = merge_colour(c_red, c_yellow, blend)
    }
    draw_set_color(barColor)
    
    var inner_x1 = barX + borderThickness
    var inner_y1 = barY + borderThickness
    
    var inner_x2 = inner_x1 + (width - borderThickness * 2 - 1 ) * percent
    var inner_y2 = barY + height - borderThickness * 2
    
    draw_rectangle(inner_x1, inner_y1, inner_x2, inner_y2, false)
}

// pixelScale — во сколько раз увеличены пиксели арта
function drawHealthBarMana(barX, barY, width, height, hp, maxHp, mana, maxMana, pixelScale = 1) {
    var percentHp = clamp(hp / maxHp, 0, 1)
    var percentMana = (maxMana > 0) ? clamp(mana / maxMana, 0, 1) : 0
    var borderThickness = pixelScale

    draw_sprite_stretched(healthmanabar, 0, barX, barY, width, height)

    var barColor;
    if (percentHp >= 0.5) {
        var blend = (percentHp - 0.5) / 0.5
        barColor = merge_colour(c_yellow, c_lime, blend)
    } else {
        var blend = percentHp / 0.5
        barColor = merge_colour(c_red, c_yellow, blend)
    }
    draw_set_color(barColor)

    // Границы строк округляются, чтобы при дробном pixelScale заливка совпадала со спрайтом
    var healthRows = height / pixelScale - 4 // минус две рамки, разделитель и строка маны
    var innerX1 = floor(barX + borderThickness)
    var innerWidth = width - borderThickness * 2
    var healthTop = floor(barY + pixelScale)
    var healthBottom = floor(barY + (1 + healthRows) * pixelScale) - 1
    var manaTop = floor(barY + (2 + healthRows) * pixelScale) // после разделителя
    var manaBottom = floor(barY + (3 + healthRows) * pixelScale) - 1

    var innerX2 = floor(innerX1 + innerWidth * percentHp) - 1
    draw_rectangle(innerX1, healthTop, innerX2, healthBottom, false)

    draw_set_color(MANA_COLOR)

    var manaX2 = floor(innerX1 + innerWidth * percentMana) - 1
    draw_rectangle(innerX1, manaTop, manaX2, manaBottom, false)
}


function drawDamageNumber(numberX, numberY, value, color, maxWidth = 0, scale = 1, label = "") {
    var instance = instance_create_depth(numberX, numberY, depth - 1, oDamageNumber)
    instance.value = value
    instance.color = color
    instance.maxWidth = maxWidth
    instance.scale = scale
    instance.label = label
}

// Иконка статуса теперь берётся из реестра эффектов (scrEffectSystem).
function statusIconFor(effect) {
    return effectIcon(effect)
}

function drawSpriteOutline(sprite, subimage, drawX, drawY, xScale, yScale, angle, outlineColor) {
    gpu_set_fog(true, outlineColor, 0, 0)
    draw_sprite_ext(sprite, subimage, drawX - 1, drawY, xScale, yScale, angle, c_white, 1)
    draw_sprite_ext(sprite, subimage, drawX + 1, drawY, xScale, yScale, angle, c_white, 1)
    draw_sprite_ext(sprite, subimage, drawX, drawY - 1, xScale, yScale, angle, c_white, 1)
    draw_sprite_ext(sprite, subimage, drawX, drawY + 1, xScale, yScale, angle, c_white, 1)
    gpu_set_fog(false, outlineColor, 0, 0)
}

// Высота бейджа
#macro MENU_BADGE_H 10

function menuBadgeSize(label, badgeScale) {
    var aspect = sprite_get_width(ActionButtnBackground) / sprite_get_height(ActionButtnBackground)
    var base = MENU_BADGE_H * badgeScale
    var badgeHeight = base
    var textH = base * 0.9
    var padX = 4 * badgeScale
    var textScale = uiTextScale(label, textH, 100000)
    var badgeWidth = max(base * aspect, string_width(label) * textScale + padX * 2)
    return { w: badgeWidth, h: badgeHeight, textH: textH, scale: textScale }
}

function drawMenuBadge(badgeX, badgeY, badgeScale, label, hotkey, ballOnLeft, colorMain, colorPanel) {
    var size = menuBadgeSize(label, badgeScale)
    var badgeWidth = size.w
    var badgeHeight = size.h
    var scale = size.scale
    var flip = ballOnLeft ? 1 : -1
    var centerX = badgeX + badgeWidth * 0.5
    var centerY = badgeY + badgeHeight * 0.5
    var backgroundScaleX = badgeWidth / sprite_get_width(ActionButtnBackground)
    var backgroundScaleY = badgeHeight / sprite_get_height(ActionButtnBackground)
    var foregroundScaleX = badgeWidth / sprite_get_width(ActionButtonForeground)
    var foregroundScaleY = badgeHeight / sprite_get_height(ActionButtonForeground)
    // Рамку и шарик красим через fog в плоский colorMain: спрайты уже окрашены (#c70997), и image_blend
    // умножал бы их цвет на colorMain, из-за чего рамка выходила темнее текста, окрашенного тем же colorMain
    gpu_set_fog(true, colorMain, 0, 0)
    draw_sprite_ext(ActionButtnBackground, 0, centerX, centerY, backgroundScaleX * flip, backgroundScaleY, 0, c_white, 1)
    gpu_set_fog(false, c_white, 0, 0)
    draw_sprite_ext(ActionButtonForeground, 0, centerX, centerY, foregroundScaleX * flip, foregroundScaleY, 0, colorPanel, 1)

    var textShift = (ballOnLeft ? 1 : -1) * 2 * badgeScale
    draw_set_halign(fa_center)
    draw_set_valign(fa_middle)
    draw_set_color(colorMain)
    draw_text_transformed(floor(badgeX + badgeWidth * 0.5 + textShift), floor(badgeY + badgeHeight * 0.5 + textInkShift(scale)), label, scale, scale, 0)

    var ballCenterX = ballOnLeft ? badgeX : badgeX + badgeWidth
    var ballCenterY = badgeY + badgeHeight * 0.5
    var ballScale = badgeHeight / sprite_get_height(ActionButtonCircle)
    gpu_set_fog(true, colorMain, 0, 0)
    draw_sprite_ext(ActionButtonCircle, 0, ballCenterX, ballCenterY, ballScale, ballScale, 0, c_white, 1)
    gpu_set_fog(false, c_white, 0, 0)

    draw_set_color(colorPanel)
    var hotkeyScale = uiTextScale(hotkey, size.textH, badgeHeight * 0.6)
    draw_text_transformed(floor(ballCenterX), floor(ballCenterY + textInkShift(hotkeyScale)), hotkey, hotkeyScale, hotkeyScale, 0)

    draw_set_halign(fa_left)
    draw_set_valign(fa_top)
    draw_set_color(c_white)
    return size
}

// Показать окно награды с одной картой 
function showCardReward(cardStruct, title = loc("ui.newCard")) {
    if (cardStruct == undefined) { return }
    modalOpen(modalNewCard(cardStruct, title))
}

//// Панели героев
// Спрайты подключаются по имени:
//   sprCharacterPanelContent - панель, у выбранного героя красится его themeColor
//   sprCharacterPanelBorder - рамка поверх панели
//   sprCharacterPanelEnergy / sprCharacterPanelEnergyEmpty - шарик энергии: есть / нет
// У каждого героя голова - member.portrait
//
// Панель нарисована с пикселем в 4 раза крупнее пикселя арта боя, поэтому масштаб панели = guiScale() / 4,
// так она занимает на экране ту же долю, что в макете. Все размеры PARTY_PANEL_* ниже - в пикселях
// спрайта панели (212x80). Панели идут сверху вниз в порядке отряда и прижаты к левому нижнему углу

#macro PARTY_PANEL_SPRITE_PIXEL 4 // пикселей спрайта панели на один пиксель арта боя
#macro PARTY_PANEL_SIZE_BOOST 1.2 // во сколько раз панели крупнее, чем по макету
#macro PARTY_PANEL_DEFAULT_WIDTH 212 // размер панели без спрайта (как у sprCharacterPanelContent)
#macro PARTY_PANEL_DEFAULT_HEIGHT 80
#macro PARTY_PANEL_GAP 5 // между панелями
#macro PARTY_PANEL_MARGIN_BOTTOM 14
#macro PARTY_PANEL_HEAD_X 6 // левый край головы
#macro PARTY_PANEL_HEAD_BOTTOM 69 // низ головы (подбородок), выше головы выходят над панелью
#macro PARTY_PANEL_BAR_X 69 // левый край хп-маны бара
#macro PARTY_PANEL_BAR_CENTER_Y 50
#macro PARTY_BAR_WIDTH 26
#macro PARTY_BAR_HP_ROWS 4
#macro PARTY_BAR_MANA_ROWS 2
#macro PARTY_BAR_HEIGHT (PARTY_BAR_HP_ROWS + PARTY_BAR_MANA_ROWS + 3)
#macro PARTY_BAR_FRAME_COLOR make_color_rgb(40, 40, 40)
#macro PARTY_PANEL_VALUE_WIDTH 32 // на сколько расширена панель под числа хп/маны справа от бара
#macro PARTY_PANEL_VALUE_GAP 6 // отступ чисел от бара
#macro PARTY_PANEL_STRETCH_COLUMN 175 // столбец спрайта панели, который растягивается при расширении
#macro PARTY_PANEL_ENERGY_X (191 + PARTY_PANEL_VALUE_WIDTH) // центр шариков энергии
#macro PARTY_PANEL_ENERGY_Y 19 // центр верхнего шарика
#macro PARTY_PANEL_ENERGY_STEP 32 // расстояние между шариками
#macro PARTY_PANEL_ENERGY_SLOTS 2
#macro PARTY_PANEL_INACTIVE_ALPHA 0.8

function assetSpriteOrNoone(assetName) {
    var asset = asset_get_index(assetName)
    return (asset >= 0 && sprite_exists(asset)) ? asset : noone
}

function partyPanelSprites() {
    if (!variable_global_exists("partyPanelSpriteCache")) {
        global.partyPanelSpriteCache = {
            panel: assetSpriteOrNoone("sprCharacterPanelContent"),
            frame: assetSpriteOrNoone("sprCharacterPanelBorder"),
            energyFull: assetSpriteOrNoone("sprCharacterPanelEnergy"),
            energyEmpty: assetSpriteOrNoone("sprCharacterPanelEnergyEmpty")
        }
    }
    return global.partyPanelSpriteCache
}

// Спрайт целиком по центру
function drawSpriteCentered(sprite, centerX, centerY, scale) {
    var left = centerX - sprite_get_width(sprite) * scale * 0.5
    var topY = centerY - sprite_get_height(sprite) * scale * 0.5
    draw_sprite_ext(sprite, 0, left + sprite_get_xoffset(sprite) * scale, topY + sprite_get_yoffset(sprite) * scale,
        scale, scale, 0, c_white, 1)
}

function drawPartyPanels(party, activeChar) {
    var sprites = partyPanelSprites()

    var members = []
    for (var index = 0; index < array_length(party); index++) {
        if (!party[index].isPuppet) { array_push(members, party[index]) }
    }

    var panelScale = guiScale() / PARTY_PANEL_SPRITE_PIXEL * PARTY_PANEL_SIZE_BOOST
    var panelWidth = (((sprites.panel != noone) ? sprite_get_width(sprites.panel) : PARTY_PANEL_DEFAULT_WIDTH) + PARTY_PANEL_VALUE_WIDTH) * panelScale
    var panelHeight = ((sprites.panel != noone) ? sprite_get_height(sprites.panel) : PARTY_PANEL_DEFAULT_HEIGHT) * panelScale
    var panelStep = panelHeight + PARTY_PANEL_GAP * panelScale
    var panelX = 0
    var lastPanelY = display_get_gui_height() - PARTY_PANEL_MARGIN_BOTTOM * panelScale - panelHeight
    var firstPanelY = lastPanelY - (array_length(members) - 1) * panelStep

    // Сначала все панели, потом головы
    for (var index = 0; index < array_length(members); index++) {
        var panelY = floor(firstPanelY + index * panelStep)
        drawPartyPanelBody(panelX, panelY, 
            panelWidth, panelHeight, 
            panelScale, 
            members[index], 
            members[index] == activeChar, 
            sprites)
    }
    for (var index = 0; index < array_length(members); index++) {
        var panelY = floor(firstPanelY + index * panelStep)
        drawPartyPanelHead(panelX, panelY, panelScale, members[index])
    }
}

function drawPartyBarCells(barX, barY, pixelScale, col1, row1, col2, row2) {
    draw_rectangle(floor(barX + col1 * pixelScale), floor(barY + row1 * pixelScale),
        floor(barX + (col2 + 1) * pixelScale) - 1, floor(barY + (row2 + 1) * pixelScale) - 1, false)
}

function drawPartyBarFill(barX, barY, pixelScale, row1, row2, percent, color) {
    var innerX1 = floor(barX + pixelScale)
    var innerX2 = floor(innerX1 + (PARTY_BAR_WIDTH - 2) * pixelScale * percent) - 1
    if (innerX2 < innerX1) { return }
    draw_set_color(color)
    draw_rectangle(innerX1, floor(barY + row1 * pixelScale), innerX2, floor(barY + (row2 + 1) * pixelScale) - 1, false)
}

// Самый крупный пиксельный шрифт, который влезает в высоту, всегда в масштабе 1 - без дробного сжатия
function uiCrispFont(targetHeight) {
    if (!variable_global_exists("uiFontLadder")) { uiFontInit() }
    var ladder = global.uiFontLadder
    var pick = ladder[0]
    for (var index = 0; index < array_length(ladder); index++) {
        if (ladder[index].lineH <= targetHeight) { pick = ladder[index] }
    }
    return pick.font
}

// Шрифт чисел хп/маны: ровные размеры лесенки плюс промежуточный fnPix_20 (16 px, увеличенный в 1.25 раза)
function partyValueFont(targetHeight) {
    var font = uiCrispFont(targetHeight)
    var prevFont = draw_get_font()
    draw_set_font(font)
    var pickedHeight = string_height("0")
    draw_set_font(fnPix_20)
    var midHeight = string_height("0")
    draw_set_font(prevFont)
    if (midHeight <= targetHeight && midHeight > pickedHeight) { return fnPix_20 }
    return font
}

// Текущее значение хп/маны справа от бара, по центру ряда полоски
function drawPartyBarValue(textX, centerY, font, value, color) {
    var prevFont = draw_get_font()
    draw_set_font(font)
    var text = string(max(0, round(value)))
    draw_set_halign(fa_left)
    draw_set_valign(fa_middle)
    draw_set_color(color)
    draw_text(floor(textX), floor(centerY), text)
    draw_set_halign(fa_left)
    draw_set_valign(fa_top)
    draw_set_color(c_white)
    draw_set_font(prevFont)
}

// Спрайт панели шире исходного: растягивается только один столбец посередине, края и скругления не искажаются
function drawPanelSpriteWide(sprite, panelX, panelY, panelScale, extraWidth, color, alpha) {
    var spriteW = sprite_get_width(sprite)
    var spriteH = sprite_get_height(sprite)
    var cut = PARTY_PANEL_STRETCH_COLUMN
    draw_sprite_part_ext(sprite, 0, 0, 0, cut, spriteH, panelX, panelY, panelScale, panelScale, color, alpha)
    draw_sprite_part_ext(sprite, 0, cut, 0, 1, spriteH, panelX + cut * panelScale, panelY, (extraWidth + 1) * panelScale, panelScale, color, alpha)
    draw_sprite_part_ext(sprite, 0, cut + 1, 0, spriteW - cut - 1, spriteH,
        panelX + (cut + 1 + extraWidth) * panelScale, panelY, panelScale, panelScale, color, alpha)
}

function drawPartyHealthManaBar(barX, barY, pixelScale, hp, maxHp, mana, maxMana) {
    var lastCol = PARTY_BAR_WIDTH - 1
    var lastRow = PARTY_BAR_HEIGHT - 1
    var hpTop = 1
    var hpBottom = PARTY_BAR_HP_ROWS
    var manaTop = hpBottom + 2
    var manaBottom = manaTop + PARTY_BAR_MANA_ROWS - 1

    draw_set_color(PARTY_BAR_FRAME_COLOR)
    drawPartyBarCells(barX, barY, pixelScale, 1, 0, lastCol - 1, 0)
    drawPartyBarCells(barX, barY, pixelScale, 1, lastRow, lastCol - 1, lastRow)
    drawPartyBarCells(barX, barY, pixelScale, 0, 1, 0, lastRow - 1)
    drawPartyBarCells(barX, barY, pixelScale, lastCol, 1, lastCol, lastRow - 1)
    drawPartyBarCells(barX, barY, pixelScale, 0, hpBottom + 1, lastCol, hpBottom + 1)

    var percentHp = (maxHp > 0) ? clamp(hp / maxHp, 0, 1) : 0
    var hpColor = (percentHp >= 0.5) ? merge_colour(c_yellow, c_lime, (percentHp - 0.5) / 0.5) : merge_colour(c_red, c_yellow, percentHp / 0.5)
    drawPartyBarFill(barX, barY, pixelScale, hpTop, hpBottom, percentHp, hpColor)

    var percentMana = (maxMana > 0) ? clamp(mana / maxMana, 0, 1) : 0
    drawPartyBarFill(barX, barY, pixelScale, manaTop, manaBottom, percentMana, MANA_COLOR)
    draw_set_color(c_white)
}

function drawPartyPanelHead(panelX, panelY, panelScale, member) {
    if (!variable_instance_exists(member, "portrait") || !sprite_exists(member.portrait)) { return }
    var head = member.portrait
    var headLeft = panelX + PARTY_PANEL_HEAD_X * panelScale
    var headTop = panelY + (PARTY_PANEL_HEAD_BOTTOM - sprite_get_height(head)) * panelScale
    draw_sprite_ext(head, 0,
        headLeft + sprite_get_xoffset(head) * panelScale,
        headTop + sprite_get_yoffset(head) * panelScale,
        panelScale, panelScale, 0, c_white, 1)
}

function drawPartyPanelBody(panelX, panelY, panelWidth, panelHeight, panelScale, member, isActive, sprites) {
    // Выбранный персонаж: панель цвета персонажа
    var panelColor = isActive ? member.themeColor : c_white
    var panelAlpha = isActive ? 1 : PARTY_PANEL_INACTIVE_ALPHA
    if (sprites.panel != noone) {
        drawPanelSpriteWide(sprites.panel, panelX, panelY, panelScale, PARTY_PANEL_VALUE_WIDTH, panelColor, panelAlpha)
    } else {
        var cornerRadius = panelHeight * 0.2
        draw_set_alpha(panelAlpha)
        draw_set_color(isActive ? merge_color(c_white, member.themeColor, 0.55) : c_white)
        draw_roundrect_ext(panelX, panelY, panelX + panelWidth - 1, panelY + panelHeight - 1, cornerRadius, cornerRadius, false)
        draw_set_color(merge_color(member.themeColor, c_black, 0.5))
        draw_roundrect_ext(panelX, panelY, panelX + panelWidth - 1, panelY + panelHeight - 1, cornerRadius, cornerRadius, true)
        draw_set_alpha(1)
        draw_set_color(c_white)
    }
    if (sprites.frame != noone) {
        drawPanelSpriteWide(sprites.frame, panelX, panelY, panelScale, PARTY_PANEL_VALUE_WIDTH, c_white, 1)
    }

    // Хп и мана под головой
    var barPixelScale = PARTY_PANEL_SPRITE_PIXEL * panelScale
    var barWidth = PARTY_BAR_WIDTH * barPixelScale
    var barHeight = PARTY_BAR_HEIGHT * barPixelScale
    var barX = floor(panelX + PARTY_PANEL_BAR_X * panelScale)
    var barY = floor(panelY + PARTY_PANEL_BAR_CENTER_Y * panelScale - barHeight * 0.5)
    drawPartyHealthManaBar(barX, barY, barPixelScale, member.displayHp, member.maxHp,
        member.displayMana, member.maxMana)

    // Числа хп и маны справа от бара
    var valueX = barX + barWidth + PARTY_PANEL_VALUE_GAP * panelScale

    var hpCenterY = barY + (1 + PARTY_BAR_HP_ROWS * 0.5) * barPixelScale
    var manaCenterY = barY + (PARTY_BAR_HP_ROWS + 2 + PARTY_BAR_MANA_ROWS * 0.5) * barPixelScale
    var valueFont = partyValueFont((manaCenterY - hpCenterY) * 0.95)
    var valueColor = isActive ? c_white : PARTY_BAR_FRAME_COLOR
    drawPartyBarValue(valueX, hpCenterY, valueFont, member.displayHp, valueColor)
    if (member.maxMana > 0) {
        drawPartyBarValue(valueX, manaCenterY, valueFont, member.displayMana, valueColor)
    }

    // Энергия
    var energyX = panelX + PARTY_PANEL_ENERGY_X * panelScale
    for (var slotIndex = 0; slotIndex < PARTY_PANEL_ENERGY_SLOTS; slotIndex++) {
        var energyY = panelY + (PARTY_PANEL_ENERGY_Y + slotIndex * PARTY_PANEL_ENERGY_STEP) * panelScale
        var hasEnergy = (slotIndex < member.energy)
        var energySprite = hasEnergy ? sprites.energyFull : sprites.energyEmpty
        if (energySprite != noone) {
            drawSpriteCentered(energySprite, energyX, energyY, panelScale)
        } else {
            var ballRadius = 14 * panelScale
            draw_set_color(hasEnergy ? make_color_rgb(95, 195, 245) : make_color_rgb(40, 50, 70))
            draw_circle(energyX, energyY, ballRadius, false)
            draw_set_color(c_black)
            draw_circle(energyX, energyY, ballRadius, true)
            draw_set_color(c_white)
        }
    }

    // оверхелз - жёлтой полосой в верхнем ряду бара хп (справа от бара теперь числа)
    if (variable_instance_exists(member, "bonusHp") && member.bonusHp > 0 && member.maxHp > 0) {
        drawPartyBarFill(barX, barY, barPixelScale, 1, 1, clamp(member.bonusHp / member.maxHp, 0, 1), c_yellow)
        draw_set_color(c_white)
    }
}

// Значок над головой персонажа когда есть квест (в draw end)
function drawQuestMarker(markerSprite, anchorX, anchorY) {
    if (markerSprite == noone || !sprite_exists(markerSprite)) { return }
    var frameCount = sprite_get_number(markerSprite)
    var framesPerSecond = sprite_get_speed(markerSprite)
    if (sprite_get_speed_type(markerSprite) == spritespeed_framespergameframe) {
        framesPerSecond *= game_get_speed(gamespeed_fps)
    }
    var frame = floor(current_time / 1000 * framesPerSecond) mod frameCount
    var bobOffset = round(sin(current_time / 250) * 1.5)
    draw_sprite(markerSprite, frame, round(anchorX), round(anchorY) + bobOffset)
}
