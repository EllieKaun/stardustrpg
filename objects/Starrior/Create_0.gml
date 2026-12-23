name = ""
isActive = false
selectionStarsFrame = 0 // кадр звёзд вокруг выделенного персонажа
isTarget = false
themeColor = c_fuchsia

hp = 0
maxHp = 0
mana = 0
maxMana = 0
energy = 0
maxEnergy = 0
nextTurnEnergy = 0 // энергия от союзника в начале хода

// Заморозка анимации на паузе
pauseFrozen = false
pauseAnimSpeed = 1

// Танец при афк
idleDanceTimer = 0

// Плавная анимация полосок хп и маны
displayHp = 0
displayMana = 0
hpBarReady = false

// Характеристики 
intelligence = 0
strength = 0
guts = 0
aura = 0
resistense = 0
isEnemy = false
isPuppet = false
kind = EnemyKind.None
slotIndex = -1 
effects = []
weaknesses = []
strengths = []
effectNotifications = []
reviveCharges = 0 // запас авто-воскрешений
spriteActionRevive = ressurection
cardPlayedFrame = -1
hitFlash = 0 // сила белой вспышки при ударе, 1 -> 0
hitFlashUniform = shader_get_uniform(shHitFlash, "u_flash")
ingredients = [] // ингредиенты
parts = 0
activeIngredient = undefined // текущий ингредиент
bonusHp = 0 // Избыточное хп
deck = new Deck([])

// Исчезновение врага при смерти
disappearing = false
disappearTimer = 0
gone = false
destroyWhenGone = false // марионетку убрали из боя, удалить после растворения
dissolveMaskSampler = shader_get_sampler_index(shDissolve, "u_mask")
dissolveSpriteUV = shader_get_uniform(shDissolve, "u_spriteUV")
dissolveSpriteTrim = shader_get_uniform(shDissolve, "u_spriteTrim")
dissolveMaskUV = shader_get_uniform(shDissolve, "u_maskUV")
dissolveMaskTrim = shader_get_uniform(shDissolve, "u_maskTrim")
disappearMaskSpr = sprDisappear 

// Спрайты
actionState = StarriorStates.Idle
spriteActionIdle = sprLanaBattleIdle
spriteActionAttack = sprLanaBattleIdle
spriteActionCast = sprLanaBatlleCast
spriteActionSpell = sprLanaBattleSpell
spriteActionSpawn = noone
spriteActionDance = noone
spriteActionKO = sprLanaBattleKO

// Коллбэк
actionCallback = undefined

function actionSprite(state) {
    switch (state) {
        case StarriorStates.Attack: return spriteActionAttack
        case StarriorStates.Cast: return spriteActionCast
        case StarriorStates.Spell: return spriteActionSpell
        case StarriorStates.Spawn: return spriteActionSpawn
        case StarriorStates.Dance: return spriteActionDance
        case StarriorStates.KnockOut: return spriteActionKO
        case StarriorStates.Revive: return spriteActionRevive
    }
    return spriteActionIdle
}

function changeActionState(state, callback = undefined, spriteOverride = noone) {
    var interrupted = actionCallback
    actionState = state
    actionCallback = callback

    sprite_index = (spriteOverride != noone) ? spriteOverride : actionSprite(state)
    image_index = 0
    image_speed = (state == StarriorStates.KnockOut && image_number <= 1) ? 0 : 1

    if (!is_undefined(interrupted)) { interrupted() }
}

function finishAction() {
    var callback = actionCallback
    actionCallback = undefined
    changeActionState(StarriorStates.Idle)
    if (!is_undefined(callback)) { callback() }
}

function drawDissolving() {
    var maskFrame = clamp(floor(disappearTimer), 0, sprite_get_number(disappearMaskSpr) - 1)
    var spriteUvs = sprite_get_uvs(sprite_index, image_index)
    var maskUvs = sprite_get_uvs(disappearMaskSpr, maskFrame)
    var spriteW = sprite_get_width(sprite_index)
    var spriteH = sprite_get_height(sprite_index)
    var maskW = sprite_get_width(disappearMaskSpr)
    var maskH = sprite_get_height(disappearMaskSpr)

    shader_set(shDissolve)
    texture_set_stage(dissolveMaskSampler, sprite_get_texture(disappearMaskSpr, maskFrame))
    shader_set_uniform_f(dissolveSpriteUV, spriteUvs[0], spriteUvs[1], spriteUvs[2], spriteUvs[3])
    shader_set_uniform_f(dissolveSpriteTrim, spriteUvs[4] / spriteW, spriteUvs[5] / spriteH, spriteUvs[6], spriteUvs[7])
    shader_set_uniform_f(dissolveMaskUV, maskUvs[0], maskUvs[1], maskUvs[2], maskUvs[3])
    shader_set_uniform_f(dissolveMaskTrim, maskUvs[4] / maskW, maskUvs[5] / maskH, maskUvs[6], maskUvs[7])
    draw_self()
    shader_reset()
}

