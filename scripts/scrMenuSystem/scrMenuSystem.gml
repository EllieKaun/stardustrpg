function menuParam(params, key, defaultValue) {
    return (is_struct(params) && variable_struct_exists(params, key)) ? params[$ key] : defaultValue
}

// Пункт меню 
function MenuItem(label, iconSpr = noone, iconSelectedSpr = noone, onSelect = undefined) constructor {
    self.label = label
    self.iconSpr = iconSpr
    self.iconSelectedSpr = (iconSelectedSpr == noone) ? iconSpr : iconSelectedSpr
    self.onSelect = onSelect
    self.enabled = true
    self.valueText = undefined
    self.onChange = undefined
    self.button = false
    self.gapBefore = 0

    // Иконка с учётом состояния выделения.
    self.icon = function(isSelected) {
        return isSelected ? self.iconSelectedSpr : self.iconSpr
    }
}

// Анимированный слой
// name — подпись для заглушки
// scrollX/scrollY — скорость скролла, px/сек
// bobAmp/bobFreq — амплитуда (доля высоты) и частота (Гц) синусного покачивания по Y
// scale — оверскан слоя (1 = ровно экран); >1 не даёт краям обрезаться при бобе
// alpha — прозрачность 0..1
// tiled — растянуть на весь экран для false
// placeholderColor — цвет заглушки
function MenuLayer(spr = noone, params = {}) constructor {
    self.spr = spr
    self.name = menuParam(params, "name", "layer")
    self.scrollX = menuParam(params, "scrollX", 0)
    self.scrollY = menuParam(params, "scrollY", 0)
    self.bobAmp = menuParam(params, "bobAmp", 0)
    self.bobFreq = menuParam(params, "bobFreq", 0)
    self.scale = menuParam(params, "scale", 1)
    self.alpha = menuParam(params, "alpha", 1)
    self.tiled = menuParam(params, "tiled", false)
    self.placeholderColor = menuParam(params, "placeholderColor", make_color_rgb(20, 24, 34))
    self.time = 0 // секунды с создания
    self.ox = 0 // горизонтальный скролл

    self.update = function() {
        var deltaTime = delta_time / 1000000
        self.time += deltaTime
        self.ox += self.scrollX * deltaTime
    }

    self.draw = function(guiWidth, guiHeight) {
        var bobOffset = (self.bobAmp != 0) ? sin(self.time * self.bobFreq * 2 * pi) * self.bobAmp * guiHeight : 0
        var scrollOffsetY = self.scrollY * self.time + bobOffset

        if (self.spr == noone || !sprite_exists(self.spr)) {
            draw_set_alpha(self.alpha)
            draw_set_color(self.placeholderColor)
            draw_rectangle(0, 0, guiWidth, guiHeight, false)
            draw_set_alpha(1)
            draw_set_color(c_white)
            draw_set_halign(fa_left)
            draw_set_valign(fa_top)
            //drawUiText(6, 6, "[" + self.name + "]", gh * 0.04)
            return
        }

        var spriteWidth = sprite_get_width(self.spr)
        var spriteHeight = sprite_get_height(self.spr)

        if (self.tiled) {
            var tileOffsetX = self.ox mod spriteWidth;
            if (tileOffsetX > 0) { 
                tileOffsetX -= spriteWidth 
            }    
            var tileOffsetY = scrollOffsetY mod spriteHeight; 
            if (tileOffsetY > 0) {
                tileOffsetY -= spriteHeight
            } 
            for (var tileY = tileOffsetY; tileY < guiHeight; tileY += spriteHeight) {
                for (var tileX = tileOffsetX; tileX < guiWidth; tileX += spriteWidth) {
                    draw_sprite_ext(self.spr, 0, tileX, tileY, 1, 1, 0, c_white, self.alpha)
                }
            }
        } else {
            // Растянуть с оверсканом и центрированием, чтобы боб не оголял края.
            var scaledWidth = guiWidth * self.scale
            var scaledHeight = guiHeight * self.scale
            var baseX = (guiWidth - scaledWidth) * 0.5 + self.ox
            var baseY = (guiHeight - scaledHeight) * 0.5 + scrollOffsetY

            var visLeft = max(baseX, 0)
            var visTop = max(baseY, 0)
            var visRight = min(baseX + scaledWidth, guiWidth)
            var visBottom = min(baseY + scaledHeight, guiHeight)
            if (visRight <= visLeft || visBottom <= visTop) { return }

            var scaleX = scaledWidth / spriteWidth
            var scaleY = scaledHeight / spriteHeight
            draw_sprite_part_ext(self.spr, 0,
                (visLeft - baseX) / scaleX, (visTop - baseY) / scaleY,
                (visRight - visLeft) / scaleX, (visBottom - visTop) / scaleY,
                visLeft, visTop, scaleX, scaleY, c_white, self.alpha)
        }
    }
}

