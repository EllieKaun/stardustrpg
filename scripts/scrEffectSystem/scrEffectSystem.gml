// Эффекты
// Поведение каждого эффекта хранится в репо эффектов
// Карты состоят из набора эффектов
// "kind": { структура с хуками жизненного цикла }
// Проигрывание находит обработчик и
// вызывает нужный хук в зависимости от тайминга:
// onInstant(effect, caster, targets) — Timing.Instant (мгновенно)
// onPlay(effect, caster, targets) — Timing.OnActions (по выпронению какого-либо действия)
// onEndOfTurn(effect, character) — Timing.EndOfTurn (тик в конце хода)
// onApply(effect, caster, target) — в момент наложения статуса
// iconFor(effect) / icon — иконка статуса
//
// Пассивные модификаторы (Buff/Debuff/Stun/Weakening/IgnoreWeakness/
// CreateTemporaryWeakness) не имеют активного хука
//
// initEffectRegistry() вызывается один раз в Battle Create

function initEffectRegistry() {
    var effectsRepository = {}

    // Урон: мгновенный (атаки) и по времени (Burn/Bleeding)
    variable_struct_set(effectsRepository, "Damage", {
        onInstant: function(effect, caster, targets) {
            if (is_array(targets)) {
                for (var targetIndex = 0; targetIndex < array_length(targets); targetIndex++)
                    if (!targets[targetIndex].isKO()) { executeDamageEffect(effect, caster, targets[targetIndex]) }
            } else {
                if (!targets.isKO()) { executeDamageEffect(effect, caster, targets) }
            }
        },
        onEndOfTurn: function(effect, character) {
            var rawValue = is_method(effect.value) ? effect.value() : effect.value
            var dotDamage = (effect.damageType == DamageTypes.True)
                ? rawValue
                : mitigateDamage(character, effect, rawValue)
            if (enemyDamageCapActive() && !character.isEnemy) {
                dotDamage = min(dotDamage, ENEMY_DAMAGE_CAP)
            }
            character.applyDamage(dotDamage)
        },
        aiValue: function(effect, ctx) {
            var damage = estimateDamage(effect, ctx.actor, ctx.target)
            var applied = min(damage, ctx.target.hp)
            var lethal = (effect.timing == Timing.Instant && damage >= ctx.target.hp) ? ctx.weights.lethalBonus : 0
            var lowHp = (1 - ctx.target.hp / ctx.target.maxHp) * ctx.weights.focusFire
            return applied * ctx.weights.aggression + lethal + lowHp
        }
    })

    // Лечение: мгновенное и по времени
    variable_struct_set(effectsRepository, "Heal", {
        icon: OverhealthIcon,
        onInstant: function(effect, caster, targets) { 
            executeHealing(effect, caster, targets) 
        },
        onEndOfTurn: function(effect, character) { 
            character.applyHeal(effect.value) 
        },
        aiValue: function(effect, ctx) {
            var heal = is_method(effect.value) ? effect.value() : effect.value
            var need = ctx.target.maxHp - ctx.target.hp
            return min(heal, need) * ctx.weights.support
        }
    })

    // Восстановление маны: мгновенное и по времени 
    variable_struct_set(effectsRepository, "ManaGain", {
        onInstant: function(effect, caster, targets) {
            executeManaGain(effect, caster, targets) 
        },
        onEndOfTurn: function(effect, character) { 
            character.applyMana(effect.value) 
        },
        aiValue: function(effect, ctx) {
            if (ctx.target.maxMana <= 0) return 0
            var v = is_method(effect.value) ? effect.value() : effect.value
            var need = ctx.target.maxMana - ctx.target.mana
            return min(v, need) * ctx.weights.support
        }
    })

    // Снятие статуса 
    variable_struct_set(effectsRepository, "RemoveEffect", {
        onInstant: function(effect, caster, targets) { executeRemoveStatus(targets, effect.statusName) },
    })

    // Воскрешение
    variable_struct_set(effectsRepository, "Resurrection", {
        onInstant: function(effect, caster, targets) {
            if (targets.isPuppet) { return }
            if (!targets.isKO()) { return } // воскрешают только павшего
            targets.hp = max(1, floor(targets.maxHp / 2)) // поднять на половину HP
            array_resize(targets.effects, 0) // статусы не переживают гибель
            targets.changeActionState(StarriorStates.Idle, undefined) // снять нокаут
            targets.showEffectNotification(effect, EffectVisualizerType.TimeBased, 1)
        },
    })

    // OnActions
    variable_struct_set(effectsRepository, "AddEnergy", {
        onPlay: function(effect, caster, targets) {
            if (targets == Battle.selectedCharacter) { targets.energy += effect.value }
            else { targets.nextTurnEnergy += effect.value }
        },
    })
    variable_struct_set(effectsRepository, "CopyCard", {
        onPlay: function(effect, caster, targets) {},
    })
    variable_struct_set(effectsRepository, "ShuffleDeck", {
        onPlay: function(effect, caster, targets) {
            with (Battle) { shuffleDeckAndTake4(targets) }
        },
    })
    variable_struct_set(effectsRepository, "DrawCard", {
        onPlay: function(effect, caster, targets) {
            with (Battle) {
                var casterDeck = caster.deck
                if (array_length(casterDeck.shuffeledDeck) > 0
                    && array_length(casterDeck.cardsInHand) < maxCardsOnDeskNumber) {
                    array_push(casterDeck.cardsInHand, array_shift(casterDeck.shuffeledDeck))
                }
            }
        },
    })
    variable_struct_set(effectsRepository, "CreatePuppet", {
        onPlay: function(effect, caster, targets) {
            with (Battle) { spawnPuppet(effect.puppetCategory, caster) }
        },
        aiValue: function(effect, ctx) {
            return AI_PUPPET_VALUE * ctx.weights.support
        }
    })

    // Клоинирование
    variable_struct_set(effectsRepository, "BossClone", {
        onPlay: function(effect, caster, targets) {
            with (Battle) {
                var team = caster.isEnemy ? enemies : heroes
                var freeSlots = effect.maxSlots - countAliveOn(team)
                repeat (freeSlots) {
                    var clone = cloneStarrior(caster)
                    array_push(team, clone)
                    array_push(playOrder, clone)
                    shuffleDeckAndTake4(clone)
                }
                initStarriorsPositions(posZoneHeight, posScreenWidth, posSpacing)
            }
        },
    })

    // Кража
    variable_struct_set(effectsRepository, "Steal", {
        onInstant: function(effect, caster, targets) {
            var target = is_array(targets) ? (array_length(targets) > 0 ? targets[0] : noone) : targets
            if (target == noone) { return }

            if (variable_instance_exists(target, "carryItem") && target.carryItem != noone) {
                carryItemDef(target.carryItem).onSteal()
                target.carryItem = noone
                target.image_blend = c_white
            } else {
                var hand = target.getCardsInHand()
                var casterHand = caster.getCardsInHand()
                if (array_length(hand) > 0 && array_length(casterHand) < MAX_CARDS_IN_HAND) {
                    var picked = hand[irandom(array_length(hand) - 1)]
                    removeCardFromHand(target, picked)
                    array_push(casterHand, picked)
                }
            }

            if (variable_instance_exists(target, "showEffectNotification")) {
                target.showEffectNotification(effect, EffectVisualizerType.TimeBased, 1)
            }
        },
    })

    // Модификаторы
    variable_struct_set(
        effectsRepository, 
        "Buff", 
        {  
            iconFor: function(effect) { return buffIcon(effect, true) },
            aiValue: function(effect, ctx) {
                if (checkIfHasBuff(ctx.target, EffectTypes.Buff, effect.buffType) != undefined) {
                    return 0
                }
                var value = is_method(effect.value) ? effect.value() : effect.value
                return value * ctx.weights.support
            }
        }
    )
    variable_struct_set(
        effectsRepository, 
        "Debuff", 
        {  
            iconFor: function(effect) { return buffIcon(effect, false) },
            aiValue: function(effect, ctx) {
                if (checkIfHasBuff(ctx.target, EffectTypes.Debuff, effect.buffType) != undefined) {
                    return 0
                }
                var value = is_method(effect.value) ? effect.value() : effect.value
                return value * effectChanceForCaster(ctx.actor, ctx.target, effect) * ctx.weights.control
            }
        }
    )
    variable_struct_set(effectsRepository, "Stun", { icon: noone })
    variable_struct_set(effectsRepository, "Weakening", { icon: noone })
    variable_struct_set(effectsRepository, "IgnoreWeakness", { icon: noone })
    variable_struct_set(effectsRepository, "CreateTemporaryWeakness", { icon: noone })

    
    variable_struct_set(effectsRepository, "Deflect", { icon: stunned })
    
    variable_struct_set(effectsRepository, "GainIngredient", { 
        onPlay: function(effect, caster, targets) {
            repeat (effect.value) {
            	ingredientAddRandom(caster)
            }
        }
    })
    
    variable_struct_set(effectsRepository, "AddRandomCards", {
        onPlay: function(effect, caster, targets) {
            var pool = randomCardPool(effect.cardSet, effect.category)
            if (array_length(pool) == 0) { return }
            var hand = caster.getCardsInHand()
            repeat (effect.value) {
                if (array_length(hand) >= MAX_CARDS_IN_HAND) { break }
                var pickedId = pool[irandom(array_length(pool) - 1)]
                var given = cardBuild(pickedId, effect.rarity)
                if (given != undefined) { array_push(hand, given) }
            }
        }
    })

    variable_struct_set(effectsRepository, "DiscardRandomCard", {
        onPlay: function(effect, caster, targets) {
            var hand = caster.getCardsInHand()
            if (array_length(hand) == 0) { return }

            var lost = hand[irandom(array_length(hand) - 1)]
            removeCardFromHand(caster, lost)
        }
    })

    // Провокация
    variable_struct_set(effectsRepository, "Provoke", {
        onEndOfTurn: function(effect, character) { 
            ingredientAddRandom(character) 
        },
    })

    // Формы колбы
    variable_struct_set(effectsRepository, "BonusHp", {
        onInstant: function(effect, caster, targets) {
            if (is_array(targets)) {
                for (var i = 0; i < array_length(targets); i++) { 
                    targets[i].applyBonusHp(effect.value) 
                }
            } else { 
                targets.applyBonusHp(effect.value) 
            }
        },
    })
    variable_struct_set(effectsRepository, "ExtendNegative", {
        onInstant: function(effect, caster, targets) {
            if (is_array(targets)) {
                for (var i = 0; i < array_length(targets); i++) { 
                    extendNegativeEffects(targets[i], effect.value) 
                }
            } else { 
                extendNegativeEffects(targets, effect.value) 
            }
        },
    })
    variable_struct_set(effectsRepository, "RemoveNegative", {
        onInstant: function(effect, caster, targets) {
            if (is_array(targets)) {
                for (var i = 0; i < array_length(targets); i++) { 
                    removeOneNegativeEffect(targets[i]) 
                }
            } else {
                removeOneNegativeEffect(targets)
            }
        },
    })
    
    variable_struct_set(effectsRepository, "GainParts", {
        onPlay: function(effect, caster, targets) { 
            partsAdd(caster, effect.value) 
        }
    })

    variable_struct_set(effectsRepository, "RandomHits", {
        onPlay: function(effect, caster, targets) {
            var foes = caster.isEnemy ? Battle.heroes : Battle.enemies
            repeat (effect.hits) {
                var foe = randomAliveFrom(foes)
                if (foe == noone) { return }
                executeDamageEffect(DamageEffect(effect.damageType, effect.value), caster, foe)
            }
        }
    })

    variable_struct_set(effectsRepository, "Armor", { icon: stunned })

    variable_struct_set(effectsRepository, "DiscoverWeakness", {
        onInstant: function(effect, caster, targets) {
            var list = is_array(targets) ? targets : [targets]
            var firstTarget = noone
            var firstRevealed = undefined
            for (var i = 0; i < array_length(list); i++) {
                var revealed = revealRandomWeakness(list[i])
                if (firstTarget == noone) { firstTarget = list[i]; firstRevealed = revealed }
            }
            if (caster != undefined && caster != noone && !caster.isEnemy) {
                showWeaknessRevealModal(firstTarget, firstRevealed)
            }
        },
    })

    global.effectRegistry = effectsRepository
}

