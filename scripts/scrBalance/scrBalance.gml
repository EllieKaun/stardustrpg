// Золото
#macro GOLD_PER_ENEMY 6 // награда за одного врага
#macro GOLD_RUN_PENALTY 5 // штраф за побег
#macro DEFEAT_GOLD_LOSS_SHARE 0.5 // доля золота, теряемая при поражении

// Ночные бои / ignite 
#macro NIGHT_GOLD_MULT 1.5 // ×золото за победу и ×штраф за побег в ночном бою
#macro IGNITE_CHASE_RADIUS 40 // с какого расстояния ignite-враг начинает погоню ночью
#macro IGNITE_CHASE_SPEED 0.68 // скорость погони 
#macro IGNITE_VANISH_SPEED 0.03 // как быстро ignite-враг растворяется утром (доля прозрачности за кадр)

// Магазин
#macro SHOP_CARD_PRICE 100 // цены карты
#macro SHOP_SLOT_BASE 100 // цена слота декбилдера
#macro SHOP_SLOT_GROWTH 1.5 // во сколько раз увеличивается цена слота
#macro SHOP_PACK_PRICE 100 // цена пака в магазине
#macro SHOP_STAR_PACK_PRICE 50 // бустер пак со звёздными картами

// Сундуки
#macro CHEST_GOLD_MIN 5 // минимальная награда золота из сундука
#macro CHEST_GOLD_RANGE 15 // максимальная награда золота из сундука

// Награды
#macro REWARD_DUPLICATE_FALLOFF 0.5 // падение шанса выпадения дубликата карты как награды
#macro REWARD_DEFAULT_RARITY_ONLY true 
#macro SHOW_FPS_DEBUG false // счётчик FPS и лагов

// Сложность врагов
#macro ENEMY_WIN_BONUS 2 // рост силы врагов
#macro ENEMY_WIN_INTERVAL 5 // сколько побед нужно чтобы сложность выросла
#macro SPEAR_BATTLE_BONUS 15  // сложность врагов с капьем
#macro ENEMY_DAMAGE_CAP 20 // максимальный урон врага по герою до победы над марионеткой

// Слабые места
#macro WEAKNESS_DAMAGE_MODIFIER 1.0 // модификатор урона (слабость увеличение, сила уменьшение)
#macro STRENGTH_DAMAGE_MODIFIER 0.5
#macro NEGATIVE_EFFECT_MIN_DURATION 2 // минимальная длительность негативных эффектов

// Анимация появления удара по слабым местам
#macro WEAK_SPOT_IMPACT_FADE_IN 10 // появление фрейма атаки в кадрах
#macro WEAK_SPOT_IMPACT_HOLD 60 // длительность фрейма атаки в кадрах 
#macro WEAK_SPOT_IMPACT_FADE_OUT 20 // исчезновение фрейма атаки в кадрах 
#macro WEAK_SPOT_IMPACT_DIM 0.55 // затемнение экрана атаки
#macro WEAK_SPOT_DAMAGE_TEXT_SCALE 1.8 // увеличение текста урона при попадании в слабое место
#macro STUN_LABEL_TEXT_SCALE 0.6 // уменьшение текста стана при попадании
#macro WEAK_LABEL_TEXT_SCALE 0.5
#macro WEAK_LABEL_GAP 3
#macro WEAK_LABEL_COLOR c_yellow

#macro CARD_MANA_COST_MULTIPLIER 2 // TODO: избавиться

// Константы светлячков
#macro CAMERA_FOLLOW_SMOOTHING 6
#macro HERO_TORCH_RADIUS 36
#macro HERO_TORCH_INTENSITY 0.7
#macro FIREFLY_MAX 12 // максимальное количество светлячков
#macro FIREFLY_SPAWN_INTERVAL 20 // кадров между попытками спавна
#macro FIREFLY_SPEED 0.15 // скорость 
#macro FIREFLY_PATROL_RANGE 20 // как далеко улетает от точки появления
#macro FIREFLY_LIGHT_RADIUS 4 // радиус пятна света
#macro FIREFLY_MIN_SPACING 64
#macro FIREFLY_WOBBLE_RANGE 3
#macro FIREFLY_WOBBLE_SPEED 1.6
#macro FIREFLY_FADE_SPEED 0.04 // скорость разгорания и угасания
#macro FIREFLY_SPAWN_DISTANCE 240
#macro FIREFLY_DESPAWN_DISTANCE 300