// Контроллер меню 
// items — массив MenuItem. config (опц.): расположение/вид в ДОЛЯХ экрана:
// anchorX — точка привязки по X (0..1)
// startY — верх списка по Y (0..1)
// spacing — шаг между пунктами (доля высоты)
// textH — высота текста (доля высоты)
// iconGap — отступ иконка↔текст (доля высоты)
// halign — fa_left/fa_center/fa_right (выравнивание группы "иконка+текст")
// colNormal/colSelect/colDisabled — цвета
// wrap — зацикливать навигацию (true)
function Menu(items, config = {}) constructor {
    self.items = items
    self.index = 0
    self.wrap = menuParam(config, "wrap", true)
    self.anchorX = menuParam(config, "anchorX", 0.5)
    self.startY = menuParam(config, "startY", 0.45)
    self.spacing = menuParam(config, "spacing", 0.10)
    self.textH = menuParam(config, "textH", 0.055)
    self.iconGap = menuParam(config, "iconGap", 0.02)
    self.halign = menuParam(config, "halign", fa_center)
    self.colNormal = menuParam(config, "colNormal", c_white)
    self.colSelect = menuParam(config, "colSelect", c_yellow)
    self.colDisabled = menuParam(config, "colDisabled", make_color_rgb(120, 120, 130))
    self.outline = menuParam(config, "outline", 0)
    self.outlineColor = menuParam(config, "outlineColor", c_black)

    self.buttonW = menuParam(config, "buttonW", 0.3)
    self.buttonH = menuParam(config, "buttonH", 0.065)
    self.colButtonText = menuParam(config, "colButtonText", c_black)

    self.hitRects = []   // { x, y, w, h, index } в GUI-координатах, заполняется в draw
    self.arrowRects = [] // { x, y, w, h, index, direction } стрелки пунктов со значением

    // навигация
    self.moveBy = function(direction) {
        var itemCount = array_length(self.items)
        if (itemCount == 0) { return }
        var navIndex = self.index
        repeat (itemCount) { // перескакиваем выключенные пункты
            navIndex += direction
            if (self.wrap) { navIndex = (navIndex + itemCount) mod itemCount }
            else { navIndex = clamp(navIndex, 0, itemCount - 1) }
            if (self.items[navIndex].enabled) { break }
        }
        self.index = navIndex
    }
    self.moveNext = function() { 
        self.moveBy(1) 
    }
    self.movePrev = function() { 
        self.moveBy(-1) 
    }
    self.current = function() { 
        return self.items[self.index] 
    }

    self.confirm = function() {
        if (array_length(self.items) == 0) { 
            return false 
        }
        var item = self.current()
        if (!item.enabled) { return false }
        if (item.onSelect != undefined) { 
            item.onSelect(item) 
        }
        return true
    }

    self.change = function(itemIndex, direction) {
        var item = self.items[itemIndex]
        if (!item.enabled || item.onChange == undefined) { return }
        self.index = itemIndex
        item.onChange(item, direction)
    }

    // Возвращает true, если пункт подтверждён.
    self.handleInput = function(mouseX, mouseY, mouseMoved, mouseClicked) {
        if (keyboard_check_pressed(vk_up) || keyboard_check_pressed(ord("W"))) { 
            self.movePrev() 
        }
        if (keyboard_check_pressed(vk_down) || keyboard_check_pressed(ord("S"))) { 
            self.moveNext() 
        }
        if (array_length(self.items) > 0 && self.current().onChange != undefined) {
            if (keyboard_check_pressed(vk_left) || keyboard_check_pressed(ord("A"))) { 
                self.change(self.index, -1) 
            }
            if (keyboard_check_pressed(vk_right) || keyboard_check_pressed(ord("D"))) { 
                self.change(self.index, 1) 
            }
        }

        var confirmed = false
        if (keyboard_check_pressed(vk_enter) || keyboard_check_pressed(vk_space)) { 
            confirmed = self.confirm() 
        }

        for (var arrowIndex = 0; arrowIndex < array_length(self.arrowRects); arrowIndex++) {
            var arrowRect = self.arrowRects[arrowIndex]
            if (pointInRect(mouseX, mouseY, arrowRect.x, arrowRect.y, arrowRect.w, arrowRect.h)) {
                if (self.items[arrowRect.index].enabled) {
                    if (mouseMoved) { 
                        self.index = arrowRect.index 
                    }
                    if (mouseClicked) { 
                        self.change(arrowRect.index, arrowRect.direction) 
                    }
                }
                return confirmed
            }
        }

        for (var rectIndex = 0; rectIndex < array_length(self.hitRects); rectIndex++) {
            var hitRect = self.hitRects[rectIndex]
            if (pointInRect(mouseX, mouseY, hitRect.x, hitRect.y, hitRect.w, hitRect.h)) {
                if (self.items[hitRect.index].enabled) {
                    if (mouseMoved) {
                        self.index = hitRect.index 
                    }
                    if (mouseClicked) { 
                        self.index = hitRect.index
                        confirmed = self.confirm() 
                    }
                }
                break
            }
        }
        return confirmed
    }

    self.drawText = function(textX, textY, text, textScale, textColor) {
        draw_set_color(textColor)
        if (self.outline > 0) {
            drawTextTransformedOutline(
                textX, 
                textY, 
                text, 
                textScale, 
                0, 
                textColor, 
                self.outlineColor, 
                max(1, round(textScale * self.outline))
            )
        } else {
            draw_text_transformed(textX, textY, text, textScale, textScale, 0)
        }
    }

    self.draw = function(guiWidth, guiHeight) {
        self.hitRects = []
        self.arrowRects = []

        var textPx = guiHeight * self.textH
        var stepPx = guiHeight * self.spacing
        var iconPx = textPx * 1.15
        var gapPx  = guiHeight * self.iconGap
        var anchorPixelX = guiWidth * self.anchorX
        var startPixelY = guiHeight * self.startY
        var extraGapPx = 0

        draw_set_valign(fa_middle)
        draw_set_halign(fa_left)
        draw_set_font(uiFont())

        for (var itemIndex = 0; itemIndex < array_length(self.items); itemIndex++) {
            var item = self.items[itemIndex]
            var isSel = (itemIndex == self.index)
            extraGapPx += item.gapBefore * guiHeight
            var itemY = startPixelY + itemIndex * stepPx + extraGapPx
            var textColor = !item.enabled ? self.colDisabled : (isSel ? self.colSelect : self.colNormal)

            if (item.button) {
                var buttonW = guiHeight * self.buttonW
                var buttonH = guiHeight * self.buttonH
                var buttonX = anchorPixelX - buttonW / 2
                var buttonY = itemY - buttonH / 2
                if (isSel && item.enabled) {
                    drawStretchedOutline(sprDialogButton, buttonX, buttonY, buttonW, buttonH, self.colSelect, max(2, round(guiHeight / 270)))
                }
                draw_sprite_stretched_ext(sprDialogButton, 0, buttonX, buttonY, buttonW, buttonH, c_white, item.enabled ? 1 : 0.5)
                var buttonScale = uiTextScale(item.label, buttonH * 0.6, buttonW * 0.85)
                draw_set_halign(fa_center)
                draw_set_color(item.enabled ? self.colButtonText : self.colDisabled)
                draw_text_transformed(anchorPixelX, itemY, item.label, buttonScale, buttonScale, 0)
                draw_set_halign(fa_left)
                array_push(self.hitRects, { 
                    x: buttonX,
                    y: buttonY, 
                    w: buttonW, 
                    h: buttonH, 
                    index: itemIndex })
                continue
            }

            if (item.onChange != undefined) {
                var labelText = item.label + ": "
                var valueText = " " + string(item.valueText ?? "") + " "
                var rowScale = uiTextScale(labelText + "<" + valueText + ">", textPx, guiWidth)
                var labelW = string_width(labelText) * rowScale
                var arrowW = string_width("<") * rowScale
                var valueW = string_width(valueText) * rowScale
                var rowW = labelW + arrowW * 2 + valueW
                var rowLeft
                switch (self.halign) {
                    case fa_center: rowLeft = anchorPixelX - rowW / 2; break
                    case fa_right: rowLeft = anchorPixelX - rowW; break
                    default: rowLeft = anchorPixelX; break
                }
                var leftArrowX = rowLeft + labelW
                var rightArrowX = leftArrowX + arrowW + valueW
                self.drawText(rowLeft, itemY, labelText, rowScale, textColor)
                self.drawText(leftArrowX, itemY, "<", rowScale, textColor)
                self.drawText(leftArrowX + arrowW, itemY, valueText, rowScale, textColor)
                self.drawText(rightArrowX, itemY, ">", rowScale, textColor)

                var arrowHitW = max(arrowW * 2, textPx)
                array_push(self.arrowRects,
                    { x: leftArrowX + arrowW / 2 - arrowHitW / 2, 
                    y: itemY - stepPx / 2, 
                    w: arrowHitW, h: stepPx, 
                    index: itemIndex, 
                    direction: -1 },
                    { x: rightArrowX + arrowW / 2 - arrowHitW / 2, 
                    y: itemY - stepPx / 2, 
                    w: arrowHitW,
                    h: stepPx, 
                    index: itemIndex, 
                    direction: 1 })
                array_push(self.hitRects, { 
                    x: rowLeft,
                    y: itemY - stepPx / 2, 
                    w: rowW, 
                    h: stepPx, 
                    index: itemIndex })
                continue
            }

            var icon = item.icon(isSel)
            var hasIcon = (icon != noone && sprite_exists(icon))

            var tScale = uiTextScale(item.label, textPx, guiWidth)
            var textW = string_width(item.label) * tScale
            var iconW = hasIcon ? iconPx : 0
            var groupW = iconW + (hasIcon ? gapPx : 0) + textW

            var left
            switch (self.halign) {
                case fa_center:
                    left = anchorPixelX - groupW / 2
                    break
                case fa_right:
                    left = anchorPixelX - groupW
                    break
                default:
                    left = anchorPixelX
                    break
            }

            // иконка
            if (hasIcon) {
                var iconScale = iconPx / max(sprite_get_width(icon), sprite_get_height(icon))
                draw_sprite_ext(icon, 0, left, itemY - iconPx / 2, iconScale, iconScale, 0, c_white, 1)
            }

            // текст
            var labelX = left + (hasIcon ? iconW + gapPx : 0)
            self.drawText(labelX, itemY, item.label, tScale, textColor)

            array_push(self.hitRects, { x: left, y: itemY - stepPx / 2, w: groupW, h: stepPx, index: itemIndex })
        }

        draw_set_halign(fa_left)
        draw_set_valign(fa_top)
        draw_set_color(c_white)
    }
}

