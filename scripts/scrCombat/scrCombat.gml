function cloneEffect(effect) {
    var copy = {}
    var names = variable_struct_get_names(effect)
    for (var nameIndex = 0; nameIndex < array_length(names); nameIndex++) {
        variable_struct_set(copy, names[nameIndex], variable_struct_get(effect, names[nameIndex]))
    }
    return copy
}

// Поле эффекта или undefined, если его нет
function effectField(effect, fieldName) {
    return variable_instance_exists(effect, fieldName)
        ? variable_struct_get(effect, fieldName)
        : undefined
}

// Считаем эффекты одинаковыми, если совпадает тип и уточнения:
// статус (Burn/Freeze...), модификатор баффа/дебаффа, цель временной слабости
function effectsMatch(effectA, effectB) {
    if (effectField(effectA, "type") != effectField(effectB, "type")) { return false }
    if (effectField(effectA, "statusName") != effectField(effectB, "statusName")) { return false }
    if (effectField(effectA, "buffType") != effectField(effectB, "buffType")) { return false }
    if (effectField(effectA, "weakness") != effectField(effectB, "weakness")) { return false }
    return true
}

// Сила эффекта числом или undefined, если у эффекта её нет
function effectPower(effect) {
    var amount = effectField(effect, "value")
    if (is_method(amount)) { amount = amount() }
    return is_real(amount) ? amount : undefined
}

// Если такой же эффект уже наложен — оставляем большую силу и большую длительность
// justApplied=true — эффект наложен в текущем ходу
function refreshOrPushEffect(target, effect) {
    var effects = target.effects
    for (var effectIndex = 0; effectIndex < array_length(effects); effectIndex++) {
        if (effectsMatch(effects[effectIndex], effect)) {
            var current = effects[effectIndex]
            if (variable_instance_exists(effect, "duration")) {
                current.duration = max(effectField(current, "duration") ?? 0, effect.duration)
            }
            var newPower = effectPower(effect)
            if (newPower != undefined && newPower > (effectPower(current) ?? 0)) {
                current.value = effect.value
            }
            effects[effectIndex].justApplied = true
            effects[effectIndex].foesActed = false
            return effects[effectIndex]
        }
    }
    var applied = cloneEffect(effect)
    applied.justApplied = true
    applied.foesActed = false
    array_push(effects, applied)
    return applied
}

// Защитный эффект нужен в ход противника, поэтому его длительность считается в раундах атак противника
function effectIsDefensive(effect) {
    switch (effect.type) {
        case EffectTypes.Provoke:
        case EffectTypes.IgnoreWeakness:
            return true
        case EffectTypes.Buff:
            return effect.buffType == ModifiersToBuff.PhysicalProtection
                || effect.buffType == ModifiersToBuff.MagicalProtection
                || effect.buffType == ModifiersToBuff.AnyProtection
    }
    return false
}

// списать ход у защитных эффектов, которые уже пережили ход противника
function updateDefensiveEffects(character) {
    var effects = character.effects
    for (var effectIndex = array_length(effects) - 1; effectIndex >= 0; effectIndex--) {
        var effect = effects[effectIndex]
        if (!effectIsDefensive(effect) || !(effect[$ "foesActed"] ?? false)) { continue }
        effect.duration -= 1
        if (effect.duration <= 0) { array_delete(effects, effectIndex, 1) }
    }
}

// шанс наложения статуса на цель: базовый + бонус, если цель слаба к этому статусу 
function effectChanceFor(target, effect) {
    if (!variable_instance_exists(effect, "chance")) { return 1 } 
    if (checkIfHasStrengths(target, effect)) { return 0 }
    var chance = effect.chance
    if (checkIfHasWeaknesses(target, effect)) { chance = 1 }
    return clamp(chance, 0, 1)
}

function casterIsIgnited(caster) {
    if (caster == undefined || caster == noone) { return false }
    if (!variable_instance_exists(caster, "isIgnited")) { return false }
    return caster.isIgnited && variable_instance_exists(caster, "igniteEffectChance")
}

