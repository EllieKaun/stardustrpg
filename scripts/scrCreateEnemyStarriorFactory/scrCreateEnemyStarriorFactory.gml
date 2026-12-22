function createCrackerNut(rarity = CardsRarity.Default) {
    var variant = crackerNutVariant(rarity)
    var starrior = createStarrior("CrackerNut",
        sprCrackerNutIdle, sprCrackerNutHit, sprCrackerNutCast, sprCrackerNutCast, sprCrackerNutIdle, noone,
        variant.hp, variant.hp,  0, 0,  1, 1, variant.strength, variant.intelligence, variant.aura, variant.guts,
        variant.deck,
        [ StatusNames.Stun ]); // слабость: Оглушение
    starrior.kind = EnemyKind.CrackerNut
    starrior.brain = brainPreset(AiBrainType.Brute)
    return starrior
}

function crackerNutVariant(rarity) {
    switch (irandom(2)) {
        case 0: return {
            hp: 9, strength: 3, intelligence: 0, aura: 0, guts: 0,
            deck: [
                createPhysicalDamageSingleTargetCard(rarity),
                createPhysicalDamageSingleTargetCard(rarity),
                createCardBuffPhysicalDamageSingleTarget(rarity),
                createPhysicalDamageBleedingChanseSingleTargetCard(rarity),
                createPhysicalDamageWeakeningChanseSingleTargetCard(rarity),
                createPhysicalDamageStunChanseSingleTargetCard(rarity)
            ]
        }
        case 1: return {
            hp: 11, strength: 2, intelligence: 0, aura: 0, guts: 1,
            deck: [
                createPhysicalDamageStunChanseSingleTargetCard(rarity),
                createPhysicalDamageStunChanseSingleTargetCard(rarity),
                createPhysicalDamageSingleTargetCard(rarity),
                createPhysicalDamageSingleTargetCard(rarity),
                createPhysicalDamageBombChanseSingleTargetCard(rarity),
                createCardBuffPhysicalDamageSingleTarget(rarity)
            ]
        }
        default: return {
            hp: 10, strength: 2, intelligence: 0, aura: 0, guts: 1,
            deck: [
                createPhysicalDamageMultipleTargetCard(rarity),
                createPhysicalDamageStunChanseMultipleTargetCard(rarity),
                createPhysicalDamageSingleTargetCard(rarity),
                createPhysicalDamageSingleTargetCard(rarity),
                createCardBuffPhysicalDamageSingleTarget(rarity),
                createPhysicalDamageBleedingChanseSingleTargetCard(rarity)
            ]
        }
    }
}

function createLeaf(rarity = CardsRarity.Default) {
    var variant = leafVariant(rarity)
    var starrior = createStarrior("Leaf",
        HealLeafIdle, HealLeafAtk, HealLeafCast, HealLeafCast, HealLeafIdle, noone,
        variant.hp, variant.hp,  0, 0,  1, 1,  variant.strength, variant.intelligence, variant.aura, variant.guts,
        variant.deck,
        [ StatusNames.Burn ]) // слабость: Огонь
    starrior.kind = EnemyKind.Leaf
    starrior.brain = brainPreset(AiBrainType.Healer)
    return starrior
}