// Скейл карт от руки для карт масштабирования урона
#macro HAND_SCALING_STEP 2
#macro MAX_CARDS_IN_HAND 8
#macro FOREST_RANDOM_POTION_CARDS 3
#macro CARDS_DRAW_COUNT 4

// Максимальное количество игредиентов в лесном наборе
#macro INGREDIENT_MAX 2 
#macro PARTS_MAX 9
#macro ENGINEER_COST_MULT 1.2

// Сбор припасов не тратит энергию, мана одинаковая для всех редкостей
#macro FOREST_GATHER_MANA_COST 6

// Баланс ингредиентов
#macro INGREDIENT_HEAL_MULT 1.5
#macro INGREDIENT_DAMAGE_MULT 1.5
#macro INGREDIENT_STATUS_CHANCE_BONUS 0.4

// Максимальная доля оверхелза
#macro BONUS_HP_CAP_FRACTION 0.5

// Дефолтное значение веса принятия решения для ИИ врагов
#macro AI_DEFAULT_EFFECT_VALUE 1 

#macro AI_PUPPET_VALUE 8
#macro AI_BOSS_SUMMON_HP_FRACTION 0.3

// Скорость угасания белой вспышки при ударе (за кадр, от 1 до 0)
#macro HIT_FLASH_DECAY 0.12

// Во сколько раз взрыв сработавшей бомбы крупнее обычного попадания
#macro BOMB_BLAST_SCALE 2

// Доля здоровья после авто-воскрешения
#macro REVIVE_HP_SHARE 0.5

// Аркадный режим
#macro ARCADE_SAVE_FILE "arcade_mode.json"
#macro ARCADE_META_FILE "arcade_meta.json"
#macro ARCADE_TOTAL_BATTLES 40
#macro ARCADE_IGNITE_EVERY 10
#macro ARCADE_START_SLOTS 5
#macro ARCADE_ENERGY_PER_TURN 2
#macro ARCADE_GROUP_ATTACK_ENERGY 2 // энергия за атаку по группе
#macro ARCADE_POSTBATTLE_RESTORE 0.30
#macro ARCADE_ENEMY_HP_MULT_MAX 5.5
#macro ARCADE_ENEMY_HP_TIER_MULT 1.25
#macro ARCADE_ENEMY_ATK_MULT_MAX 3.5
#macro ARCADE_IGNITE_BOSS_HP_MULT 2
#macro ARCADE_IGNITE_BOSS_ATK_MULT 1.5
#macro ARCADE_CHEATS_ENABLED true
#macro BATTLE_CHEATS_ENABLED true // F1 в бою - карта воскрешения в руку
#macro ARCADE_ENEMIES_PER_TIER [2, 3, 3, 4]
#macro ARCADE_HIGH_REWARD_CHANCE 0.2
#macro ARCADE_FULLRESTORE_WEIGHT 1
#macro ARCADE_COMMON_WEIGHT 3
#macro ARCADE_MIN_DECK 5
#macro ARCADE_STAT_STEP { maxHp: 10, maxMana: 10, strength: 1, intelligence: 1, guts: 1, aura: 1 }