function effectChanceForCaster(caster, target, effect) {
    if (!variable_instance_exists(effect, "chance")) { return 1 }
    if (checkIfHasStrengths(target, effect)) { return 0 }
    var base = casterIsIgnited(caster) ? caster.igniteEffectChance : effect.chance
    if (checkIfHasWeaknesses(target, effect)) {
        base = 1
    }
    if (caster.activeIngredient == Ingredient.Leaf) {
        base += INGREDIENT_STATUS_CHANCE_BONUS
    }
    return clamp(base, 0, 1)
}

function effectApplyStatus(effect, caster, targets) {
    var prob = random(1)
    var ignited = variable_instance_exists(effect, "chance") && casterIsIgnited(caster)
    var anyProc = false

    // Лист удлиняет эффект
    if (caster.activeIngredient == Ingredient.Leaf && variable_instance_exists(effect, "duration")) {
        effect = cloneEffect(effect)
        effect.duration += 1
    }
    // Цветок усиливает лечение со временем так же, как мгновенное
    if (caster.activeIngredient == Ingredient.Flower && effect.type == EffectTypes.Heal) {
        effect = cloneEffect(effect)
        effect.value = round(effect.value * INGREDIENT_HEAL_MULT)
    }

    if (is_array(targets)) {
        for(var targetIndex = 0; targetIndex < array_length(targets); targetIndex++) {
            if (targets[targetIndex].isKO()) { continue } // на павших статусы не вешаем
            if (prob <= effectChanceForCaster(caster, targets[targetIndex], effect)) {
                anyProc = true
                var applied = refreshOrPushEffect(targets[targetIndex], effect)
                runOnApply(applied, caster, targets[targetIndex])
                if variable_instance_exists(targets[targetIndex], "showEffectNotification") {
                    targets[targetIndex].showEffectNotification(applied, EffectVisualizerType.TimeBased, 1)
                }
            }
        }
    } else {
        if (!targets.isKO() && prob <= effectChanceForCaster(caster, targets, effect)) {
            anyProc = true
            var applied = refreshOrPushEffect(targets, effect)
            runOnApply(applied, caster, targets)
            if variable_instance_exists(targets, "showEffectNotification") {
                targets.showEffectNotification(applied, EffectVisualizerType.TimeBased, 1)
            }
        }
    }

    if (ignited) {
        caster.igniteEffectChance = anyProc ? 0.1 : min(1, caster.igniteEffectChance * 1.5)
    }
}

// Мгновенный эффект: вызываем onInstant обработчика и сбрасываем выбор цели
function executeEffect(effect, caster, targets) {
    runInstant(effect, caster, targets)
    selectedTargetNumber = -1
    selectedTarget = noone
    changeBattleState(BattleStates.AfterPlayChecks)
}

// Сила к стихии/статусу входящего эффекта
function checkIfHasStrengths(target, effect) {
    if (variable_instance_exists(effect, "statusName")
        && array_contains(target.strengths, effect.statusName)) {
        return true
    }
    if (variable_instance_exists(effect, "weaknessElement")
        && array_contains(target.strengths, effect.weaknessElement)) {
        return true
    }
    return false
}

// Слабость к стихии/статусу входящего эффекта
function damageTypeToWeaknessModifier(damageType) {
    switch (damageType) {
        case DamageTypes.Physical: return ModifiersToBuff.PhysicalDamage
        case DamageTypes.Magical:  return ModifiersToBuff.MagicalDamage
    }
    return undefined
}

function checkIfHasWeaknesses(target, effect) {
    if checkIfHasEffectType(target, EffectTypes.IgnoreWeakness) { return false }
    if (variable_instance_exists(effect, "statusName")
        && array_contains(target.weaknesses, effect.statusName)) {
        return true
    }
    if (variable_instance_exists(effect, "weaknessElement")
        && array_contains(target.weaknesses, effect.weaknessElement)) {
        return true
    }
    if (variable_instance_exists(effect, "damageType")) {
        var weaknessMod = damageTypeToWeaknessModifier(effect.damageType)
        if (weaknessMod != undefined) {
            var effects = target.effects
            for(var effectIndex = 0; effectIndex < array_length(effects); effectIndex++) {
                var currentEffect = effects[effectIndex]
                if (currentEffect.type == EffectTypes.CreateTemporaryWeakness
                    && currentEffect.weakness == weaknessMod) {
                    return true
                }
            }
        }
    }
    return false
}