//// Поиск обработчика

// Ключ репозитория для эффекта
function effectKind(effect) {
    if (variable_instance_exists(effect, "kind")) { return effect.kind }
    if (!variable_instance_exists(effect, "type")) { return undefined }
    return effectKindFromType(effect.type)
}

// EffectTypes строковый ключ реестра 
function effectKindFromType(type) {
    switch (type) {
        case EffectTypes.Damage: return "Damage"
        case EffectTypes.Heal: return "Heal"
        case EffectTypes.Stun: return "Stun"
        case EffectTypes.Buff: return "Buff"
        case EffectTypes.RemoveEffect: return "RemoveEffect"
        case EffectTypes.ManaGain: return "ManaGain"
        case EffectTypes.Weakening: return "Weakening"
        case EffectTypes.Debuff: return "Debuff"
        case EffectTypes.CopyCard: return "CopyCard"
        case EffectTypes.AddEnergy: return "AddEnergy"
        case EffectTypes.ShuffleDeck: return "ShuffleDeck"
        case EffectTypes.Resurrection: return "Resurrection"
        case EffectTypes.IgnoreWeakness: return "IgnoreWeakness"
        case EffectTypes.CreateTemporaryWeakness: return "CreateTemporaryWeakness"
        case EffectTypes.CreatePuppet: return "CreatePuppet"
        case EffectTypes.Deflect: return "Deflect"
        case EffectTypes.DrawCard: return "DrawCard"
        case EffectTypes.GainIngredient: return "GainIngredient"
        case EffectTypes.Provoke: return "Provoke"
        case EffectTypes.BonusHp: return "BonusHp"
        case EffectTypes.ExtendNegative: return "ExtendNegative"
        case EffectTypes.RemoveNegative: return "RemoveNegative"
        case EffectTypes.DiscardRandomCard: return "DiscardRandomCard"
        case EffectTypes.AddRandomCards: return "AddRandomCards"
        case EffectTypes.DiscoverWeakness: return "DiscoverWeakness"
        case EffectTypes.GainParts: return "GainParts"
        case EffectTypes.RandomHits: return "RandomHits"
        case EffectTypes.Armor: return "Armor"
        default: return undefined
    }
}