function cardBalance() {
    return {
        instantHeal: [15, 25, 35, HEAL_FULL],
        overtimeHeal: [8, 10, 14, 18],
        overtimeHealDur: [2, 2, 3, 3],
        instantMana: [10, 20, 30, MANA_FULL],
        overtimeMana: [6, 8, 12, 16],
        overtimeManaDur: [2, 2, 3, 3],
        buff: [4, 6, 8, 10],
        handCharmStat: [1, 2, 3, 4],
        damageMulSingle: [1, 2, 3, 4],
        damageMulGroup: [1, 1.5, 2, 3],
        forestBagIngredients: [1, 1, 2, 2], // Сумка: сколько ингредиентов
        forestGatherIngredients: [1, 1, 2, 2], // Сбор: сколько ингредиентов
        provokeDuration: [2, 2, 3, 3], // Зелье провокации: длительность
        flaskEmptyMul: [0.3, 0.4, 0.5, 0.6], // колба: слабый физ. удар
        flaskShield: [8, 12, 16, 20], // колба: щит за цветок
        flaskPure: [6, 9, 12, 15], // колба: чистый урон за гриб
        flaskExtend: [1, 1, 2, 2], // колба: +ходы негативным эффектам(лист)
        flaskLifestealMul: [1, 2, 3, 4], // колба: цветок+гриб, множитель урона
        flaskLifestealShare: [0.5, 0.5, 0.6, 0.6], // доля урона в лечение/щит
        flaskHeal: [10, 15, 20, 25], // колба: цветок+лист, лечение
        flaskPoisonMul: [1, 2, 3, 4], // колба: гриб+лист, множитель удара
        flaskPoisonValue: [4, 5, 6, 7], // колба: сила яда
        flaskPoisonDur: [2, 2, 3, 3], // колба: длительность яда
        flaskPoisonChance: [0.6, 0.7, 0.8, 0.9], // колба: шанс яда
        engineerArmorDuration: [2, 2, 3, 3],
        engineerArmorCharges: [1, 1, 2, 2],
        engineerCatapultHit: [3, 4, 5, 6],
        engineerTorpedoHit: [3, 4, 5, 6],
        cost: {
            physicalSingle: [2, 3, 4, 5],
            physicalMulti: [4, 5, 6, 7],
            magical: [3, 4, 5, 6],
            instantHeal: [3, 4, 5, 6],
            overtimeHeal: [2, 3, 4, 5],
            other: [3, 4, 5, 6]
        }
    }
}

function currentZoneId() {
    return ZoneId.Forest
}

function difficultyLevel() {
    return round(stageFrac() * zoneProgression(currentZoneId()).maxLevel)
}

function affixSpriteSlot(assetName) {
    var asset = asset_get_index(assetName)
    return (asset >= 0 && sprite_exists(asset)) ? asset : undefined
}

function affixSpriteSet(idle, attack, cast, spell, dance, ko) {
    var set = {}
    var value
    value = affixSpriteSlot(idle)
    if (value != undefined) { 
        set.idle = value 
    }
    
    value = affixSpriteSlot(attack)
    if (value != undefined) { 
        set.attack = value 
    }
    
    value = affixSpriteSlot(cast)
    if (value != undefined) { 
        set.cast = value 
    }
    
    value = affixSpriteSlot(spell)
    if (value != undefined) { 
        set.spell = value 
    }
    
    value = affixSpriteSlot(dance)
    if (value != undefined) { 
        set.dance = value 
    }
    
    value = affixSpriteSlot(ko)
    if (value != undefined) { 
        set.ko = value 
    }
    return set
}

function igniteSpritesForKind(kind) {
    switch (kind) {
        case EnemyKind.CrackerNut:
            return affixSpriteSet(
                "sprCrackerNutIgniteIdle", 
                "sprCrackerNutIgniteHit",
                "sprCrackerNutIgniteCast", 
                "sprCrackerNutIgniteCast", 
                "", 
                "sprCrackerNutIgniteIdle"
            )
        case EnemyKind.Mushroom:
            return affixSpriteSet(
                "sprMushroomIgniteIdle", 
                "sprMushroomIgniteHit", 
                "sprMushroomIgniteCast", 
                "sprMushroomIgniteCast", 
                "", 
                "sprMushroomIgniteIdle"
            )
        case EnemyKind.Flower:
            return affixSpriteSet(
                "sprPowerFlowerIgniteIdle", 
                "sprPowerFlowerIgniteHit", 
                "sprPowerFlowerIgniteCast", 
                "sprPowerFlowerIgniteSpell", 
                "", 
                "sprPowerFlowerIgniteIdle"
            )
        case EnemyKind.Leaf:
            return affixSpriteSet(
                "sprLeafIgniteIdle", 
                "sprLeafIgniteHit", 
                "sprLeafIgniteCast", 
                "sprLeafIgniteCast", 
                "", 
                "sprLeafIgniteIdle"
            )
        default:
            return undefined
    }
}

