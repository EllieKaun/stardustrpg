if (!open) { exit }

guiSyncCrisp()
layoutPanels()

var screenWidth = display_get_gui_width()
var screenHeight = display_get_gui_height()
var margin = screenWidth * 0.012

// Фон магазина
drawScreenDim(0.5)
draw_sprite_stretched(ShopBg1, 0, 0, 0, screenWidth, screenHeight)
draw_sprite_stretched(ShopBg2, 0, 0, 0, screenWidth, screenHeight)

// Список товаров
shopPanel.draw()

// Баннер по центру
draw_sprite_stretched(BigShopSignboard, 0, bannerX, bannerY, bannerW, signHeight)

// подпись на баннере
draw_set_font(uiFont())
draw_set_halign(fa_center)
draw_set_valign(fa_middle)
draw_set_color(c_white)

var shopTitle = loc("shop.title")
var titleScale = uiTextScale(shopTitle, signHeight * 0.6, bannerW * 0.7)
draw_text_transformed(bannerX + bannerW * 0.5, bannerY + signHeight * 0.47, shopTitle, titleScale, titleScale, 0)

// Головы
var headCY = bannerY + signHeight * 0.5
var headInset = headW * 0.12
// левая 
draw_sprite_ext(TurnstarHead, 0, bannerX - headInset, headCY,
    headW / sprite_get_width(TurnstarHead), headH / sprite_get_height(TurnstarHead), 0, c_white, 1)
// правая 
draw_sprite_ext(TurnstarHead, 0, bannerX + bannerW + headInset, headCY,
    -headW / sprite_get_width(TurnstarHead), headH / sprite_get_height(TurnstarHead), 0, c_white, 1)

// Счётчик монет
var coinH = signHeight * 0.55
var balanceLeft = screenWidth * 0.75
drawPriceTag(balanceLeft, bannerY + (signHeight - coinH) * 0.5, screenWidth - margin - balanceLeft, coinH, getGold(), { align: fa_right })

draw_set_halign(fa_left)
draw_set_valign(fa_top)
draw_set_color(c_white)