function effectHandler(effect) {
    if (!variable_global_exists("effectRegistry")) { return undefined }
    var registryKey = effectKind(effect)
    if (registryKey == undefined || !variable_struct_exists(global.effectRegistry, registryKey)) { return undefined }
    return variable_struct_get(global.effectRegistry, registryKey)
}

function effectHasHook(handler, hookName) {
    return handler != undefined && variable_struct_exists(handler, hookName)
}

//// Обобщённый запуск хуков

function runInstant(effect, caster, targets) {
    var handler = effectHandler(effect)
    if (effectHasHook(handler, "onInstant")) { handler.onInstant(effect, caster, targets) }
}

function runOnPlay(effect, caster, targets) {
    var handler = effectHandler(effect)
    if (effectHasHook(handler, "onPlay")) { handler.onPlay(effect, caster, targets); return true }
    return false
}

function runOnApply(effect, caster, target) {
    var handler = effectHandler(effect)
    if (effectHasHook(handler, "onApply")) { handler.onApply(effect, caster, target) }
}

//// Иконки статусов

function statusNameIcon(effect) {
    if (!variable_instance_exists(effect, "statusName")) { return noone }
    switch (effect.statusName) {
        case StatusNames.Stun: return StunIcon
        case StatusNames.Burn: return BurnIcon
        case StatusNames.Bleeding: return BleedIcon
        case StatusNames.Freeze: return FreezeIcon
        case StatusNames.Shock: return ShockIcon 
        case StatusNames.Poison: return BurnIcon    
        case StatusNames.Provoke: return TauntIcon
    }
    return noone
}

