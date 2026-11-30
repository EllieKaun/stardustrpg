function autoDeckRole(character) {
    switch (character) {
        case Characters.Viv: return {
            damageType: DamageTypes.Physical, 
            recovery: EffectTypes.Heal
        }
        case Characters.Safar: return {
            damageType: undefined,
            recovery: EffectTypes.Heal
        }
        case Characters.Fox: return {
            damageType: DamageTyps.Magic,
            recovery: EffectTypes.ManaGain
        }
        default: return {
            damageType: DamageTyps.Magic,
            recovery: EffectTypes.ManaGain
        }
    }
}