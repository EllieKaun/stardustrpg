// Атака одного врага
function createPhysicalDamageSingleTargetCard(rarity = CardsRarity.Default) {
    var targetType = TargetTypes.SingleEnemyTarget
    return new Card(
        "PhysicalDamageSingleTargetCard",
        rarity,
        targetType,
        StarriorStates.Attack,
        1,
        [ DamageEffect(DamageTypes.Physical, getDamageMultiplierOnRarityAndTarget(rarity, targetType)) ],
        atcCard,
        atcSingleTarget,
        commonBorder,
        hpCostToken,
        "deals minor physical damage (single)",
        sprHighResDamageSingleEnemy
    )
}

// Атака группы врагов
function createPhysicalDamageMultipleTargetCard(rarity = CardsRarity.Default) {
    var targetType = TargetTypes.AllEnemies
    return new Card(
        "PhysicalDamageMultipleTargetCard",
        rarity,
        targetType,
        StarriorStates.Attack,
        groupAttackEnergy(),
        [ DamageEffect(DamageTypes.Physical, getDamageMultiplierOnRarityAndTarget(rarity, targetType)) ],
        atcCard,
        atcGroup,
        commonBorder,
        hpCostToken,
        "deals minor physical damage (group)",
        sprHighResDamageGroup
    )
}

// Атака с шансом оглушения одного врага - (враг не может действовать х ходов)
function createPhysicalDamageStunChanseSingleTargetCard(rarity = CardsRarity.Default) {
    var targetType = TargetTypes.SingleEnemyTarget
    return new Card(
        "PhysicalDamageStunChanseSingleTargetCard",
        rarity,
        targetType,
        StarriorStates.Attack,
        1,
        [
            DamageEffect(DamageTypes.Physical, getDamageMultiplierOnRarityAndTarget(rarity, targetType)),
            StunEffect(1, 0.1)
        ],
        atcCard,
        stunSingleTarget,
        commonBorder,
        hpCostToken,
        "deals minor physical damage, may stun (single)",
        sprHighResDamageStunChanseSingleEnemy
    )
}

// Атака с шансом оглушения группы врагов - (враги не могут действовать х ходов)
function createPhysicalDamageStunChanseMultipleTargetCard(rarity = CardsRarity.Default) {
    var targetType = TargetTypes.AllEnemies
    return new Card(
        "PhysicalDamageStunChanseMultipleTargetCard",
        rarity,
        targetType,
        StarriorStates.Attack,
        groupAttackEnergy(),
        [
            DamageEffect(DamageTypes.Physical, getDamageMultiplierOnRarityAndTarget(rarity, targetType)),
            StunEffect(1, 0.1)
        ],
        atcCard,
        stunGroup,
        commonBorder,
        hpCostToken,
        "deals minor physical damage, may stun (group)",
        sprHighResDamageStunChanseGroup
    )
}

// Атака с шансом кровотечения одного врага - (враг получает физический урон х ходов)
function createPhysicalDamageBleedingChanseSingleTargetCard(rarity = CardsRarity.Default) {
    var targetType = TargetTypes.SingleEnemyTarget
    return new Card(
        "PhysicalDamageBleedingChanseSingleTargetCard",
        rarity,
        targetType,
        StarriorStates.Attack,
        1,
        [
            // звук удара выключен: вместо него звучит порез из Bleeding
            DamageEffect(DamageTypes.Physical, getDamageMultiplierOnRarityAndTarget(rarity, targetType), slice, noone),
            Bleeding(2, 1, 0.1)
        ],
        atcCard,
        bleedSingleTarget,
        commonBorder,
        hpCostToken,
        "deals minor physical damage, may cause bleeding (single)",
        sprHighResBleedingChanseSingleTarget
    )
}

// Атака с шансом кровотечения группы врагов - (враги получают физический урон х ходов)
function createPhysicalDamageBleedingChanseMultipleTargetCard(rarity = CardsRarity.Default) {
    var targetType = TargetTypes.AllEnemies
    return new Card(
        "PhysicalDamageBleedingChanseMultipleTargetCard",
        rarity,
        targetType,
        StarriorStates.Attack,
        groupAttackEnergy(),
        [
            // звук удара выключен: вместо него звучит порез из Bleeding
            DamageEffect(DamageTypes.Physical, getDamageMultiplierOnRarityAndTarget(rarity, targetType), slice, noone),
            Bleeding(2, 1, 0.1)
        ],
        atcCard,
        bleedGroup,
        commonBorder,
        hpCostToken,
        "deals minor physical damage, may cause bleeding (group)",
        sprHighResDamageBleedingChanseGroup
    )
}

// Атака с шансом взрыва одного врага - (враг получает большой урон сразу)
function createPhysicalDamageBombChanseSingleTargetCard(rarity = CardsRarity.Default) {
    var targetType = TargetTypes.SingleEnemyTarget
    return new Card(
        "PhysicalDamageBombChanseSingleTargetCard",
        rarity,
        targetType,
        StarriorStates.Attack,
        1,
        [
            DamageEffect(DamageTypes.Physical, getDamageMultiplierOnRarityAndTarget(rarity, targetType), bombEffect),
            BombEffect(DamageTypes.Physical, getDamageMultiplierOnRarityAndTarget(rarity, targetType), 0.1)
        ],
        atcCard,
        bombSingleTarget,
        commonBorder,
        hpCostToken,
        "deals minor physical damage with a bomb blast (single)",
        sprHighResDamageBombChanseSingleTarget
    )
}