// Иконка слабости по значению StatusNames (для инфы о враге)
function weaknessIcon(statusName) {
    switch (statusName) {
        case StatusNames.Stun: return StunIcon
        case StatusNames.Burn: return BurnIcon
        case StatusNames.Bleeding: return BleedIcon
        case StatusNames.Freeze: return FreezeIcon
        case StatusNames.Shock: return ShockIcon
        case StatusNames.Poison: return BurnIcon // как в statusNameIcon
    }
    return noone
}

function weaknessLabel(statusName) {
    switch (statusName) {
        case StatusNames.Stun: return loc("weakness.Stun")
        case StatusNames.Burn: return loc("weakness.Burn")
        case StatusNames.Freeze: return loc("weakness.Freeze")
        case StatusNames.Bleeding: return loc("weakness.Bleeding")
        case StatusNames.Shock: return loc("weakness.Shock")
        case StatusNames.Bomb: return loc("weakness.Bomb")
        case StatusNames.Vampirism: return loc("weakness.Vampirism")
        case StatusNames.Weakening: return loc("weakness.Weakening")
        case StatusNames.Poison: return loc("weakness.Poison")    
    }
    return loc("weakness.Unknown")
}

function buffIcon(effect, isBuff) {
    if (!variable_instance_exists(effect, "buffType")) { return noone }
    switch (effect.buffType) {
        case ModifiersToBuff.PhysicalDamage: return isBuff ? StrBuffStatus : StrDebuff
        case ModifiersToBuff.MagicalDamage: return isBuff ? MagicBuffStatus : MagicDebuff
        case ModifiersToBuff.PhysicalProtection: return isBuff ? GutsBuff : GutsDebuff
        case ModifiersToBuff.MagicalProtection: return isBuff ? AuraBuffStatus : AuraDebuff
    }
    return noone
}