// Находится ли цель в состоянии, к которому она слаба
// Насколько слабость к статусу усиливает: шанс наложения (доля от базового) и получаемый урон в этом состоянии
function weaknessProfile(statusName) {
    switch (statusName) {
        case StatusNames.Stun: return { chance: 1, stateDamage: 0.1 }
        case StatusNames.Bomb: return { chance: 1, stateDamage: 0 }
        case StatusNames.Freeze: return { chance: 0.5, stateDamage: 0.5 }
        case StatusNames.Burn: return { chance: 0.5, stateDamage: 0.5 }
    }
    return { chance: 1, stateDamage: WEAKNESS_DAMAGE_MODIFIER }
}

// Бонус к получаемому урону, пока цель в состоянии, к которому слаба
function weakStateDamageBonus(target) {
    if checkIfHasEffectType(target, EffectTypes.IgnoreWeakness) { return 0 }
    var bonus = 0
    var effects = target.effects
    for (var effectIndex = 0; effectIndex < array_length(effects); effectIndex++) {
        var effect = effects[effectIndex]
        if (variable_instance_exists(effect, "statusName")
            && array_contains(target.weaknesses, effect.statusName)) {
            bonus = max(bonus, weaknessProfile(effect.statusName).stateDamage)
        }
    }
    return bonus
}

function checkIfWeakStateActive(target) {
    if checkIfHasEffectType(target, EffectTypes.IgnoreWeakness) { return false }
    var effects = target.effects
    for (var effectIndex = 0; effectIndex < array_length(effects); effectIndex++) {
        var effect = effects[effectIndex]
        if (variable_instance_exists(effect, "statusName")
            && array_contains(target.weaknesses, effect.statusName)) {
            return true
        }
    }
    return false
}

function weakSpotImpactPortrait(caster) {
    if (caster == noone || !instance_exists(caster)) { return noone }
    if (!variable_instance_exists(caster, "weakSpotImpactSprite")) { return noone }
    var sprite = caster.weakSpotImpactSprite
    if (sprite == noone || !sprite_exists(sprite)) { return noone }
    return sprite
}

function isWeakSpotHit(target, effect) {
    return checkIfHasWeaknesses(target, effect) || checkIfWeakStateActive(target)
}

// Запомнить слабости врага, совпавшие с текущим попаданием
function discoverWeaknessesOnHit(target, effect) {
    if (!variable_instance_exists(target, "kind")) { return }
    for (var i = 0; i < array_length(target.weaknesses); i++) {
        var wakness = target.weaknesses[i]
        var matched = (variable_instance_exists(effect, "statusName") && effect.statusName == wakness)
            || (variable_instance_exists(effect, "weaknessElement") && effect.weaknessElement == wakness)
        if (!matched) {
            var effects = target.effects
            for (var e = 0; e < array_length(effects); e++) {
                if (variable_instance_exists(effects[e], "statusName") && effects[e].statusName == wakness) {
                    matched = true
                    break
                }
            }
        }
        if (matched) { 
            markWeaknessDiscovered(target.kind, wakness) 
        }
    }
}

// Карта поиска
function revealRandomWeakness(target) {
    if (!variable_instance_exists(target, "kind")) { return undefined }
    var hidden = []
    for (var i = 0; i < array_length(target.weaknesses); i++) {
        if (!weaknessIsDiscovered(target.kind, target.weaknesses[i])) {
            array_push(hidden, target.weaknesses[i])
        }
    }
    if (array_length(hidden) == 0) { return undefined }
    var revealed = hidden[irandom(array_length(hidden) - 1)]
    markWeaknessDiscovered(target.kind, revealed)
    return revealed
}

