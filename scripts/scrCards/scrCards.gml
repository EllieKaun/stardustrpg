// Геометрия иллюстрации карты (оригинальный размер и поле под текст)
#macro CARD_ART_W 387
#macro CARD_ART_H 554
#macro CARD_TEXT_X 60
#macro CARD_TEXT_Y 375
#macro CARD_TEXT_W 258 // 318 - 60
#macro CARD_TEXT_H 125 // 500 - 375


// Наборы карт
enum CardSet {
    Base,
    Forest,
    Engineer
}

function Card(name,
            rarity,
            target,
            actionType,
            energy,
            effects,
            cardBaseSpr,
            cardIllustrationSpr,
            cardBorderSpr,
            cardTokenSpr,
            description = "",
            cardAlbumSpr = noone,
            cardSet = CardSet.Base) constructor {
    self.name = name
    self.rarity = rarity
    self.target = target
    self.effects = effects
    linkInstantDamageToWeakness(self.effects)
    self.actionType = actionType
    self.cardBaseSpr = cardBaseSpr
    self.cardIllustrationSpr = cardIllustrationSpr
    self.cardBorderSpr = cardBorderSpr
    self.cardTokenSpr = cardTokenSpr
    self.description = description // текст на карте
    self.cardAlbumSpr = cardAlbumSpr
    self.energy = energy
    self.cardSet = cardSet
    self.costTypeCached  = (actionType == StarriorStates.Attack) ? CostType.Health : CostType.Mana
    if (cardHasManaGain(effects)) { self.costTypeCached = CostType.Health }
    self.spendsAllEnergy = false
    self.isFlask = false
    self.cardTokenSpr = (self.costTypeCached == CostType.Health) ? hpCostToken : mpCostToken
    self.cardBorderSpr = cardBorderForRarity(rarity)
    self.costValueCached = computeCardCost(rarity, effects)
    if (self.costTypeCached == CostType.Mana) { self.costValueCached *= CARD_MANA_COST_MULTIPLIER }
    self.costType  = function() { return self.costTypeCached }
    self.costValue = function() { return self.costValueCached }
    self.handCharms = []
    self.partsCost = 0
}

function cardHasManaGain(effects) {
    for (var i = 0; i < array_length(effects); i++) {
        if (variable_struct_exists(effects[i], "type") && effects[i].type == EffectTypes.ManaGain) {
            return true
        }
    }
    return false
}

function cardBaseForCategory(category) {
    switch (category) {
        case CardCategory.Attack: return atcCard
        case CardCategory.Magic: return mgcCard
        case CardCategory.Heal: return healCard
        case CardCategory.Buff: return buffCard
        case CardCategory.Special: return spCard
    }
    return mgcCard
}

function linkInstantDamageToWeakness(effects) {
    var statusName = undefined
    for (var i = 0; i < array_length(effects); i++) {
        if (variable_struct_exists(effects[i], "statusName")) {
            statusName = effects[i].statusName
            break
        }
    }
    if (statusName == undefined) { return }
    for (var i = 0; i < array_length(effects); i++) {
        var effect = effects[i]
        if (effect.type == EffectTypes.Damage
            && effect.timing == Timing.Instant
            && !variable_struct_exists(effect, "statusName")) {
            effect.weaknessElement = statusName
        }
    }
}

function cardSetBackground(card) {
    var set = variable_struct_exists(card, "cardSet") ? card.cardSet : CardSet.Base
    switch (set) {
        case CardSet.Forest: return sprCardBgLeaf
        case CardSet.Engineer: return sprCardBgStar
        default: return sprCardBgStar
    }
}

function cardBorderForRarity(rarity) {
    switch (rarity) {
        case CardsRarity.Unusual: return uncommonBorder
        case CardsRarity.Rare: return rareBorder
        case CardsRarity.Epic: return epicBorder
        default: return commonBorder
    }
}