function effectIcon(effect) {
    var statusIcon = statusNameIcon(effect)
    if (statusIcon != noone) { return statusIcon }
    var handler = effectHandler(effect)
    if (effectHasHook(handler, "iconFor")) { return handler.iconFor(effect) }
    if (effectHasHook(handler, "icon")) { return handler.icon }
    return noone
}

//  Помощники BossClone

function countAliveOn(team) {
    var aliveCount = 0
    for (var memberIndex = 0; memberIndex < array_length(team); memberIndex++) 
        if (!team[memberIndex].isKO()) { aliveCount++ }
    return aliveCount
}

// Клон кастера: те же спрайты/статы/колода. isPuppet=true, чтобы
// removeDeadPuppets корректно убирал клонов при гибели.
function cloneStarrior(src) {
 //   var clone = createStarrior(
 //       src.name,
 //       src.spriteActionIdle, src.spriteActionAttack, src.spriteActionCast, src.spriteActionKO,
  //      src.maxHp, src.maxHp,  src.maxMana, src.maxMana,  src.maxEnergy, src.maxEnergy,
  //      src.strength, src.intelligence, src.aura, src.guts,
  //      cloneDeckFrom(src)
  //  )
  //  clone.isEnemy = src.isEnemy
  //  clone.isPuppet = true
  //  clone.justSummoned = true
  //  return clone
}

function cloneDeckFrom(sourceStarrior) {
    var deck = []
    var origin = sourceStarrior.getOriginalDeck()
    for (var cardIndex = 0; cardIndex < array_length(origin); cardIndex++) array_push(deck, origin[cardIndex])
    return deck
}

////  Конструкторы эффектов

// Мгновенная атака
// value — число или функция 
// sprite — визуал попадания на цели,sound — звук эффекта
function DamageEffect(damageType, value, sprite = attackEffect, sound = PhysicaDamage) {
    return { type: EffectTypes.Damage, damageType: damageType, value: value,
             timing: Timing.Instant, sprite: sprite, sound: sound }
}

function StarEnergyDamage(effect) {
    effect.weaknessElement = StatusNames.StarEnergy
    return effect
}

function HandScalingDamageEffect(damageType, baseValue, handScaling,
    sprite = attackEffect, sound = PhysicaDamage) {
    var effect = DamageEffect(damageType, baseValue, sprite, sound)
    effect.handScaling = handScaling    
    return effect
}

// Дебаффы и негативные статусы держатся не меньше NEGATIVE_EFFECT_MIN_DURATION ходов
function negativeDuration(duration) {
    return max(duration, NEGATIVE_EFFECT_MIN_DURATION)
}