function cardWeakSpotTarget(card, targets) {
    if (!cardDealsInstantDamage(card)) { return noone }
    var list = is_array(targets) ? targets : [targets]
    for (var t = 0; t < array_length(list); t++) {
        var target = list[t]
        if (!instance_exists(target) || target.isKO()) { continue }
        if (cardCarriesWeakStatus(card, target)) { return target }
    }
    return noone
}

function cardDealsInstantDamage(card) {
    var effects = card.effects
    for (var e = 0; e < array_length(effects); e++) {
        var effect = effects[e]
        if (effect[$ "type"] == EffectTypes.Damage && effect[$ "timing"] == Timing.Instant) { return true }
    }
    return false
}

// Карта накладывает статус, к которому цель слаба (огонь по Листку, оглушение по Кракеру)
function cardCarriesWeakStatus(card, target) {
    var effects = card.effects
    for (var e = 0; e < array_length(effects); e++) {
        if (checkIfHasWeaknesses(target, effects[e])) { return true }
    }
    return false
}

// Лимит урона врагов по герою: до победы над марионеткой, не в аркаде
function enemyDamageCapActive() {
    return !isBossDefeated() && !arcadeIsActive()
}

function capEnemyDamageToHero(caster, target, damage) {
    if (!enemyDamageCapActive()) { return damage }
    if (caster == undefined || caster == noone || !caster.isEnemy) { return damage }
    if (target == undefined || target == noone || target.isEnemy) { return damage }
    return min(damage, ENEMY_DAMAGE_CAP)
}

function executeDamageEffect(
    effect,
    caster,
    targets
) {
    var damageType = effect.damageType

    //// Чистый урон
    if (damageType == DamageTypes.True) {
        var trueDamamge = is_method(effect.value) ? effect.value() : effect.value
        if (is_array(targets)) {
            for (var i = 0; i < array_length(targets); i++) {
                if (!targets[i].isKO()) {
                    targets[i].applyDamage(capEnemyDamageToHero(caster, targets[i], trueDamamge))
                    targets[i].showEffectNotification(effect, EffectVisualizerType.AnimationEnd, 1)
                }
            }
        } else if (!targets.isKO()) {
            targets.applyDamage(capEnemyDamageToHero(caster, targets, trueDamamge))
            targets.showEffectNotification(effect, EffectVisualizerType.AnimationEnd, 1)
        }
        return
    }
    
    ///// Физический магический урон
    if (variable_instance_exists(effect, "statusName")
        && effect.statusName == StatusNames.Bomb
        && random(1) > effectChanceForCaster(caster, targets, effect)) {
        return
    }

    var cardMultiplier = is_method(effect.value) ? effect.value() : effect.value

    // Характеристика кастера + баффы и дебаффы атаки
    // Итоговый урон = характеристика * множитель карты
    var casterStat, attackModifier
    if (damageType == DamageTypes.Physical) {
        casterStat = caster.strength
        attackModifier = ModifiersToBuff.PhysicalDamage
    } else {
        casterStat = caster.intelligence
        attackModifier = ModifiersToBuff.MagicalDamage
    }
    var attackBuff = checkIfHasBuff(caster, EffectTypes.Buff,   attackModifier)
    var attackDebuff = checkIfHasBuff(caster, EffectTypes.Debuff, attackModifier)
    if (attackBuff != undefined && is_real(attackBuff.value)) { casterStat += attackBuff.value }
    if (attackDebuff != undefined && is_real(attackDebuff.value)) { casterStat -= attackDebuff.value }
        
    casterStat += handAuraBonus(caster, attackModifier)
    if (!is_real(casterStat)) { casterStat = 0 }
    casterStat = max(casterStat, 0)

    var damage = cardMultiplier * casterStat
    if (caster.activeIngredient == Ingredient.Mushroom) { 
        damage *= INGREDIENT_DAMAGE_MULT 
    }
    damage *= handScalingMultiplier(effect, caster)
    
    // Ослабление кастера
    if (checkIfHasEffectType(caster, EffectTypes.Weakening)) { damage *= 0.9 }

    // Модификация на стороне ЦЕЛИ: защита (+ баффы и дебаффы), слабости и сопротивления
    damage = mitigateDamage(targets, effect, damage)
    if (checkIfHasEffectType(targets, EffectTypes.Deflect)) {
        reduceOrRemoveEffectType(targets, EffectTypes.Deflect)
        caster.applyDamage(damage * 2)
        return
    }
    show_debug_message("damage " + string(damage) )
    var weakSpotHit = isWeakSpotHit(targets, effect)
    if (weakSpotHit) { discoverWeaknessesOnHit(targets, effect) }
    targets.applyDamage(capEnemyDamageToHero(caster, targets, damage), weakSpotHit)
    if (effect[$ "showOnTrigger"] ?? false) { targets.showTriggeredEffect(effect, BOMB_BLAST_SCALE) }
    else { targets.showEffectNotification(effect, EffectVisualizerType.AnimationEnd, 1) }
    // Колба цветок + гриб
    if (variable_struct_exists(effect, "lifesteal")) {
        var stolen  = round(damage * effect.lifesteal)
        var missing = caster.maxHp - caster.hp
        caster.applyHeal(min(stolen, missing))
        if (stolen > missing) { caster.applyBonusHp(stolen - missing) }
    }
    if variable_instance_exists(effect, "chance")
       && variable_instance_exists(effect, "statusName") {
        var prob = random(1)
        var vampChance = effect.chance
        if (caster.activeIngredient == Ingredient.Leaf) { vampChance += INGREDIENT_STATUS_CHANCE_BONUS }
        if effect.statusName == StatusNames.Vampirism
           && prob <= vampChance {
            caster.applyHeal(round(damage * 0.2))
        }
    }
    show_debug_message("executeDamageEffect")
}