// Стоимость карты по её первому эффекту и редкости (кэшируется в costValueCached)
function computeCardCost(rarity, effects) {
    var effectsCount = array_length(effects)
    if (effectsCount == 0) { return 0 }

    var costs = cardBalance().cost
    var effect = effects[0]
    var effectType = variable_struct_exists(effect, "type") ? effect.type : undefined
    if (effectType == EffectTypes.Damage && effect.damageType == DamageTypes.Physical) {
        return (effectsCount > 1) ? costs.physicalMulti[rarity] : costs.physicalSingle[rarity]
    } else if (effectType == EffectTypes.Damage && effect.damageType == DamageTypes.Magical) {
        return costs.magical[rarity]
    } else if (effectType == EffectTypes.Heal && effect.timing == Timing.Instant) {
        return costs.instantHeal[rarity]
    } else if (effectType == EffectTypes.Heal && effect.timing == Timing.EndOfTurn) {
        return costs.overtimeHeal[rarity]
    } else {
        return costs.other[rarity]
    }
}

// Множитель к характеристике (сила/интеллект) для мгновенного урона карты
// по редкости и типу цели
function getDamageMultiplierOnRarityAndTarget(rarity, target) {
    var balance = cardBalance()
    return (target == TargetTypes.SingleEnemyTarget) ? balance.damageMulSingle[rarity] : balance.damageMulGroup[rarity]
}

// Мгновенное лечение по редкости
function getInstantHealValueOnRarity(rarity) { return cardBalance().instantHeal[rarity] }

// Постепенное лечение по редкости
function getOvertimeHealValueOnRarity(rarity) { return cardBalance().overtimeHeal[rarity] }

// Длительность постепенного лечения по редкости
function getOvertimeHealDurationOnRarity(rarity) { return cardBalance().overtimeHealDur[rarity] }

// Мгновенное восстановление маны по редкости
function getInstantManaValueOnRarity(rarity) { return cardBalance().instantMana[rarity] }

// Постепенное восстановление маны по редкости за ход
function getOvertimeManaValueOnRarity(rarity) { return cardBalance().overtimeMana[rarity] }

// Длительность постепенного восстановления маны
function getOvertimeManaDurationOnRarity(rarity) { return cardBalance().overtimeManaDur[rarity] }

// Величина усиления/снижения характеристики по редкости
function getBuffValueOnRarity(rarity) { return cardBalance().buff[rarity] }

// Есть ли у карты эффект воскрешения
function cardIsResurrection(card) {
    for (var effectIndex = 0; effectIndex < array_length(card.effects); effectIndex++) {
        var effect = card.effects[effectIndex]
        if (variable_struct_exists(effect, "type") && effect.type == EffectTypes.Resurrection) {
            return true
        }
    }
    return false
}

// Энергия за атаку по группе
function groupAttackEnergy() {
    return arcadeIsActive() ? ARCADE_GROUP_ATTACK_ENERGY : 1
}

function checkIfCanPlayCard(caster, card) {
    // Воскрешение: нужен хотя бы один павший (не-кукла) союзник
    if (cardIsResurrection(card)) {
        var team = caster.isEnemy ? Battle.enemies : Battle.heroes
        var hasKO = false
        for (var memberIndex = 0; memberIndex < array_length(team); memberIndex++)
            if (!team[memberIndex].isPuppet && team[memberIndex].isKO()) { hasKO = true; break }
        if (!hasKO) { 
            return false
        }
    }

    // Марионетку не призвать, если команда уже держит максимум
    if (cardSummonsPuppet(card) && !canSpawnPuppetFor(caster)) {
        return false
    }

    if (card.partsCost > 0 && !partsCanPay(caster, card.partsCost)) {
        return false
    }

    if (caster.isEnemy){ 
        return true // враги играют бесплатно
    }

    if (caster.energy < card.energy) { return false }

    if (card.costType() == CostType.Mana) {
        if (caster.maxMana <= 0) { 
            return true
        }
        return caster.mana >= card.costValue()
    } else {
        return caster.hp > card.costValue() // нельзя уйти в 0 HP от стоимости
    }
}

function applyCost(caster, card) {
    if (caster.isEnemy) {
        return // враги играют бесплатно 
    }

    if (card.costType() == CostType.Mana) {
        if (caster.maxMana <= 0) { return }
        caster.mana = caster.mana - card.costValue()
    } else {
        caster.hp = caster.hp - card.costValue()
        if (caster.hp <= 0 && caster.actionState != StarriorStates.KnockOut) {
            caster.changeActionState(StarriorStates.KnockOut, undefined)
        }
    }
}