function leafVariant(rarity) {
    switch (irandom(2)) {
        case 0: return {
            hp: 13, strength: 1, intelligence: 1, aura: 1, guts: 0,
            deck: [
                createInstantHealSingleTargetCard(rarity),
                createOvertimeHealSingleTargetCard(rarity),
                createCardBuffMagicalProtectionSingleTarget(rarity),
                createPhysicalDamageSingleTargetCard(rarity),
                createPhysicalDamageSingleTargetCard(rarity),
                createRemoveStatusBurnSingleTargetCard()
            ]
        }
        case 1: return {
            hp: 11, strength: 2, intelligence: 1, aura: 0, guts: 0,
            deck: [
                createPhysicalDamageWeakeningChanseSingleTargetCard(rarity),
                createPhysicalDamageWeakeningChanseSingleTargetCard(rarity),
                createCardDebuffPhysicalDamageSingleTarget(rarity),
                createCardDebuffMagicalDamageSingleTarget(rarity),
                createInstantHealSingleTargetCard(rarity),
                createPhysicalDamageSingleTargetCard(rarity)
            ]
        }
        default: return {
            hp: 14, strength: 1, intelligence: 1, aura: 1, guts: 1,
            deck: [
                createInstantMultipleTargetsHealCard(rarity),
                createCardBuffAnyProtectionMultipleTarget(rarity),
                createInstantHealSingleTargetCard(rarity),
                createOvertimeHealSingleTargetCard(rarity),
                createRemoveStatusBurnSingleTargetCard(),
                createPhysicalDamageSingleTargetCard(rarity)
            ]
        }
    }
}

function createMushroom(rarity = CardsRarity.Default) {
    var variant = mushroomVariant(rarity)
    var starrior = createStarrior("Mushroom",
        sprMushroomIdle, sprMushroomAttack, sprMushroomCast, sprMushroomCast, sprMushroomIdle, noone,
        variant.hp, variant.hp,  0, 0,  1, 1,  variant.strength, variant.intelligence, variant.aura, variant.guts,
        variant.deck,
        [ StatusNames.Bomb ]) // слабость: Взрыв
    starrior.kind = EnemyKind.Mushroom
    starrior.brain = brainPreset(AiBrainType.Brute)
    return starrior
}

function mushroomVariant(rarity) {
    switch (irandom(2)) {
        case 0: return {
            hp: 9, strength: 3, intelligence: 0, aura: 0, guts: 0,
            deck: [
                createPhysicalDamageVampirismChanseSingleTargetCard(rarity),
                createPhysicalDamageVampirismChanseSingleTargetCard(rarity),
                createPhysicalDamageSingleTargetCard(rarity),
                createCardDebuffPhysicalProtectionSingleTarget(rarity),
                createCardBuffPhysicalDamageSingleTarget(rarity),
                createPhysicalDamageBleedingChanseSingleTargetCard(rarity)
            ]
        }
        case 1: return {
            hp: 9, strength: 2, intelligence: 0, aura: 0, guts: 1,
            deck: [
                createCardDebuffPhysicalProtectionSingleTarget(rarity),
                createCardDebuffPhysicalProtectionSingleTarget(rarity),
                createCardDebuffMagicalProtectionSingleTarget(rarity),
                createPhysicalDamageSingleTargetCard(rarity),
                createPhysicalDamageSingleTargetCard(rarity),
                createPhysicalDamageVampirismChanseSingleTargetCard(rarity)
            ]
        }
        default: return {
            hp: 8, strength: 2, intelligence: 0, aura: 0, guts: 0,
            deck: [
                createPhysicalDamageVampirismChanceMultipleTargetCard(rarity),
                createPhysicalDamageBleedingChanseMultipleTargetCard(rarity),
                createPhysicalDamageVampirismChanseSingleTargetCard(rarity),
                createCardDebuffPhysicalProtectionSingleTarget(rarity),
                createPhysicalDamageSingleTargetCard(rarity),
                createPhysicalDamageSingleTargetCard(rarity)
            ]
        }
    }
}

function createFlower(rarity = CardsRarity.Default) {
    var variant = flowerVariant(rarity)
    var starrior = createStarrior("Flower",
        sprPowerFlowerIdle, sprPowerFlowerAttack, sprPowerFlowerSpell, sprPowerFlowerCast, sprPowerFlowerIdle, noone,
        variant.hp, variant.hp,  0, 0,  1, 1,  variant.strength, variant.intelligence, variant.aura, variant.guts,
        variant.deck,
        [ StatusNames.Freeze ]) // слабость: Лёд
    starrior.kind = EnemyKind.Flower
    starrior.brain = brainPreset(AiBrainType.Skirmisher)
    return starrior
}