function executeRemoveStatus(target, status) {
    var effects = target.effects
    for(var effectIndex = 0; effectIndex < array_length(effects); effectIndex++) {
        if (effects[effectIndex][$ "statusName"] == status) {
            target.showEffectNotification(effects[effectIndex], EffectVisualizerType.TimeBased, 1)
            array_delete(effects, effectIndex, 1)
            return
        }
    }
}

function reduceOrRemoveEffectType(target, effectType) {
    var effects = target.effects
    for (var effectIndex = 0; effectIndex < array_length(effects); effectIndex++) {
        var effect = effects[effectIndex]
        if (effect.type == effectType) {
            if (variable_instance_exists(effect, "duration")) {
                effect.duration -= 1
                if (effect.duration <= 0) { array_delete(effects, effectIndex, 1) }
            } else {
                array_delete(effects, effectIndex, 1)
            }
            return
        }
    }
}

function executeHealing(effect, caster, targets) {
    var healValue = effect.value
    if (caster.activeIngredient == Ingredient.Flower) { 
        healValue = round(healValue * INGREDIENT_HEAL_MULT) 
    }
    if (is_array(targets)) {
        for(var targetIndex = 0; targetIndex < array_length(targets); targetIndex++) {
            if !targets[targetIndex].isKO() {
                targets[targetIndex].applyHeal(healValue)
                targets[targetIndex].showEffectNotification(effect, EffectVisualizerType.TimeBased, 1)
            }
        }
    } else {
        if !targets.isKO() {
            targets.applyHeal(healValue)
            targets.showEffectNotification(effect, EffectVisualizerType.TimeBased, 1)
        }
    }
}

function executeManaGain(effect, caster, targets) { 
    if (is_array(targets)) {
        for(var targetIndex = 0; targetIndex < array_length(targets); targetIndex++) {
            if !targets[targetIndex].isKO() {
                targets[targetIndex].applyMana(effect.value)
                targets[targetIndex].showEffectNotification(effect, EffectVisualizerType.TimeBased, 1)
            }
        }
    } else {
        if !targets.isKO() {
            targets.applyMana(effect.value)
            targets.showEffectNotification(effect, EffectVisualizerType.TimeBased, 1)
        }
    }
}