// Розыгрыш карты как последовательность действий
// 1) каст-анимация (эффекты срабатывают по её концу)
// 2) применение эффектов
// 3) проверки после розыгрыша
function effectDismissMode(effect) {
    return (variable_struct_exists(effect, "type") && effect.type == EffectTypes.Damage)
        ? EffectVisualizerType.AnimationEnd : EffectVisualizerType.TimeBased
}

function showCardEffectVisuals(effects, targets) {
    for (var i = 0; i < array_length(effects); i++) {
        var effect = effects[i]
        if (effect[$ "showOnTrigger"] ?? false) { continue } // покажется при срабатывании
        var dismiss = effectDismissMode(effect)
        if (is_array(targets)) {
            for (var t = 0; t < array_length(targets); t++) {
                if (!targets[t].isKO()) { targets[t].showEffectNotification(effect, dismiss, 1) }
            }
        } else {
            targets.showEffectNotification(effect, dismiss, 1)
        }
    }
}

function cardEffectAnimFrames(effects) {
    var frames = 0
    for (var i = 0; i < array_length(effects); i++) {
        var effect = effects[i]
        if (variable_struct_exists(effect, "sprite") && effect.sprite != noone) {
            frames = max(frames, spritePlayFrames(effect.sprite))
        }
    }
    return frames
}

function stepWeakSpotImpact() {
    return {
        start: function(ctx) {
            ctx.weakSpotTarget = cardWeakSpotTarget(ctx.card, ctx.targets)
            if (ctx.weakSpotTarget != noone) {
                var impactSprite = weakSpotImpactPortrait(ctx.caster)
                with (Battle) { startWeakSpotImpact(impactSprite) }
            }
        },
        update: function(ctx) {
            if (!instance_exists(Battle)) { return true }
            return !Battle.weakSpotImpactBlocking
        }
    }
}

function stepEnemyCardPlayed() {
    return {
        list: [],
        start: function(ctx) {
            self.list = []
            if (!ctx.caster.isEnemy) { return }
            var targets = is_array(ctx.targets) ? ctx.targets : [ctx.targets]
            for (var i = 0; i < array_length(targets); i++) {
                var target = targets[i]
                if (!instance_exists(target) || target.isKO()) { continue }
                target.cardPlayedFrame = 0
                array_push(self.list, target)
            }
            // Тот же звук, что при розыгрыше карты героем - один раз на карту, даже если целей несколько
            if (array_length(self.list) > 0) { playCardPlaySound() }
        },
        update: function(ctx) {
            for (var i = 0; i < array_length(self.list); i++) {
                var target = self.list[i]
                if (instance_exists(target) && target.cardPlayedFrame >= 0) { return false }
            }
            return true
        }
    }
}

function cardPlaySequence(card, caster, targets) {
    return [
        // 1) разыгрывание карты
        stepDo(function(ctx) {
            with (Battle) {
                applyCost(ctx.caster, ctx.card)
                if (checkIfHasEffectType(ctx.caster, EffectTypes.CopyCard)) {
                    copyNextCard = true
                    reduceOrRemoveEffectType(ctx.caster, EffectTypes.CopyCard)
                }
                removeCardFromHand(ctx.caster, ctx.card)
            }
        }),

        stepEnemyCardPlayed(),

        // 2) импакт по слабому месту
        stepWeakSpotImpact(),

        // 3) анимация кастера
        stepActorAnim(caster, cardAnimState(card), cardCastSpriteOverride(card, caster)),

        // 3) анимация эффектов
        stepDo(function(ctx) {
            with (Battle) { showCardEffectVisuals(ctx.card.effects, ctx.targets) }
        }),
        stepWait(cardEffectAnimFrames(card.effects)),

        // 4) применение значений
        stepDo(function(ctx) {
            with (Battle) {
                global.suppressEffectVisual = true
                var effects = ctx.card.effects

                //// Расход ингредиентов
                if (ctx.card.isFlask) {
                    ingredientTakeAll(ctx.caster)
                } else {
                    var topIngredient = ingredientPeek(ctx.caster)
                    if (topIngredient != undefined && ingredientFitsCard(topIngredient, ctx.card)) {
                        ctx.caster.activeIngredient = ingredientTake(ctx.caster)
                    }
                }
                //// Части инжереного набора
                if (ctx.card.partsCost > 0) {
                    partsSpend(ctx.caster, ctx.card.partsCost)
                }
                
                for (var effectIndex = 0; 
                    effectIndex < array_length(effects); 
                    effectIndex++) {
                    var effect = effects[effectIndex]
                    switch (effect.timing) {
                        case Timing.Instant:
                            executeEffect(effect, ctx.caster, ctx.targets)
                        break
                        case Timing.EndOfTurn:
                            effectApplyStatus(effect, ctx.caster, ctx.targets)
                        break
                        case Timing.Overtime:
                            effectApplyStatus(effect, ctx.caster, ctx.targets)
                        break
                        case Timing.OnActions:
                            runOnPlay(effect, ctx.caster, ctx.targets)
                        break
                    }
                }
                // Ресет флага активного игредиента 
                ctx.caster.activeIngredient = undefined
                
                if (ctx.card.spendsAllEnergy) { ctx.caster.energy = 0 }
                else { ctx.caster.energy -= ctx.card.energy }
                if (copyNextCard) {
                    copyNextCard = false
                    if (array_length(ctx.caster.deck.cardsInHand) < MAX_CARDS_IN_HAND) {
                        array_push(ctx.caster.deck.cardsInHand, ctx.card)
                    }
                }
                global.suppressEffectVisual = false
            }
        }),

        // 5) пауза — дождаться просадки хп до перехода
        stepWaitBars(targets),

        // 6) проверки после розыгрыша
        stepDo(function(ctx) { with (Battle) { afterPlayChecks() } })
    ]
}