//// Помощник композиции слоёв 
// Единый порядок отрисовки сцены меню
function menuDrawScene(backLayers, foreLayers, menu, itemsAboveForeground, guiWidth, guiHeight) {
    for (var layerIndex = 0; layerIndex < array_length(backLayers); layerIndex++) backLayers[layerIndex].draw(guiWidth, guiHeight)
    if (!itemsAboveForeground && menu != undefined) { menu.draw(guiWidth, guiHeight) }
    for (var layerIndex = 0; layerIndex < array_length(foreLayers); layerIndex++) foreLayers[layerIndex].draw(guiWidth, guiHeight)
    if (itemsAboveForeground && menu != undefined) { menu.draw(guiWidth, guiHeight) }
}

// Обновление анимации всех слоёв сцены (вызывать в Step)
function menuUpdateLayers(backLayers, foreLayers) {
    for (var layerIndex = 0; layerIndex < array_length(backLayers); layerIndex++) backLayers[layerIndex].update()
    for (var layerIndex = 0; layerIndex < array_length(foreLayers); layerIndex++) foreLayers[layerIndex].update()
}

// GUI-слой в аспекте 16:9
function menuEnsureCrispGui() {
    if (instance_exists(Battle)) { 
        setCrispGui(guiBaseWidth(), guiBaseHeight()) 
    } else { 
        setCrispGui(320, 180) 
    }
}