function battleDifficulty(zoneId = undefined) {
    zoneId = zoneId ?? currentZoneId()
    switch (zoneId) {
        case ZoneId.Forest:
        default:
            return {
                statPoints: function(level) { return floor(level / ENEMY_WIN_INTERVAL) * ENEMY_WIN_BONUS },
                statWeights: { strength: 1, intelligence: 1, hp: 1, maxHp: 1 },
                affixes: [
                    {
                        id: "ignite",
                        roll: function(level) {
                            var base = (level >= 50) ? 0.4 : ((level >= 25) ? 0.2 : 0)
                            return clamp(base + nightValue() * 0.2, 0, 1)
                        },
                        statMult: { strength: 3, intelligence: 3, hp: 3, maxHp: 3 },
                        mark: "isIgnited",
                        chanceField: "igniteEffectChance",
                        effectChance: 0.1,
                        sprites: undefined,
                        spritesForKind: igniteSpritesForKind,
                        blend: undefined
                    }
                ],
                enemyCount: [
                    { maxLevel: 10, mn: 2, mx: 3 },
                    { maxLevel: 25, mn: 3, mx: 4 },
                    { maxLevel: 50, mn: 4, mx: 5 },
                    { maxLevel: 1000000, mn: 5, mx: 5 }
                ],
                enemyPool: [createCrackerNut, createMushroom, createFlower, createLeaf],
                limitedEnemy: undefined,
                limitedChance: 3
            }
    }
}

function enemyCountForLevel(difficulty, level) {
    var tiers = difficulty.enemyCount
    for (var index = 0; index < array_length(tiers); index++) {
        if (level < tiers[index].maxLevel) { return { mn: tiers[index].mn, mx: tiers[index].mx } }
    }
    var last = tiers[array_length(tiers) - 1]
    return { mn: last.mn, mx: last.mx }
}

function zoneContent(zoneId = undefined) {
    zoneId = zoneId ?? currentZoneId()
    var cardIds = global.CardId
    var sections = array_create(4, undefined)
    switch (zoneId) {
        case ZoneId.Forest:
        default:
            sections[Section.TopLeft] = {
                compositions: [
                    [createCrackerNut, createCrackerNut],
                    [createCrackerNut, createLeaf],
                    [createCrackerNut, createLeaf, createCrackerNut],
                    [createCrackerNut, createCrackerNut, createCrackerNut]
                ]
            }
            sections[Section.TopRight] = {
                compositions: [
                    [createMushroom, createMushroom],
                    [createMushroom, createFlower],
                    [createMushroom, createLeaf, createFlower],
                    [createMushroom, createMushroom, createMushroom]
                ]
            }
            sections[Section.BottomRight] = {
                compositions: [
                    [createFlower, createFlower],
                    [createMushroom, createFlower],
                    [createMushroom, createLeaf, createFlower],
                    [createFlower, createFlower, createFlower]
                ]
            }
            sections[Section.BottomLeft] = {
                compositions: [
                    [createCrackerNut, createLeaf, createFlower],
                    [createCrackerNut, createLeaf, createMushroom],
                    [createMushroom, createCrackerNut, createFlower],
                    [createLeaf, createLeaf, createFlower]
                ]
            }
            return {
                rewardAlways: [
                    cardIds.physicalDamageSingleTarget, // атака одного врага
                    cardIds.physicalDamageStunChanceSingleTarget, // атака с шансом оглушения
                    cardIds.physicalDamageBleedChanceSingleTarget, // атака с шансом кровотечения
                    cardIds.physicalDamageWeakenChanceSingleTarget, // атака с шансом слабости
                    cardIds.instantHealSingleTarget, // восстановление hp
                    cardIds.instantManaGainSingleTarget, // восстановление mp
                    cardIds.buffPhysicalDamageSingleTarget, // усиление физ урона
                    cardIds.buffMagicalDamageSingleTarget, // усиление маг урона
                    cardIds.buffPhysicalProtectionSingleTarget, // усиление физ защиты
                    cardIds.buffMagicalProtectionSingleTarget, // усиление маг защиты
                    cardIds.findWeakness, // поиск слабости врага
                    cardIds.magicalDamageBurnChanceSingleTarget, // атака огнём
                    cardIds.magicalDamageSingleTarget // атака звёздной энергией
                ],
                rewardNightOnly: [
                    cardIds.physicalDamageBombChanceSingleTarget, // атака с шансом взрыва
                    cardIds.physicalDamageVampChanceSingleTarget, // атака с шансом вампиризма
                    cardIds.overtimeHealSingleTarget, // постепенное восстановление hp
                    cardIds.overtimeManaGainSingleTarget, // постепенное восстановление mp
                    cardIds.debuffPhysicalDamageSingleTarget, // снижение физ атаки врага
                    cardIds.debuffMagicalDamageSingleTarget, // снижение маг атаки врага
                    cardIds.debuffPhysicalProtectionSingleTarget, // снижение физ защиты врага
                    cardIds.debuffMagicalProtectionSingleTarget, // снижение маг защиты врага
                    cardIds.magicalDamageStunChanceSingleTarget, // атака молнией
                    cardIds.magicalDamageFreezeChanceSingleTarget // атака льдом
                ],
                rewardAfterBoss: [
                    cardIds.summonAttackPuppet,
                    cardIds.summonMagicPuppet,
                    cardIds.summonHealPuppet,
                    cardIds.summonBuffPuppet,
                    cardIds.shuffleDeck,
                    cardIds.resurrection,
                    cardIds.copyNextPlayedCard
                ],
                rewardForestSet: [
                    cardIds.forestSupplyBag,
                    cardIds.forestGather,
                    cardIds.forestProvoke,
                    cardIds.forestFlask,
                    cardIds.forestRandomPotion // случайное зелье
                ],
                questCards: [
                    cardIds.stealCard
                ],
                // Карты, которые продаются только в магазине
                shopCards: [
                    { id: cardIds.shuffleDeck, price: 600 }, // перемешивает колоду
                    { id: cardIds.resurrection, price: 1000 }, // воскрешение павшего союзника
                    { id: cardIds.copyNextPlayedCard, price: 1000 } // копирование следующей разыгранной карты
                ],
                rewardRarities: [CardsRarity.Default],
                regionEnemyTypes: [oCrakerNutSmall, oMushroomSmall, oFlowerSmall, oLeafSmall],
                sections: sections
            }
    }
}