// Помощь в расчете урона

function getEffectDamageType(effect) {
    return variable_instance_exists(effect, "damageType") ? effect.damageType : DamageTypes.Physical;
}

function mitigateDamage(target, effect, rawDamage) {
    var damage = rawDamage
    var modifier = 0
    var damageType = getEffectDamageType(effect)

    // Защита цели + баффы и дебаффы защиты + заморозка как дебафф физ. защиты
    var defense, protectionModifier
    if (damageType == DamageTypes.Magical) {
        defense = target.aura
        protectionModifier = ModifiersToBuff.MagicalProtection
    } else {
        defense = target.guts
        protectionModifier = ModifiersToBuff.PhysicalProtection
    }
    var protectionBuff = checkIfHasBuff(target, EffectTypes.Buff, protectionModifier)
    var protectionDebuff = checkIfHasBuff(target, EffectTypes.Debuff, protectionModifier)
    if (protectionBuff != undefined && is_real(protectionBuff.value)) { defense += protectionBuff.value }
    if (protectionDebuff != undefined && is_real(protectionDebuff.value)) { defense -= protectionDebuff.value } 
    defense += handAuraBonus(target, protectionModifier)
    if (!is_real(defense)) { defense = 0 }
    damage -= max(defense, 0)

    // Слабые места и ослабление как процентные модификаторы урона
    if (checkIfHasEffectType(target, EffectTypes.Weakening)) { modifier += 0.1 }
    // Слабые места: сила (−); слабость к стихии входящего эффекта (+);
    // и доп. урон, пока цель В СОСТОЯНИИ, к которому слаба (+).
    if (checkIfHasStrengths(target, effect)) { modifier -= STRENGTH_DAMAGE_MODIFIER }
    if (checkIfHasWeaknesses(target, effect)) { modifier += WEAKNESS_DAMAGE_MODIFIER }
    modifier += weakStateDamageBonus(target)

    damage += damage * modifier
    return max(round(damage), 1)
}

// Изменение урона в зависимости от руки

function handScalingMultiplier(effect, caster) {
    if (!variable_struct_exists(effect, "handScaling")) {
        return 1
    }
    var cardsInHand = array_length(caster.getCardsInHand())
    switch (effect.handScaling) {
        case HandScaling.MoreCard:
            return cardsInHand * HAND_SCALING_STEP
        case HandScaling.FewerCards:
            var missing = max(0, CARDS_DRAW_COUNT - 1 - cardsInHand)
            return 1 + missing * HAND_SCALING_STEP
        default:
            return 1
    }
}

// Негативный ли эффект
function effectIsNegative(effect) {
    // дебаффы
    switch (effect.type) {
        case EffectTypes.Debuff:
        case EffectTypes.Stun:
        case EffectTypes.Weakening:
        case EffectTypes.CreateTemporaryWeakness:
            return true
    }
    // урон по времени
    if (effect.type == EffectTypes.Damage && variable_struct_exists(effect, "duration")) { return true }
    // Freeze или Shock по имени статуса
    if (variable_struct_exists(effect, "statusName")) {
        if (effect.statusName == StatusNames.Freeze || effect.statusName == StatusNames.Shock) { return true }
    }
    return false
}

// Продлить длительность эффектов
function extendNegativeEffects(target, turns) {
    var effects = target.effects
    for (var i = 0; i < array_length(effects); i++) {
        if (effectIsNegative(effects[i]) && variable_struct_exists(effects[i], "duration")) {
            effects[i].duration += turns
        }
    }
}

// Удалить негативный эффект
function removeOneNegativeEffect(target) {
    var effects = target.effects
    for (var i = 0; i < array_length(effects); i++) {
        if (effectIsNegative(effects[i])) {
            target.showEffectNotification(effects[i], 
                EffectVisualizerType.TimeBased, 1)
            array_delete(effects, i, 1)
            return
        }
    }
}