// Возвращает список разрешений экрана, не превышающих размер дисплея
function menuGetResolutions() {
    var all_res = [
        [1280, 720],
        [1600, 900],
        [1920, 1080],
        [2560, 1440],
        [3840, 2160]
    ]
    var valid_res = []
    var displayWidth = display_get_width()
    var displayHeight = display_get_height()
    
    // Если по какой-то причине дисплей не определен
    if (displayWidth == 0 || displayHeight == 0) {
        return all_res
    }
    
    for (var resIndex = 0; resIndex < array_length(all_res); resIndex++) {
        if (all_res[resIndex][0] <= displayWidth && all_res[resIndex][1] <= displayHeight) {
            array_push(valid_res, all_res[resIndex])
        }
    }
    
    // Оставляем хотя бы одно разрешение на случай ошибок
    if (array_length(valid_res) == 0) {
        array_push(valid_res, all_res[0])
    }
    
    return valid_res
}

// Применить режим окна: фуллскрин, либо оконный размер с центрированием
function applyWindowMode(winW, winH, fullscreen) {
    if (fullscreen) {
     
        window_enable_borderless_fullscreen(true)
        window_set_fullscreen(true)
        return
    }
    window_set_fullscreen(false)
    // оконный размер не больше рабочего стола
    var displayWidth = display_get_width(), displayHeight = display_get_height()
    winW = min(winW, displayWidth)
    winH = min(winH, displayHeight)
    window_set_size(winW, winH)
    window_set_position((displayWidth - winW) div 2, max(0, (displayHeight - winH) div 2))
}