function getOriginalDeck() {
    return deck.originalDeck
}

function getCardsInHand() {
    return deck.cardsInHand
}

function getShuffeledDeck() {
    return deck.shuffeledDeck
}

function hasWeakness(weaknessType) {
    for(var i = 0; i < array_length(weaknesses); i++) {
        var weakness = weaknesses[i]
        if weakness == weaknessType {
            return true
        }
    }
    return false
}

function applyDamage(value, big = false) {
    var absorbed = min(bonusHp, value) // урон по оверхелзу
    bonusHp -= absorbed
    value -= absorbed

    hp -= value
    if (value > 0) { hitFlash = 1 }
    if (hp <= 0 && reviveCharges > 0) {
        reviveCharges -= 1
        hp = round(maxHp * REVIVE_HP_SHARE)
        array_resize(effects, 0) // удаление статусов при смерти
        changeActionState(StarriorStates.Revive, undefined)
        playSfx(HealMagic, 1, false)
    }
    if hp <= 0 && actionState != StarriorStates.KnockOut {
        changeActionState(StarriorStates.KnockOut, undefined)
    }

    // Враги и марионетки (в том числе героев) растворяются при смерти
    if (hp <= 0 && (isEnemy || isPuppet) && !disappearing && !gone) {
        disappearing = true
        disappearTimer = 0
    }
    var spawnX = irandom_range(bbox_left, bbox_right)
    var spawnY = irandom_range(bbox_top, bbox_bottom)
    drawDamageNumber(spawnX, spawnY, value, c_red, 0, big ? WEAK_SPOT_DAMAGE_TEXT_SCALE : 1, big ? loc("battle.weak") : "")
}

function applyHeal(value) {
    var healed = min(value, max(0, maxHp - hp)) // не выше максимума
    hp += healed
    var spawnX = irandom_range(bbox_left, bbox_right)
    var spawnY = irandom_range(bbox_top, bbox_bottom)
    drawDamageNumber(spawnX, spawnY, healed, c_green)
}

// Оверхелз
function applyBonusHp(value) {
    var cap = floor(maxHp * BONUS_HP_CAP_FRACTION)
    bonusHp = min(bonusHp + value, cap)
    var spawnX = irandom_range(bbox_left, bbox_right)
    var spawnY = irandom_range(bbox_top, bbox_bottom)
    drawDamageNumber(spawnX, spawnY, value, c_aqua)
}

function applyMana(value) {
    var gained = min(value, max(0, maxMana - mana)) // не выше максимума
    mana += gained
    var spawnX = irandom_range(bbox_left, bbox_right)
    var spawnY = irandom_range(bbox_top, bbox_bottom)
    drawDamageNumber(spawnX, spawnY, gained, MANA_COLOR)
}

function isKO() {
    return hp <= 0
}

// Эффект, который сработал в фазе применения урона (взрыв бомбы, авто-воскрешение)
function showTriggeredEffect(effect, scale = 1) {
    var wasSuppressed = global.suppressEffectVisual
    global.suppressEffectVisual = false
    var visualizer = showEffectNotification(effect, EffectVisualizerType.AnimationEnd, 1)
    global.suppressEffectVisual = wasSuppressed
    if (visualizer != noone) {
        visualizer.image_xscale = scale
        visualizer.image_yscale = scale
    }
}

function showEffectNotification(effect, dismissMode, duration) {
    if (global.suppressEffectVisual) { return noone } // фаза применения
    if (variable_instance_exists(effect, "sound") && effect.sound != noone) {
        playSfx(effect.sound, 1, false)
    }
    if !variable_instance_exists(effect, "sprite") { return noone }
    var visualizer = instance_create_depth(x, y, depth - 1, oEffectVisualizer)
    visualizer.sprite_index = effect.sprite
    visualizer.image_speed = 1
    visualizer.image_index = 0
    visualizer.dismissMode = dismissMode
    visualizer.target = id
    
    if (dismissMode == EffectVisualizerType.TimeBased) {
        visualizer.alarm[0] = duration * game_get_speed(gamespeed_fps)
    }
    return visualizer
}