function brainPreset(brainType) {
    switch (brainType) {
        case AiBrainType.Brute: return { 
            weights: { 
                aggression: 1.4, 
                support: 0.1, 
                control: 0.3, 
                lethalBonus: 50, 
                focusFire: 10, 
                thrift: 0.2 
            }, 
            policy: AiPolicy.Softmax, 
            temperature: 0.4, 
            rules: [] 
        }
        case AiBrainType.Skirmisher: return { 
            weights: { 
                aggression: 1.0, 
                support: 0.2, 
                control: 0.5, 
                lethalBonus: 35, 
                focusFire: 14, 
                thrift: 0.4 
            }, 
            policy: AiPolicy.Softmax, 
            temperature: 0.5, 
            rules: [] 
        }
        case AiBrainType.Healer: return { 
            weights: { 
                aggression: 0.4, 
                support: 1.3, 
                control: 0.4, 
                lethalBonus: 20, 
                focusFire: 4, 
                thrift: 0.6 
            }, 
            policy: AiPolicy.Softmax, 
            temperature: 0.6, 
            rules: [] 
        }
        case AiBrainType.Controller: return { 
            weights: { 
                aggression: 0.7, 
                support: 0.6, 
                control: 1.2, 
                lethalBonus: 25, 
                focusFire: 6, 
                thrift: 0.8 
            }, 
            policy: AiPolicy.Softmax, 
            temperature: 0.7, 
            rules: [] 
        }
        case AiBrainType.Boss: return { 
            weights: { 
                aggression: 1.1, 
                support: 0.7, 
                control: 0.6, 
                lethalBonus: 60, 
                focusFire: 12, 
                thrift: 0.3 
            }, 
            policy: AiPolicy.Softmax, 
            temperature: 0.35, 
            rules: [
                {
                    when: function(ctx) { 
                        return ctx.actor.hp < ctx.actor.maxHp * AI_BOSS_SUMMON_HP_FRACTION 
                    },
                    move: function(ctx) {
                        var card = findCardInHand(ctx.actor, cardSummonsPuppet)
                        if (card == undefined) {
                            return undefined
                        }
                        return { card: card, target: ctx.actor }
                    }
                }
            ] 
        }
        default: return { 
            weights: { 
                aggression: 1.0, 
                support: 0.4, 
                control: 0.5, 
                lethalBonus: 40, 
                focusFire: 8, 
                thrift: 0.5 
            }, 
            policy: AiPolicy.Softmax, 
            temperature: 0.6, 
            rules: [] 
        }
    }
}