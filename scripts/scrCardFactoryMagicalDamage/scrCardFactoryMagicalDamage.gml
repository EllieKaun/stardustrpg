// Атака звездной энергией одного врага
function createMagicalDamageSingleTargetCard(rarity = CardsRarity.Default) {
    var targetType = TargetTypes.SingleEnemyTarget
    return new Card(
        "MagicalDamageSingleTargetCard",
        rarity,
        targetType,
        StarriorStates.Cast,
        1,
        [ StarEnergyDamage(DamageEffect(DamageTypes.Magical, getDamageMultiplierOnRarityAndTarget(rarity, targetType), StarEnergy, StarMagic)) ],
        mgcCard,
        starsSingleTarget,
        commonBorder,
        mpCostToken,
        "deals minor star energy damage (single)",
        sprHighResMagicalDaageSingleTarget
    )
}

function createMagicalDamageHandScalingSingleTargetCard(rarity = CardsRarity.Default) {
    var targetType = TargetTypes.SingleEnemyTarget
    return new Card(
        "MagicalDamageHandScalingSingleTargetCard",
        rarity,
        targetType,
        StarriorStates.Cast,
        1,
        [ StarEnergyDamage(HandScalingDamageEffect(DamageTypes.Magical,
            getDamageMultiplierOnRarityAndTarget(rarity, targetType),
            HandScaling.FewerCards, StarEnergy, StarMagic)) ],
        mgcCard,
        starsSingleTarget,
        commonBorder,
        mpCostToken,
        "deals star energy damage, grows the fewer cards in hand (single)",
        sprHighResMagicalDaageSingleTarget
    )
}

// Атака звездной энергией группы врагов
function createMagicalDamageMultipleTargetCard(rarity = CardsRarity.Default) {
    var targetType = TargetTypes.AllEnemies
    return new Card(
        "MagicalDamageMultipleTargetCard",
        rarity,
        targetType,
        StarriorStates.Cast,
        groupAttackEnergy(),
        [ StarEnergyDamage(DamageEffect(DamageTypes.Magical, getDamageMultiplierOnRarityAndTarget(rarity, targetType), StarEnergy, StarMagic)) ],
        mgcCard,
        starsGroup,
        commonBorder,
        mpCostToken,
        "deals minor star energy damage (group)",
        sprHighResMagicalDamageGroup
    )
}

// Атака молнией одного врага - (Имеет шанс шокировать врага. Враг не можетдействовать х ходов)
function createMagicalDamageStunChanseSingleTargetCard(rarity = CardsRarity.Default) {
    var targetType = TargetTypes.SingleEnemyTarget
    return new Card(
        "MagicalDamageStunChanseSingleTarget",
        rarity,
        targetType,
        StarriorStates.Cast,
        1,
        [
            DamageEffect(DamageTypes.Magical, getDamageMultiplierOnRarityAndTarget(rarity, targetType), lightningStrike, LightningMagic),
            ShockEffect(1, 0.1)
        ],
        mgcCard,
        lightningSingleTarget,
        commonBorder,
        mpCostToken,
        "deals minor lightning damage (single)",
        sprHighResLightningSingleTarget
    )
}

// Атака молнией группы врагов - (Имеет шанс шокировать врагов. Враги не могут действовать х ходов)
function createMagicalDamageStunChanseMultipleTargetsCard(rarity = CardsRarity.Default) {
    var targetType = TargetTypes.AllEnemies
    return new Card(
        "MagicalDamageStunChanseMultipleTarget",
        rarity,
        targetType,
        StarriorStates.Cast,
        groupAttackEnergy(),
        [
            DamageEffect(DamageTypes.Magical, getDamageMultiplierOnRarityAndTarget(rarity, targetType), lightningStrike, LightningMagic),
            ShockEffect(1, 0.1)
        ],
        mgcCard,
        lightningGroup,
        commonBorder,
        mpCostToken,
        "deals minor lightning damage (group)",
        sprHighResLightningGroup
    )
}

// Атака огнем одного врага - (Имеет шанс поджечь врага. Враг получает магический урон х ходов)
function createMagicalDamageBurnChanseSingleTargetCard(rarity = CardsRarity.Default) {
    var targetType = TargetTypes.SingleEnemyTarget
    return new Card(
        "MagicalDamageBurnChanceSingleTarget",
        rarity,
        targetType,
        StarriorStates.Cast,
        1,
        [
            DamageEffect(DamageTypes.Magical, getDamageMultiplierOnRarityAndTarget(rarity, targetType), flameStrike, FireMagic),
            Burn(2, 1, 0.1)
        ],
        mgcCard,
        fireballSingleTarget,
        commonBorder,
        mpCostToken,
        "deals minor fire damage (single)",
        sprHighResFireDamageSingleTarget
    )
}

// Атака огнем группы врагов - (Имеет шанс поджечь врагов. Враги получают магический урон х ходов)
function createMagicalDamageBurnChanseMultipleTargetCard(rarity = CardsRarity.Default) {
    var targetType = TargetTypes.AllEnemies
    return new Card(
        "MagicalDamageBurnChanceMultipleTarget",
        rarity,
        targetType,
        StarriorStates.Cast,
        groupAttackEnergy(),
        [
            DamageEffect(DamageTypes.Magical, getDamageMultiplierOnRarityAndTarget(rarity, targetType), flameStrike, FireMagic),
            Burn(2, 1, 0.1)
        ],
        mgcCard,
        fireballGroup,
        commonBorder,
        mpCostToken,
        "deals minor fire damage (group)",
        sprHighResFireDamageGroup
    )
}
// Атака льдом одного врага - (Имеет шанс заморозить врага. Замороженный враг получает повышенный физ урон х количество ходов)
function createMagicalDamageFreezingChanceSingleTargetCard(rarity = CardsRarity.Default) {
    var targetType = TargetTypes.SingleEnemyTarget
    return new Card(
        "MagicalDamageFreezingChanceSingleTarget",
        rarity,
        targetType,
        StarriorStates.Cast,
        1,
        [
            DamageEffect(DamageTypes.Magical, getDamageMultiplierOnRarityAndTarget(rarity, targetType), iceStrike, IceMagic),
            FreezeEffect(1, 0.1)
        ],
        mgcCard,
        iceSingleTarget,
        commonBorder,
        mpCostToken,
        "deals minor ice damage (single)",
        sprHighResIceDamageSingleGroup
    )
}

// Атака льдом группы врагов - (Имеет шанс заморозить врагов. Замороженные враги получают повышенный физ урон х количество ходов)
function createMagicalDamageFreezingChanceMultipleTargetCard(rarity = CardsRarity.Default) {
    var targetType = TargetTypes.AllEnemies
    return new Card(
        "MagicalDamageFreezingChanceMultipleTarget",
        rarity,
        targetType,
        StarriorStates.Cast,
        groupAttackEnergy(),
        [
            DamageEffect(DamageTypes.Magical, getDamageMultiplierOnRarityAndTarget(rarity, targetType), iceStrike, IceMagic),
            FreezeEffect(1, 0.1)
        ],
        mgcCard,
        iceGroup,
        commonBorder,
        mpCostToken,
        "deals minor ice damage (group)",
        sprHighResIceDamageGroup
    )
}