// Урон со временем времени со статусом (Burn, Bleeding)
function DamageOverTimeEffect(damageType, value, duration, statusName, chance, sprite = noone, sound = noone) {
    var effect = { type: EffectTypes.Damage, damageType: damageType, value: value,
              duration: negativeDuration(duration), statusName: statusName, chance: chance,
              timing: Timing.EndOfTurn, sound: sound }
    if (sprite != noone) { effect.sprite = sprite }
    return effect
}
// Статус-эффект вторым эффектом карты (Stun/Weakening)
function StatusEffect(effectType, statusName, duration, chance, timing) {
    return { type: effectType, statusName: statusName, duration: negativeDuration(duration),
             chance: chance, timing: timing }
}

// Стан
function StunEffect(duration, chance) {
    return StatusEffect(EffectTypes.Stun, StatusNames.Stun, duration, chance, Timing.Overtime)
}

// Шок (от молнии)
function ShockEffect(duration, chance) {
    return StatusEffect(EffectTypes.Stun, StatusNames.Shock, duration, chance, Timing.Overtime)
}

// Ослабление
function WeakeningEffect(duration, chance, timing) {
    return StatusEffect(EffectTypes.Weakening, StatusNames.Weakening, duration, chance, timing)
}

// Взрыв: мгновенный удар (statusName Bomb)
function BombEffect(damageType, value, chance, sprite = bombEffect, sound = noone) {
    var effect = { type: EffectTypes.Damage, damageType: damageType, value: value,
              chance: chance, statusName: StatusNames.Bomb, timing: Timing.Instant, sound: sound,
              showOnTrigger: true }
    if (sprite != noone) { effect.sprite = sprite }
    return effect
}

// Заморозка с дебаффом физ. защиты
function FreezeEffect(duration, chance) {
    return { type: EffectTypes.Debuff, buffType: ModifiersToBuff.PhysicalProtection,
             value: getBuffValueOnRarity(CardsRarity.Default), statusName: StatusNames.Freeze,
             duration: negativeDuration(duration), chance: chance, timing: Timing.Overtime }
}
// Вампиризм
function VampirismEffect(damageType, value, chance, sprite = attackEffect, sound = SliceAtc) {
    return { type: EffectTypes.Damage, damageType: damageType, value: value,
             statusName: StatusNames.Vampirism, chance: chance,
             timing: Timing.Instant, sprite: sprite, sound: sound }
}

// Горение и Кровотечение
function Burn(value, duration, chance, sound = FireMagic) {
    return DamageOverTimeEffect(DamageTypes.Magical, value, duration, StatusNames.Burn, chance, flameStrike, sound)
}
function Bleeding(value, duration, chance, sound = SliceAtc) {
    return DamageOverTimeEffect(DamageTypes.Physical, value, duration, StatusNames.Bleeding, chance, slice, sound)
}
function Poison(value, duration, chance, sound = SliceAtc) {
    return DamageOverTimeEffect(DamageTypes.True, value, duration, StatusNames.Poison, chance, slice, sound)
}

// Лечение, мана
function HealEffect(value, sprite = hphealEffect, sound = HealMagic) {
    return { type: EffectTypes.Heal, value: value, timing: Timing.Instant, sprite: sprite, sound: sound }
}
function HealOverTimeEffect(value, duration, sprite = hphealEffect, sound = HealMagic) {
    return { type: EffectTypes.Heal, value: value, duration: duration,
             timing: Timing.EndOfTurn, sprite: sprite, sound: sound }
}
function ManaGainEffect(value, sprite = mphealEffect, sound = HealMagic) {
    return { type: EffectTypes.ManaGain, value: value, timing: Timing.Instant, sprite: sprite, sound: sound }
}
function ManaGainOverTimeEffect(value, duration, sprite = mphealEffect, sound = HealMagic) {
    return { type: EffectTypes.ManaGain, value: value, duration: duration,
             timing: Timing.EndOfTurn, sprite: sprite, sound: sound }
}

