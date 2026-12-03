var guiWidth = display_get_gui_width()
var guiHeight = display_get_gui_height()

draw_set_color(c_black)
draw_rectangle(0, 0, guiWidth, guiHeight, false)
draw_set_color(c_white)

if (videoReady) {
    // video_draw отдаёт поверхность с кадром, рисуем её сами с сохранением пропорций
    var frame = video_draw()
    if (frame[0] == 0 && surface_exists(frame[1])) {
        var frameW = surface_get_width(frame[1])
        var frameH = surface_get_height(frame[1])
        var frameScale = min(guiWidth / frameW, guiHeight / frameH)
        draw_surface_ext(frame[1],
            (guiWidth - frameW * frameScale) / 2,
            (guiHeight - frameH * frameScale) / 2,
            frameScale, frameScale, 0, c_white, 1)
    }
} else {
    // Заглушка: видео ещё не добавлено
    draw_set_halign(fa_center)
    draw_set_valign(fa_middle)
    drawUiTextOutline(guiWidth * 0.5, guiHeight * 0.5, "No video", guiHeight * 0.1, c_black, 2, guiWidth * 0.8)
    draw_set_halign(fa_left)
    draw_set_valign(fa_top)
}

if (state == CutsceneState.AskSkip) {
    draw_set_halign(fa_center)
    draw_set_valign(fa_bottom)
    drawUiTextOutline(guiWidth * 0.5, guiHeight * 0.9, loc("cutscene.skip"), guiHeight * 0.05, c_black, 2, guiWidth * 0.8)
    draw_set_halign(fa_left)
    draw_set_valign(fa_top)
}