function playCard(card, caster, targets) {
    // аналитика
    if (!caster.isEnemy && !caster.isPuppet) {
        var playedCardId = variable_struct_exists(card, "cardId") ? card.cardId : card.name
        analyticsPlayCard(playedCardId, card.rarity, caster.name)
    }
    var runner = new SequenceRunner()
    runner.play(cardPlaySequence(card, caster, targets), {
        card: card, caster: caster, targets: targets, animEnded: false
    })
    array_push(actionsQueue, runner)
}

// Конец хода. Для каждого EndOfTurn-эффекта вызываем onEndOfTurn его обработчика
function executeEndOfTurn(character) {
    var effects = character.effects
    for(var effectIndex = array_length(effects) - 1; effectIndex >= 0; effectIndex--) {
        var effect = effects[effectIndex]
        if (effect.timing != Timing.EndOfTurn) { continue }
        var handler = effectHandler(effect)
        if (effectHasHook(handler, "onEndOfTurn")) {
            handler.onEndOfTurn(effect, character)
            character.showEffectNotification(effect, effectDismissMode(effect), 1)
            if (effectIndex >= array_length(effects)) { break } // авто-воскрешение сняло все статусы
            if (variable_instance_exists(effect, "duration") && !effectIsDefensive(effect)) {
                effect.duration -= 1
                if (effect.duration <= 0) { array_delete(effects, effectIndex, 1) }
            }
        }
    }
}

// Бонсы от ауры
function handAuraBonus(character, modifier) {
    if (!instance_exists(character)) { return 0 }
        
    if (character.isKO()) { return 0 }
        
    var total = 0 
    var hand = character.getCardsInHand()
    for(var cardIndex = 0; cardIndex < array_length(hand); cardIndex++) {
        var charms = hand[cardIndex].handCharms
        for(var charmIndex = 0; charmIndex < array_length(charms); charmIndex++) {
            var charm = charms[charmIndex]
            if (charm.kind != HandCharmKind.StatBonus) {
                continue
            }
            if (handCharmMatches(charm.modifier, modifier)) {
                total += charm.value
            }
        }
        
    }
    return total
}


// Подходит ли чарм под характеристику
function handCharmMatches(charmModifier, wantedModifier) {
    if (charmModifier == wantedModifier) { return true }
    if (charmModifier == ModifiersToBuff.AnyDamage 
        && (wantedModifier == ModifiersToBuff.PhysicalDamage 
        || wantedModifier == ModifiersToBuff.MagicalDamage)) { 
            return true 
    }
    if (charmModifier == ModifiersToBuff.AnyProtection 
        && (wantedModifier == ModifiersToBuff.PhysicalProtection || 
            wantedModifier == ModifiersToBuff.MagicalProtection)) { 
            return true
    }
    return false
}