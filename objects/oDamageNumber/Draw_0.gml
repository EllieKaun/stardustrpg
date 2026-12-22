draw_set_alpha(image_alpha)
draw_set_colour(color)
draw_set_font(fnPix_16)
draw_set_halign(fa_center)
draw_set_valign(fa_middle)
var textString = string(value)
var textScale = 1
if (maxWidth > 0) {
    var textWidth = string_width(textString)
    if (textWidth > maxWidth) { textScale = maxWidth / textWidth }
}
var numberScale = textScale * scale
if (label == "") {
    draw_text_transformed(x, y, textString, numberScale, numberScale, 0)
} else {
    var labelScale = numberScale * WEAK_LABEL_TEXT_SCALE
    var numberWidth = string_width(textString) * numberScale
    var labelWidth = string_width(label) * labelScale
    var gap = WEAK_LABEL_GAP * numberScale
    var startX = x - (numberWidth + gap + labelWidth) / 2
    draw_set_halign(fa_left)
    draw_text_transformed(startX, y, textString, numberScale, numberScale, 0)
    draw_set_colour(WEAK_LABEL_COLOR)
    draw_text_transformed(startX + numberWidth + gap, y, label, labelScale, labelScale, 0)
    draw_set_halign(fa_center)
}
draw_set_alpha(1)