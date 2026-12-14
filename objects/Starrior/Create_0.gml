name = ""
isActive = false
isTarget = false
themeColor = c_fuchsia

hp = 0
maxHp = 0
mana = 0
maxMana = 0
energy = 0
maxEnergy = 0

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
hitFlash = 0 // сила белой вспышки при ударе, 1 -> 0
hitFlashUniform = shader_get_uniform(shHitFlash, "u_flash")
ingredients = [] // ингредиенты
activeIngredient = undefined // текущий ингредиент
bonusHp = 0 // Избыточное хп
deck = new Deck([])

// Исчезновение врага при смерти
disappearing = false
disappearTimer = 0
gone = false
destroyWhenGone = false // марионетку убрали из боя, удалить после растворения
disappearSurf = -1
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

function changeActionState(state, callback, spriteOverride = noone) {
    actionState = state
    actionCallback = callback

    switch (actionState) {
        case StarriorStates.Idle:
            sprite_index = spriteActionIdle
        break
        case StarriorStates.Attack:
            sprite_index = spriteActionAttack
            image_index = 0
            image_speed = 1
        break
        case StarriorStates.Cast:
            sprite_index = spriteActionCast
            image_index = 0
            image_speed = 1
        break
        case StarriorStates.Spell:
            sprite_index = spriteActionSpell
            image_index = 0
            image_speed = 1
        break
        case StarriorStates.Spawn:
            sprite_index = spriteActionSpawn
            image_index = 0
            image_speed = 1
        break
        case StarriorStates.Dance:
            sprite_index = spriteActionDance
            image_index = 0
            image_speed = 1
        break
        case StarriorStates.KnockOut:
            sprite_index = spriteActionKO
            image_index = 0;
            if image_number > 1 {
                image_speed = 1
            } else {
                image_speed = 0
            }
        break
    }

    if (spriteOverride != noone) {
        sprite_index = spriteOverride
        image_index = 0
        image_speed = 1
    }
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
        var wasSuppressed = global.suppressEffectVisual
        global.suppressEffectVisual = false
        showEffectNotification(ResurrectionEffect(hphealEffect), EffectVisualizerType.TimeBased, 1)
        global.suppressEffectVisual = wasSuppressed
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
    drawDamageNumber(spawnX, spawnY, value, c_red, 0, big ? WEAK_SPOT_DAMAGE_TEXT_SCALE : 1)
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

function showEffectNotification(effect, dismissMode, duration) {
    if (global.suppressEffectVisual) { return } // фаза применения
    if (variable_instance_exists(effect, "sound") && effect.sound != noone) {
        playSfx(effect.sound, 1, false)
    }
    if !variable_instance_exists(effect, "sprite") { return }
    var visualizer = instance_create_depth(x, y, depth - 1, oEffectVisualizer)
    visualizer.sprite_index = effect.sprite
    visualizer.image_speed = 1
    visualizer.image_index = 0
    visualizer.dismissMode = dismissMode
    visualizer.target = id
    
    if (dismissMode == EffectVisualizerType.TimeBased) {
        visualizer.alarm[0] = duration * game_get_speed(gamespeed_fps)
    }
}