function appSurfaceSyncToWindow() {
    var drawRect = application_get_position()
    var targetW = drawRect[2] - drawRect[0]
    var targetH = drawRect[3] - drawRect[1]
    if (targetW <= 0 || targetH <= 0) { return }
    if (surface_get_width(application_surface) != targetW || surface_get_height(application_surface) != targetH) {
        surface_resize(application_surface, targetW, targetH)
    }
}

#macro VSYNC_RESTORE_DELAY_MS 300

// После скриншота или alt-tab вывод застревает в режиме с задержкой, выключение и включение vsync его сбрасывает
function displayRecoverOnFocus() {
    if (!variable_global_exists("windowHadFocus")) {
        global.windowHadFocus = window_has_focus()
        global.vsyncRestoreAt = -1
    }
    if (global.vsyncRestoreAt >= 0 && current_time >= global.vsyncRestoreAt) {
        global.vsyncRestoreAt = -1
        display_reset(0, true)
    }
    var hasFocus = window_has_focus()
    if (hasFocus && !global.windowHadFocus) {
        display_reset(0, false)
        global.vsyncRestoreAt = current_time + VSYNC_RESTORE_DELAY_MS
    }
    global.windowHadFocus = hasFocus
}

// Применяет настройки дисплея при старте
function initDisplaySettings() {
    if (variable_global_exists("displayModeReady")
         && global.displayModeReady) { 
        return
    }
    global.displayModeReady = true
    
    ini_open("settings.ini")
    var resolutionIndex = ini_read_real("Display", "ResolutionIndex", 2)
    var fullscreen = ini_read_real("Display", "Fullscreen", 1)
    ini_close()

    var resolutions = menuGetResolutions()
    resolutionIndex = min(resolutionIndex, array_length(resolutions) - 1)
    if (resolutionIndex >= 0) {
        applyWindowMode(resolutions[resolutionIndex][0], 
        resolutions[resolutionIndex][1], 
        fullscreen)
    }
    global.displayFullscreen = fullscreen
}

//// Логотип в главном меню: надписи LANA и VIV на общем холсте, каждая качается и наклоняется в своём ритме

#macro MENU_TITLE_HEIGHT 0.26 // высота логотипа (доля высоты экрана)
#macro MENU_TITLE_BOB 1.5 // размах покачивания вверх-вниз, в пикселях арта
#macro MENU_TITLE_TILT 3 // наибольший наклон, градусы

function drawMenuTitlePart(sprite, canvasLeft, canvasTop, titleScale, bobPeriod, tiltPeriod, phase) {
    var time = current_time / 1000
    var bob = sin(time * 2 * pi / bobPeriod + phase) * MENU_TITLE_BOB * titleScale
    var tilt = sin(time * 2 * pi / tiltPeriod + phase * 1.7) * MENU_TITLE_TILT
    var partX = canvasLeft + sprite_get_xoffset(sprite) * titleScale
    var partY = canvasTop + sprite_get_yoffset(sprite) * titleScale + bob
    draw_sprite_ext(sprite, 0, round(partX), round(partY), titleScale, titleScale, tilt, c_white, 1)
}

function drawMenuTitleLogo(centerX, centerY, height) {
    var titleScale = height / sprite_get_height(sprTitleLana)
    var canvasLeft = centerX - sprite_get_width(sprTitleLana) * titleScale * 0.5
    var canvasTop = centerY - height * 0.5
    drawMenuTitlePart(sprTitleLana, canvasLeft, canvasTop, titleScale, 2.4, 3.1, 0)
    drawMenuTitlePart(sprTitleViv, canvasLeft, canvasTop, titleScale, 2.9, 2.6, 1.9)
}