// Баффы, дебаффы 
function BuffEffect(modifier, value, duration, sprite = buffEffect, sound = MagicBuff) {
    return { type: EffectTypes.Buff, buffType: modifier, value: value,
             duration: duration, timing: Timing.Overtime, sprite: sprite, sound: sound }
}
function DebuffEffect(modifier, value, duration, sprite = debuffEffect, sound = DebuffMagic) {
    return { type: EffectTypes.Debuff, buffType: modifier, value: value,
             duration: negativeDuration(duration), timing: Timing.Overtime, sprite: sprite, sound: sound }
}
function TemporaryWeaknessEffect(weakness, duration) {
    return { type: EffectTypes.CreateTemporaryWeakness, weakness: weakness,
             duration: negativeDuration(duration), timing: Timing.Overtime, sprite: debuffEffect }
}
function DiscoverWeaknessEffect() {
    return { type: EffectTypes.DiscoverWeakness, timing: Timing.Instant, sprite: sprSearchEffect }
}

// Прочее
function RemoveStatusEffect(statusName, sprite) {
    return { type: EffectTypes.RemoveEffect, statusName: statusName,
             timing: Timing.Instant, sprite: sprite }
}
function ResurrectionEffect(sprite) {
    return { type: EffectTypes.Resurrection, timing: Timing.Instant, sprite: sprite }
}
function CreatePuppetEffect(category) {
    return { type: EffectTypes.CreatePuppet, timing: Timing.OnActions, puppetCategory: category }
}
function AddEnergyEffect(value) {
    return { type: EffectTypes.AddEnergy, value: value, timing: Timing.OnActions, sprite: attackEffect }
}
function ShuffleDeckEffect() {
    return { type: EffectTypes.ShuffleDeck, timing: Timing.OnActions, sprite: attackEffect }
}
function DrawCardEffect() {
    return { type: EffectTypes.DrawCard, timing: Timing.OnActions, sprite: attackEffect }
}
function CopyCardEffect() {
    return { type: EffectTypes.CopyCard, timing: Timing.EndOfTurn, sprite: attackEffect }
}
function IgnoreWeaknessEffect(duration) {
    return { type: EffectTypes.IgnoreWeakness, duration: duration, timing: Timing.Overtime, sprite: attackEffect }
}

function BossClone(maxSlots) {
    return { kind: "BossClone", timing: Timing.OnActions, maxSlots: maxSlots }
}
function StealEffect() {
    return { kind: "Steal", timing: Timing.Instant, sprite: attackEffect }
}

function DeflectEffect(duration, sprite = buffEffect, sound = MagicBuff) {
    return {
        type: EffectTypes.Deflect, statusName: StatusNames.Deflect,
        duration: duration, timing: Timing.Overtime,
        sprite: sprite, sound: sound
    }
}

function DiscardRandomCardEffect() { 
    return { type: EffectTypes.DiscardRandomCard, timing: Timing.OnActions } 
}

// Лесные карты
function AddRandomCardsEffect(count, cardSet, category, rarity = CardsRarity.Default) {
    return { type: EffectTypes.AddRandomCards, value: count, cardSet: cardSet,
             category: category, rarity: rarity, timing: Timing.OnActions }
}

function randomCardPool(cardSet, category) {
    var shopIds = []
    var shopCards = zoneContent().shopCards
    for (var shopIndex = 0; shopIndex < array_length(shopCards); shopIndex++) { array_push(shopIds, shopCards[shopIndex].id) }

    var pool = []
    var ids = variable_struct_get_names(global.cardRegistry)
    for (var idIndex = 0; idIndex < array_length(ids); idIndex++) {
        var cardId = ids[idIndex]
        var definition = global.cardRegistry[$ cardId]
        if (definition.category != category) { continue }
        if (cardSetById(cardId) != cardSet) { continue }
        if (array_contains(shopIds, cardId)) { continue }
        var sample = cardBuild(cardId, CardsRarity.Default)
        if (sample == undefined || cardSummonsPuppet(sample)) { continue }
        array_push(pool, cardId)
    }
    return pool
}

function GainIngredientEffect(count = 1) {
    return { type: EffectTypes.GainIngredient,
        value: count,
        timing: Timing.OnActions }
}