// Атака с шансом взрыва группы врагов - (враги получают большой урон сразу)
function createPhysicalDamageBombChanseMultipleTargetCard(rarity = CardsRarity.Default) {
    var targetType = TargetTypes.AllEnemies
    return new Card(
        "PhysicalDamageBombChanseMultipleTargetCard",
        rarity,
        targetType,
        StarriorStates.Attack,
        groupAttackEnergy(),
        [
            DamageEffect(DamageTypes.Physical, getDamageMultiplierOnRarityAndTarget(rarity, targetType), bombEffect),
            BombEffect(DamageTypes.Physical, getDamageMultiplierOnRarityAndTarget(rarity, targetType), 0.1)
        ],
        atcCard,
        bombGroup,
        commonBorder,
        hpCostToken,
        "deals minor physical damage with a bomb blast (group)",
        sprHighResDamageBombChanseGroup
    )
}

// Атака с шансом слабости одного врага
function createPhysicalDamageWeakeningChanseSingleTargetCard(rarity = CardsRarity.Default) {
    var targetType = TargetTypes.SingleEnemyTarget
    return new Card(
        "PhysicalDamageWeakeningChanseSingleTargetCard",
        rarity,
        targetType,
        StarriorStates.Attack,
        1,
        [
            DamageEffect(DamageTypes.Physical, getDamageMultiplierOnRarityAndTarget(rarity, targetType)),
            WeakeningEffect(1, 0.1, Timing.Overtime)
        ],
        atcCard,
        exhSingleTarget,
        commonBorder,
        hpCostToken,
        "deals minor physical damage, may weaken (single)",
        sprHighResDamageExhaustChanseSIngleTarget
    )
}

// Атака с шансом слабости группы врагов
function createPhysicalDamageWeakeningChanseMultipleTargetCard(rarity = CardsRarity.Default) {
    var targetType = TargetTypes.AllEnemies
    return new Card(
        "PhysicalDamageWeakeningChanseMultipleTargetCard",
        rarity,
        targetType,
        StarriorStates.Attack,
        groupAttackEnergy(),
        [
            DamageEffect(DamageTypes.Physical, getDamageMultiplierOnRarityAndTarget(rarity, targetType)),
            WeakeningEffect(1, 0.1, Timing.Overtime)
        ],
        atcCard,
        exhGroup,
        commonBorder,
        hpCostToken,
        "deals minor physical damage, may weaken (group)",
        sprHighResDamageExhaustChanseSIngleTarget
    )
}

// Атака с шансом вампиризма одного врага - (нанесенный физ урон преобразуется в здоровье)
function createPhysicalDamageVampirismChanseSingleTargetCard(rarity = CardsRarity.Default) {
    var targetType = TargetTypes.SingleEnemyTarget
    return new Card(
        "PhysicalDamageVampirismChanseSingleTargetCard",
        rarity,
        targetType,
        StarriorStates.Attack,
        1,
        [ VampirismEffect(DamageTypes.Physical, getDamageMultiplierOnRarityAndTarget(rarity, targetType), 0.1) ],
        atcCard,
        vampSingleTarget,
        commonBorder,
        hpCostToken,
        "deals minor physical damage, drains health (single)",
        sprHighResDamageVampireChanseSingleTarget
    )
}

// Атака с шансом вампиризма группы врагов - (нанесенный физ урон преобразуется в здоровье)
function createPhysicalDamageVampirismChanceMultipleTargetCard(rarity = CardsRarity.Default) {
    var targetType = TargetTypes.AllEnemies
    return new Card(
        "PhysicalDamageVampirismChanseMultipleTargetCard",
        rarity,
        targetType,
        StarriorStates.Attack,
        groupAttackEnergy(),
        [ VampirismEffect(DamageTypes.Physical, getDamageMultiplierOnRarityAndTarget(rarity, targetType), 0.1) ],
        atcCard,
        vampGroup,
        commonBorder,
        hpCostToken,
        "deals minor physical damage, drains health (group)",
        sprHighResDamageVampireChanseGroup
    )
}

// Атака одного врага
function createPhysicalDamageHandScalingSingleTargetCard(rarity = CardsRarity.Default) {
    var targetType = TargetTypes.SingleEnemyTarget
    return new Card(
        "PhysicalDamageHandScalingSingleTargetCard",
        rarity,
        targetType,
        StarriorStates.Attack,
        1,
        [ HandScalingDamageEffect(DamageTypes.Physical, 
        getDamageMultiplierOnRarityAndTarget(rarity, targetType), 
        HandScaling.MoreCard) ],
        atcCard,
        atcSingleTarget,
        commonBorder,
        hpCostToken,
        "deals minor physical damage scaled by cards number in hand (single)",
        sprHighResDamageSingleEnemy
    )
}