function flowerVariant(rarity) {
    switch (irandom(2)) {
        case 0: return {
            hp: 8, strength: 1, intelligence: 3, aura: 0, guts: 0,
            deck: [
                createMagicalDamageBurnChanseSingleTargetCard(rarity),
                createMagicalDamageBurnChanseSingleTargetCard(rarity),
                createMagicalDamageSingleTargetCard(rarity),
                createCardBuffMagicalDamageSingleTarget(rarity),
                createMagicalDamageStunChanseSingleTargetCard(rarity),
                createPhysicalDamageSingleTargetCard(rarity)
            ]
        }
        case 1: return {
            hp: 9, strength: 1, intelligence: 3, aura: 1, guts: 0,
            deck: [
                createMagicalDamageFreezingChanceSingleTargetCard(rarity),
                createMagicalDamageFreezingChanceSingleTargetCard(rarity),
                createMagicalDamageStunChanseSingleTargetCard(rarity),
                createMagicalDamageSingleTargetCard(rarity),
                createCardCreateTemporaryWeaknessMagicalDamageSingleTarget(rarity),
                createCardBuffMagicalDamageSingleTarget(rarity)
            ]
        }
        default: return {
            hp: 8, strength: 1, intelligence: 3, aura: 0, guts: 0,
            deck: [
                createCardCreateTemporaryWeaknessMagicalDamageSingleTarget(rarity),
                createMagicalDamageMultipleTargetCard(rarity),
                createMagicalDamageStunChanseSingleTargetCard(rarity),
                createMagicalDamageSingleTargetCard(rarity),
                createMagicalDamageSingleTargetCard(rarity),
                createCardBuffMagicalDamageSingleTarget(rarity)
            ]
        }
    }
}

// Иконка врага для подписи «*иконка* разыгрывает *карта*» - по спрайту ожидания (огненные варианты свои)
function enemyIconSprite(unit) {
    if (!instance_exists(unit)) { return noone }
    switch (unit.spriteActionIdle) {
        case sprCrackerNutIdle: return sprEnemyIconCrackerNut
        case sprCrackerNutIgniteIdle: return sprEnemyIconCrackerNutIgnite
        case HealLeafIdle: return sprEnemyIconLeaf
        case sprLeafIgniteIdle: return sprEnemyIconLeafIgnite
        case sprMushroomIdle: return sprEnemyIconMushroom
        case sprMushroomIgniteIdle: return sprEnemyIconMushroomIgnite
        case sprPowerFlowerIdle: return sprEnemyIconFlower
        case sprPowerFlowerIgniteIdle: return sprEnemyIconFlowerIgnite
        case MasterPuppetIdle: return sprEnemyIconPuppetMaster
        case scrWarriorPuppetIdle: return sprEnemyIconPuppetWarrior
        case scrWizardPuppetIIdle: return sprEnemyIconPuppetWizard
        case scrHealerPuppetIdle: return sprEnemyIconPuppetHealer
        case sprPriestPuppetIdle: return sprEnemyIconPuppetPriest
    }
    return noone
}

function createPuppetMaster() {
    var starrior = createStarrior("Puppet Master",
        MasterPuppetIdle, MasterPuppetAtk, MasterPuppetCast, MasterPuppetCast, MasterPuppetIdle, noone,
        40, 40,  0, 0,  2, 2,  /*str*/10, /*int*/12, /*aura*/6, /*guts*/6,
        [
            createMagicalDamageSingleTargetCard(),
            createPhysicalDamageVampirismChanseSingleTargetCard(),
            createPhysicalDamageSingleTargetCard(),
            createSummonAttackPuppetCard(),
            createSummonMagicPuppetCard(),
            createSummonBuffPuppetCard(),
            createSummonAttackPuppetCard(),
            createSummonHealPuppetCard(),
        ],
        [ StatusNames.Freeze ]) // слабость: Лёд
    starrior.kind = EnemyKind.PuppetMaster
    starrior.brain = brainPreset(AiBrainType.Boss)
    return starrior
}