// Провокация
function ProvokeEffect(duration) {
    return { type: EffectTypes.Provoke, statusName: StatusNames.Provoke,
             duration: duration, timing: Timing.EndOfTurn, sprite: buffEffect }
}

// Формы колбы
function BonusHpEffect(value) {
    return { 
        type: EffectTypes.BonusHp, 
        value: value, 
        timing: Timing.Instant, 
        sprite: buffEffect 
    }
}
function ExtendNegativeEffect(turns) {
    return { 
        type: EffectTypes.ExtendNegative, 
        value: turns, 
        timing: Timing.Instant, 
        sprite: debuffEffect 
    }
}
function RemoveNegativeEffect() {
    return { type: EffectTypes.RemoveNegative, timing: Timing.Instant, sprite: hphealEffect }
}

// Инженерный пак 
function GainPartsEffect(count = 1) {
    return { type: EffectTypes.GainParts, value: count, timing: Timing.OnActions }
}

function RandomHitsEffect(hits, value, damageType = DamageTypes.True) {
    return { 
        type: EffectTypes.RandomHits, 
        hits: hits, 
        value: value, 
        damageType: damageType, 
        timing: Timing.OnActions 
    }
}

function ArmorEffect(duration, charges = 1, sprite = buffEffect, sound = MagicBuff) {
    return {
        type: EffectTypes.Armor,
        statusName: StatusNames.Armor,
        duration: duration,
        charges: charges,
        timing: Timing.Overtime,
        sprite: sprite,
        sound: sound
    }
}

// Чарм
function HandAuraStatBonus(modifier, value) {
    return { kind: HandCharmKind.StatBonus, modifier: modifier, value: value }
}

function effectStatusKey(effect) {
    if (!variable_instance_exists(effect, "statusName")) { return "" }
    switch (effect.statusName) {
        case StatusNames.Burn: return "Burn"
        case StatusNames.Bleeding: return "Bleeding"
        case StatusNames.Stun: return "Stun"
        case StatusNames.Freeze: return "Freeze"
        case StatusNames.Shock: return "Shock"
        case StatusNames.Bomb: return "Bomb"
        case StatusNames.Vampirism: return "Vampirism"
        case StatusNames.Weakening: return "Weakening"
        case StatusNames.Deflect: return "Deflect"
        case StatusNames.Poison: return "Poison"
        case StatusNames.Provoke: return "Provoke"
    }
    return ""
}

function effectBuffKey(effect) {
    if (!variable_instance_exists(effect, "type")) { return "" }
    var prefix = ""
    if (effect.type == EffectTypes.Buff) { prefix = "Buff" }
    else if (effect.type == EffectTypes.Debuff) { prefix = "Debuff" }
    if (prefix == "" || !variable_instance_exists(effect, "buffType")) { return "" }
    switch (effect.buffType) {
        case ModifiersToBuff.PhysicalDamage: return prefix + "PhysicalDamage"
        case ModifiersToBuff.MagicalDamage: return prefix + "MagicalDamage"
        case ModifiersToBuff.AnyDamage: return prefix + "AnyDamage"
        case ModifiersToBuff.PhysicalProtection: return prefix + "PhysicalProtection"
        case ModifiersToBuff.MagicalProtection: return prefix + "MagicalProtection"
        case ModifiersToBuff.AnyProtection: return prefix + "AnyProtection"
    }
    return ""
}

function effectDisplayName(effect) {
    var statusKey = effectStatusKey(effect)
    if (statusKey != "") { return loc("status.name." + statusKey) }
    var buffKey = effectBuffKey(effect)
    if (buffKey != "") { return loc("status.name." + buffKey) }
    return loc("status.name.Unknown")
}

function effectDescription(effect) {
    var statusKey = effectStatusKey(effect)
    if (statusKey != "") { return loc("status.desc." + statusKey) }
    var buffKey = effectBuffKey(effect)
    if (buffKey != "") {
        var text = loc("status.desc." + buffKey)
        if (variable_instance_exists(effect, "value")) { return text + string(effect.value) }
        return text
    }
    return loc("status.desc.Unknown")
}
