/*
 * 
РАСЧЕТ УРОНА:

 Константы

weaknessModifier = 0.1 // WEAKNESS_DAMAGE_MODIFIER
handScalingStep = 2 // HAND_SCALING_STEP
cardsDrawCount = 4 // CARDS_DRAW_COUNT
ingredientDamageMult = 1.5 // INGREDIENT_DAMAGE_MULT (гриб)
weakeningCasterMult = 0.9 // ослабление кастера (хардкод)

1. Чистый урон (True)

finalDamage = cardValue

2. Общая формула физического / магического урона

finalDamage = max(
    round(
        (rawCasterDamage - max(targetDefense, 0)) * (1 + targetPercentModifier)
    ),
    1
)

где rawCasterDamage — урон до защиты цели:

rawCasterDamage = cardMultiplier
                * casterStat
                * ingredientMultiplier
                * handScalingMultiplier
                * weakeningCasterMultiplier

3. Характеристика кастера

casterStat = max(
    casterBaseStat + attackBuffValue - attackDebuffValue,
    0
)

// casterBaseStat = casterStrength (физический урон)
//                = casterIntelligence (магический урон)
// attackBuffValue / attackDebuffValue = 0, если баффа/дебаффа нет

4. Множители сырого урона

ingredientMultiplier = (casterActiveIngredient == Mushroom) ? ingredientDamageMult : 1
weakeningCasterMultiplier = casterHasWeakening ? weakeningCasterMult : 1

5. Защита цели

targetDefense = max(
    targetBaseDefense + protectionBuffValue - protectionDebuffValue,
    0
)

// targetBaseDefense = targetGuts (физический урон)
//                   = targetAura (магический урон)

6. Процентный модификатор цели

targetPercentModifier = (targetHasWeakening ?  0.1 : 0)
                      + (targetHasElementStrength ? -weaknessModifier : 0)
                      + (targetHasElementWeakness ? +weaknessModifier : 0)
                      + (targetInWeakState ? +weaknessModifier : 0)

7. Множитель руки (три варианта)

// обычная карта (нет handScaling)
handScalingMultiplier = 1

// MoreCard — «больше карт в руке = больше урон»
handScalingMultiplier = cardsInHand * handScalingStep          // = cardsInHand * 2

// FewerCards — «меньше карт в руке = больше урон»
missingCards = max(0, cardsDrawCount - 1 - cardsInHand)  // = max(0, 3 - cardsInHand)
handScalingMultiplier = 1 + missingCards * handScalingStep        // = 1 + missingCards * 2

// FewerCards — «меньше карт в руке = больше урон»
missingCards = max(0, cardsDrawCount - 1 - cardsInHand)  // = max(0, 3 - cardsInHand)
handScalingMultiplier = 1 + missingCards * handScalingStep        // = 1 + missingCards * 2

8. После расчёта finalDamage

// Deflect: цель не получает урон, кастер получает двойной
if targetHasDeflect:
    casterIncomingDamage = finalDamage * 2
    targetIncomingDamage = 0

// Вампиризм / колба (lifesteal)
healAmount = round(finalDamage * effectLifesteal)

// Применение к цели: сначала щит (bonusHp), потом hp
absorbedByShield = min(targetBonusHp, finalDamage)
targetBonusHp = targetBonusHp - absorbedByShield
targetHp = targetHp - (finalDamage - absorbedByShield)
 *
 */


/* ============================================================================
   ENEMY AI — UTILITY-BASED DECISION MAKING (design notes / reading)
   ============================================================================

   Why change the current AI
   -------------------------
   Today the enemy turn (objects/Battle/Alarm_0.gml) and the puppet turn
   (sprPuppetManagement/runPuppetTurn) do the SAME thing and both are weak:
     - take the FIRST card of each category (heal / buff / attack),
     - follow a fixed priority: heal-wounded -> buff-self-50% -> attack -> random.
   Consequences:
     - never picks the *best* attack (ignores damage, AoE-vs-single),
     - never spots LETHAL (a hero it could KO this turn) or FOCUS-FIRE,
     - heals "most wounded" without caring about overheal / resurrect,
     - logic is duplicated and identical for a trash mob and a boss.

   The idea: "score every legal move, then pick one"
   -------------------------------------------------
   Instead of a longer priority list, enumerate every legal move, give each a
   numeric SCORE (utility), and choose based on a policy. The knowledge of
   "how good is this effect right now" lives ON THE EFFECT REGISTRY, next to
   onInstant/onEndOfTurn — so a new effect brings its own AI value, exactly like
   it already brings its own behaviour. This is called a UTILITY AI.

   Per-turn pipeline
   -----------------
     chooseMove(actor, allies, foes):
         // 0) optional hard rules first (bosses / phases) — see below
         var forced = firstMatchingRule(actor.brain.rules, ctx)
         if (forced != undefined) return forced

         var moves = enumerateMoves(actor, allies, foes)   // (1)
         if (array_length(moves) == 0) return undefined      // -> skipTurn()

         var scored = []
         for (var i = 0; i < array_length(moves); i++)
             array_push(scored, { move: moves[i],
                                  score: scoreMove(moves[i], ctx) })  // (2)(3)

         return selectMove(scored, actor.brain)               // (4)

   (1) enumerateMoves — every legal {card, target}
   -----------------------------------------------
     - single-target card  -> one move per ALIVE valid target
     - AoE / all-allies     -> one move (the whole group)
     - self                 -> one move (self)
     Move space is tiny (cards in hand * targets, ~<= 20), so brute force is fine.
     Reuse checkIfCanPlayCard() to keep only playable cards.

         function enumerateMoves(actor, allies, foes) {
             var moves = []
             var hand = actor.getCardsInHand()
             for (var i = 0; i < array_length(hand); i++) {
                 var card = hand[i]
                 if (!checkIfCanPlayCard(actor, card)) continue
                 switch (card.target) {
                     case TargetTypes.SingleEnemyTarget:
                         for (var t = 0; t < array_length(foes); t++)
                             array_push(moves, { card: card, target: foes[t] })
                         break
                     case TargetTypes.SingleAllyTarget:
                         for (var t = 0; t < array_length(allies); t++)
                             array_push(moves, { card: card, target: allies[t] })
                         break
                     case TargetTypes.AllEnemies: array_push(moves, { card: card, target: foes });  break
                     case TargetTypes.AllAllies:  array_push(moves, { card: card, target: allies }); break
                     case TargetTypes.Self:       array_push(moves, { card: card, target: actor }); break
                 }
             }
             return moves
         }

   (2) per-effect aiValue — add ONE optional hook to the effect registry
   ---------------------------------------------------------------------
     ctx = { actor, target, allies, foes, weights }   // weights = personality (below)
     Each effect returns "how many points is applying me to THIS target worth".

         // Damage: value = damage that isn't wasted; big bonus if it KOs.
         effectsRepository[$ "Damage"].aiValue = function(effect, ctx) {
             var dmg = estimateDamage(effect, ctx.actor, ctx.target)   // reuse mitigateDamage()
             var applied = min(dmg, ctx.target.hp)          // overkill earns nothing
             var lethal  = (dmg >= ctx.target.hp) ? ctx.weights.lethalBonus : 0
             var lowHpFocus = (1 - ctx.target.hp / ctx.target.maxHp) * ctx.weights.focusFire
             return applied * ctx.weights.aggression + lethal + lowHpFocus
         }

         // Heal: only the part that actually restores HP counts (no overheal).
         effectsRepository[$ "Heal"].aiValue = function(effect, ctx) {
             var need = ctx.target.maxHp - ctx.target.hp     // 0 if full -> won't waste a heal
             return min(effect.value, need) * ctx.weights.support
         }

         // Buff: worthless if the target already has this modifier.
         effectsRepository[$ "Buff"].aiValue = function(effect, ctx) {
             if (checkIfHasBuff(ctx.target, EffectTypes.Buff, effect.buffType) != undefined) return 0
             return effect.value * ctx.weights.support
         }

         // ManaGain: valued only when the target is actually short on mana. etc.

     Effects with NO aiValue hook default to a small constant (say 1), so a card
     is never scored at exactly zero just because one effect is unmodelled.

   (3) scoreMove — sum the effects, subtract cost
   ----------------------------------------------
         function scoreMove(move, ctx) {
             ctx.target = move.target
             var total = 0
             var effects = move.card.effects
             for (var i = 0; i < array_length(effects); i++) {
                 var handler = effectHandler(effects[i])
                 total += effectHasHook(handler, "aiValue")
                        ? handler.aiValue(effects[i], ctx)
                        : AI_DEFAULT_EFFECT_VALUE
             }
             // discourage paying a lot for a little (mana/hp cost)
             total -= move.card.costValue() * ctx.weights.thrift
             return total
         }

     For an AoE move, sum aiValue over each member of the group (loop targets),
     which naturally makes AoE better when several heroes are up.

   (4) selectMove — the difficulty / variety dial
   ----------------------------------------------
     - argmax           : always the top score. Strongest, but predictable/robotic.
     - weighted-random  : random among the few best. Simple, varied, coarse control.
     - softmax(temp)    : probability of a move ~ exp(score / temperature).
                          temperature -> 0  == argmax (smart/hard),
                          temperature large == almost random (dumb/easy).
                          ONE number per enemy tunes both "feel" and difficulty.

         // softmax / Boltzmann selection
         function selectMove(scored, brain) {
             if (brain.policy == "argmax") return argmaxByScore(scored).move
             var temp = max(0.0001, brain.temperature)
             var sum = 0, weights = []
             for (var i = 0; i < array_length(scored); i++) {
                 var w = exp(scored[i].score / temp)
                 weights[i] = w; sum += w
             }
             var roll = random(sum)
             for (var i = 0; i < array_length(scored); i++) {
                 roll -= weights[i]
                 if (roll <= 0) return scored[i].move
             }
             return scored[array_length(scored)-1].move
         }

     Note: exp() can overflow with big scores — in practice subtract the max score
     from every score before exp() (a standard "softmax stability" trick).

   ----------------------------------------------------------------------------
   PERSONALITIES — behaviour as DATA (a set of weights)
   ----------------------------------------------------------------------------
   A "personality" is just the WEIGHTS struct fed into ctx. Same engine, different
   numbers -> different behaviour. Attach one to each enemy factory / encounter:

       enemy.brain = {
           weights: { aggression: 1.0, support: 0.4, lethalBonus: 40,
                      focusFire: 8, thrift: 0.5 },
           policy: "softmax",
           temperature: 0.6,
           rules: []          // optional hard overrides (bosses), see below
       }

   How to think about each weight (what raising it does):
     aggression  : how much raw (non-wasted) damage is worth. Higher = brawler.
     support     : value of healing/buffing allies. Higher = medic/enchanter.
     lethalBonus : flat bump for a move that KOs a hero. Higher = ruthless closer,
                   will drop a support card to secure a kill.
     focusFire   : reward for hitting already-wounded targets. Higher = finisher,
                   concentrates damage instead of spreading it.
     thrift      : penalty per unit of card cost. Higher = conservative, hoards
                   expensive cards; 0 = spends freely.
     temperature : NOT a weight — it is the randomness/difficulty knob (policy).

   Example presets (starting points, then tune by watching fights):
     ---------------------------------------------------------------
     name        aggression support lethalBonus focusFire thrift temp
     brute          1.4       0.1       50         10       0.2    0.4
     skirmisher     1.0       0.2       35         14       0.4    0.5
     healer         0.4       1.3       20          4       0.6    0.6
     controller     0.7       0.6       25          6       0.8    0.7   (values status/debuff cards)
     boss           1.1       0.7       60         12       0.3    0.35  (+ hard rules)

   How to CONSIDER / tune them (practical method):
     1. Keep weights on comparable scales. If typical damage is ~10-30, a
        lethalBonus of 40-60 means "a kill is worth ~2 good hits" — reason in
        those relative terms, not absolute.
     2. Change ONE weight at a time and watch a few fights; utility systems are
        sensitive and interactions are easy to misjudge.
     3. Start every enemy from a preset, then nudge. Presets are 80% of the work.
     4. Use temperature for difficulty tiers (easy=high temp, elite=low temp)
        WITHOUT touching the weights — same personality, sharper play.
     5. If a behaviour is impossible to express with weights (a scripted phase),
        it belongs in a hard rule, not in ever-more weights.

   Hard rules (scripted / boss phases) — evaluated BEFORE scoring
   --------------------------------------------------------------
   Each rule: { when: function(ctx){ return bool }, move: function(ctx){ return {card,target} } }.
   First rule whose `when` is true forces its move; otherwise fall through to the
   scored default. Example: "below 30% HP, always summon a puppet".

       rules: [
         { when: function(c){ return c.actor.hp < c.actor.maxHp * 0.3 },
           move: function(c){ return { card: findCard(c.actor, "summon"), target: c.actor } } }
       ]

   Migration note
   --------------
   chooseMove(actor) replaces BOTH the body of Battle/Alarm_0.gml and
   sprPuppetManagement/runPuppetTurn (delete the duplication). enemyResolveTarget
   is subsumed by enumerateMoves. Start with one shared default brain, verify it
   plays well, then add presets and boss rules.

   ----------------------------------------------------------------------------
   SOURCES TO READ  (utility AI + game decision making)
   ----------------------------------------------------------------------------
   Utility theory (the approach above):
     * Dave Mark — "Behavioral Mathematics for Game AI" (book). The canonical
       reference for scoring/utility-based decisions and response curves.
     * Dave Mark & Kevin Dill — GDC talks (free on GDC Vault / YouTube):
         - "Improving AI Decision Modeling Through Utility Theory" (GDC 2010)
         - "Embracing the Dark Art of Mathematical Modeling in AI" (GDC 2012)
       These introduce the IAUS (Infinite Axis Utility System) — a production
       pattern for exactly this "score every option" idea.
     * Game AI Pro (books, ALL chapters free at gameaipro.com):
         - "An Introduction to Utility Theory" (Dave Mark)
         - chapters on response/utility curves and reasoning.

   General decision-making (see where utility fits vs the alternatives):
     * Ian Millington — "AI for Games" (3rd ed.). Decision Making chapters:
       decision trees, state machines, behaviour trees, utility, GOAP.
     * Mat Buckland — "Programming Game AI by Example". Practical, code-first.

   Randomised selection / difficulty (the softmax/temperature knob):
     * Sutton & Barto — "Reinforcement Learning: An Introduction" (free PDF).
       See Boltzmann/softmax action selection & the temperature parameter.

   Advanced, for turn-based / card games (if you outgrow utility):
     * Minimax / Expectimax for adversarial turn-based decisions.
     * Monte Carlo Tree Search (MCTS) — used by strong bots for Hearthstone-like
       games. Start with the "MCTS survey" (Browne et al., 2012) and Game AI Pro
       MCTS chapters. Heavier than needed here, but good to know the ceiling.
*/


/* ============================================================================
   ENEMY COMPOSITIONS — SYNERGISTIC, TIER-GATED ENCOUNTERS (design notes)
   ============================================================================

   The problem
   -----------
   Encounters today feel like "N random enemies thrown together". The live
   overworld spawn (oEnemy/Create_0 -> randomSectionEncounter) ignores its
   section argument and calls winScaledComposition() -> enemyComposition(),
   which pulls enemy types at RANDOM from difficulty.enemyPool with only two
   rules (max one Leaf; a rare limitedEnemy by chance). The hand-authored
   section compositions in scrBalance/zoneContent() (and the readers
   sectionCompositions / createEncounterForSection / forestCompositions) are
   therefore ORPHANED — not used by the live spawn.
   Result: difficulty changes only enemy COUNT and STAT multipliers, never the
   MEANING of the group. We want groups that read as designed CHALLENGES.

   The building blocks already exist
   ----------------------------------
   Each enemy already carries a ROLE (AI brain), a WEAKNESS (the player's "key"
   to the puzzle), and a fixed authored deck. These are the synergy material:

     Enemy       Brain        Weakness  Kit (what makes a combo)
     CrackerNut  Brute        Stun      raw phys burst, self dmg-buff, bleed/weaken/stun chance
     Mushroom    Brute        Bomb      vampirism (self-sustain), bleed, ARMOR SHRED (debuff protection), AoE
     Flower      Skirmisher   Freeze    magic, burn/stun/freeze chance, TEMPORARY WEAKNESS (amplify incoming), magic-dmg buff
     Leaf        Healer       Burn      heals (incl. AoE), ally shields/protection, REMOVES BURN, debuffs player

   Synergy vectors: heal engine (Leaf), self-sustain (Mushroom vampirism),
   control lock (Flower), armor-shred + amplify (Mushroom + Flower).

   Core principle
   --------------
   Difficulty is NOT "different enemies" — it is SYNERGY DENSITY and the choice
   a group forces on the player. A composition is a NAMED template with a role
   intent and a tier, not a random bag. Few, recognizable templates (~4-6 per
   tier) beat many that blur into noise.

   Tiers (story mode, gated by difficultyLevel())
     tier 1 (lvl 0-15)  : soft synergy, readable, doesn't punish if ignored.
     tier 2 (lvl 16-35) : one synergy that must be actively broken.
     tier 3 (lvl 36-50) : two intertwined synergies -> player chooses what to
                          break first. This is where the real "challenge" lives.

   Template catalog (Forest) — grouped by SIZE (= enemy count win-scale rolls)
   ---------------------------------------------------------------------------
   2 enemies, tier 0-1 (teach target priority):
     Dry Twigs      Nut + Nut             no synergy, pure race; teaches focus-fire   key: Stun
     Nursemaid      Nut + Leaf            Leaf sustains the Nut -> kill support first  key: Burn (note: Leaf removes Burn)
     Thornbush      Flower + Nut          Flower weakness/stun -> Nut's big hit lands amplified / you lose a turn   key: Freeze

   3 enemies, tier 2 (one synergy must be broken):
     Roundelay      Nut + Mushroom + Leaf     two bruisers on sustain; Mushroom also lifesteals -> two heal sources  key: Burn Leaf + Bomb Mushroom
     Mycelium       Mushroom + Mushroom + Flower  shred armor + amplify -> incoming spike; AoE vampirism heals off party  key: Bomb, cleanse debuffs
     Glass Garden   Flower + Flower + Nut     double control locks you while Nut races; flowers squishy -> rewards AoE  key: Freeze / burst

   4 enemies, tier 3 (two intertwined synergies — pick what to break):
     Garden Consort [SIGNATURE]  Nut + Mushroom + Flower + Leaf  heal+shields AND shred+buff both feed bruisers, Flower controls; choose sustain vs amplify
     Thorn Barricade             Flower + Flower + Leaf + Nut     defensive cage; answer is sustained DoT, but Leaf removes Burn -> Freeze/Bomb matter
     Three Nuts & a Nurse        Nut + Nut + Nut + Leaf           overwhelming race on sustain; AoE/Stun check

   5 enemies, tier 3+ / elite ignite:
     The Whole Garden   one of each + extra Brute   capstone, all engines online; reserve as rare / ignite / pre-boss

   Win-scale marriage (stat growth STAYS — we like it)
   ---------------------------------------------------
   Keep both existing win-scale outputs untouched:
       difficultyLevel() -> stat multiplier       (unchanged)
       difficultyLevel() -> enemy count range      (unchanged)
   Change ONLY the "which creators" step:
       OLD:  count -> enemyComposition(count)                       // pure random
       NEW:  count -> pickTemplate(size == count, minTier <= difficultyLevel())
   So win-scale now does two jobs: (1) grows stats as before, (2) unlocks nastier
   tiers as level climbs. Count still rolls within the level's range; we just pick
   a template of that size. If no template fits a size -> fall back to the current
   random enemyComposition() (nothing breaks).

   Two things that make it a "challenge", not "random + bigger stats"
   ------------------------------------------------------------------
   1. Ignite hits the MEANING: instead of x3 stats on a RANDOM enemy, triple the
      template's KEY member (the Leaf in Nursemaid becomes near-unkillable) — the
      puzzle sharpens instead of just bigger numbers.
   2. Weakness = the key. Every template has an obvious "answer" via a weakness
      (Stun/Burn/Bomb/Freeze). This is what turns a fight into "read the combo ->
      build the hand". Consider hinting it via the intro sprite.

   Proposed data shape + injection points
   --------------------------------------
     template = { id, size, minTier, maxTier?, creators: [create...],
                  igniteTarget: create..., intent: "text/hint" }
     - registry of templates (new script, e.g. scrEncounterTemplates).
     - pickTemplate(size, tier): filter eligible (size match && minTier<=tier),
       random (optionally weighted) among them.
     - inject in winScaledComposition() (sprSpawnerUtils) — replace the
       enemyComposition() call; keep enemyComposition() as fallback.
     - revive or delete the orphaned section-composition path deliberately.

   ----------------------------------------------------------------------------
   SURVIVAL (arcade) MODE — same scheme, three adjustments
   ----------------------------------------------------------------------------
   Survival uses the SAME seam: arcadeEnemyCreators(index) ->
   enemyComposition(arcadeEnemyCount(index)). So templates injected there are
   reused FOR FREE. But:

   1. Different difficulty axis. Survival scales by battleIndex (stats 1x->4x over
      40 battles, rarity ramps, every 10th is an ignite battle), NOT by
      difficultyLevel(). Gate templates by battleIndex bands instead:
        tier1 -> index 0-9 ; tier2 -> index 10-24 ; tier3 -> index 25-39.

   2. Survival REGENERATES decks. arcadeAssignEnemyDeck() throws away the authored
      deck and builds a random one by archetype CATEGORY (see pool section below).
      So the ROLE survives but fine-grained card-level synergy dissolves
      (Nursemaid still works — Leaf still heals; Mycelium/Thorn Barricade weaken,
      because they lean on specific cards like armor-shred / remove-burn /
      temporary-weakness that may not roll). Two fixes:
        a) lean on role-level synergy only (subset of templates), OR
        b) SEED the signature card: force the role's key card into slot 0 in
           arcadeEnemyDeck, fill the rest from the pool.

   3. Survival-only levers worth using:
        - ATTRITION: post-battle restore is partial (ARCADE_POSTBATTLE_RESTORE) and
          the deck is carried through the run, so a sustain-heavy template
          (Roundelay, Three Nuts & a Nurse) also costs you resources for the NEXT
          fight. Unique to survival.
        - Every 10th battle (ignite) = natural anchor for big 4-5 enemy templates
          / mini-boss combos; lines up with sprSurvivalCamp rhythm.
        - After the 4x stat cap, drive further escalation via COMPOSITION
          (tier-3 only + double ignite) since stats are maxed.

   ----------------------------------------------------------------------------
   SURVIVAL — OPENING THE CARD POOL (goal: ANY card can roll for enemies)
   ----------------------------------------------------------------------------
   How the deck is built today (three-step chain in scrArcade):
     1. arcadeArchetypeCategories(kind) -> allowed CardCategory list
        (Leaf:[Heal,Buff] Flower:[Magic] Mushroom:[Attack,Buff] Nut/default:[Attack]).
        CardCategory enum = { Attack, Magic, Heal, Buff, Special } (scrBattleEnums).
        Category is set per card at registration: registerCard(id, canVaryRarity,
        category, build, set) -> global.cardRegistry[id].category.
     2. arcadeCardIdsByCategory(categories) -> scan registry, keep cards where
        cardSet == CardSet.Base AND canVaryRarity AND category in list.
     3. arcadeEnemyDeck(kind, index) -> shuffle, take first N, build each at a
        rarity from arcadeEnemyCardRarity(index, slot, count); then
        arcadeAssignEnemyDeck overwrites enemy.deck.
   Note: Special category is never selected -> survival enemies never get Special
   cards today. Decide this on purpose.

   The want: let EVERY card be able to roll, without erasing role identity.
   Options (increasing quality):
     A. Global pool (ignore kind). Max variety, zero identity -> undoes the whole
        composition idea. Not recommended.
     B. WEIGHTED pool [RECOMMENDED]. All cards eligible, archetype categories
        weighted higher, off-role lower. Leaf mostly heals but can surprise;
        identity reads, templates survive.
          arcadeCategoryWeight(kind, category):
            if category == Special            -> ARCADE_WEIGHT_SPECIAL  (0 or small)
            if category in archetypeCategories -> ARCADE_WEIGHT_PRIMARY  (e.g. 4)
            else                               -> ARCADE_WEIGHT_OFFROLE  (e.g. 1)
          Replace arcadeCardIdsByCategory with a weighted draw (no repeats) over
          the WHOLE Base/canVaryRarity registry.
          Bonus escalation: ramp off-role weight with battleIndex, e.g.
            ARCADE_WEIGHT_OFFROLE = lerp(1, 3, battleIndex / 39)
          -> early runs on-archetype & readable, late runs go wild (fits the
          "composition as escalation after stat cap" idea).
     C. Signature + weighted remainder. Like B, but guarantee the role's key card
        in slot 0 (also fixes survival template synergy from the section above).
        Most work, most honest result.

   Open decision: Special currently never rolls. "All cards" literally includes
   Special (summons / unique mechanics) which may be broken on arbitrary enemies.
   Keep Special at weight 0, or whitelist specific safe ones. Design call.

   Recommended path: start with B (two functions: arcadeCategoryWeight + weighted
   arcadeEnemyDeck), Special weight 0; add C later if survival templates read weak.
*/


/* ============================================================================
   PIXEL FONTS — DONE (Dec 2026)
   Итог: один шрифт Pixellari везде, Open Sans больше не используется.
   fnPix_16..fnPix_96 (кратные 16 px) испечены скриптом из контуров TTF,
   лесенка uiFontInit и UI_FONT_STACK собраны только из них.
   Символов — – … № → в шрифте нет, в строках их не использовать.
   Ниже — исходные заметки.
   ============================================================================

   DECISION: Pixellari everywhere (titles, card names, dialogue, UI) + keep the
   existing Open Sans Condensed for the smallest body text where a bitmap pixel
   font blurs. No second pixel font. Jersey 10 REJECTED (no Cyrillic).

   The one font to add — Pixellari (Cyrillic fork, YuRaNnNzZZ/PixellariCyrillic):
     - family name: "Pixellari", styleName "Medium"
     - FULL Cyrillic: 64/64 of 0x410-0x44F, incl Ё(0x401)/ё(0x451). ~385 glyphs. (verified)
     - License OFL-1.1 (free for commercial). Used in A Short Hike.
     - TTF: https://github.com/YuRaNnNzZZ/PixellariCyrillic/raw/master/Pixellari.ttf
     - Native ~16px. Add resources at native + integer multiples (e.g. 16, 32).

   Why no second pixel font (verified the actual TTFs, Dec 2026 — do NOT trust
   font-site "Cyrillic" claims, half were wrong)
   ----------------------------------------------------------------------------
     Jersey 10        0/64 Cyrillic  -> REJECTED (would render tofu in RU)
     Pixel Operator   0/64           -> no Cyrillic in the available file
     Silver           0/64 (54 glyphs only)
     Micro 5          0/64
     DotGothic16      64/64 (OK)     -> kept IN RESERVE only, if a distinct pixel
                                        "body" font is ever wanted (native ~16px,
                                        dotted bitmap, Google Fonts OFL)
     Handjet          64/64 (OK)     -> LED/dot-matrix, decorative; title accent at most
   Conclusion: Pixellari is the only clean, cozy, full-Cyrillic pick; one font
   keeps the look consistent and avoids the tiny-size Cyrillic gap entirely.

   Why this can't be done fully from outside the IDE
   -------------------------------------------------
   Fonts here are PRE-RASTERIZED BITMAP resources. Each fonts/<name>/<name>.yy
   stores a per-glyph x/y/w/h table into a baked PNG atlas (<name>.png); fontName
   references a SYSTEM-INSTALLED font and the GameMaker IDE bakes the PNG + glyph
   table by rasterizing it. The atlas/table cannot be hand-authored from CLI.
   => integration requires the IDE to rasterize. (See existing fnUI_16 as template.)

   Steps to integrate (do with the IDE, project reloaded; edit .yyp/.yy only while
   IDE is CLOSED — it clobbers external edits)
   -----------------------------------------------------------------------------
   1. Install the TTF(s) on the OS (macOS: ~/Library/Fonts) so the IDE sees them.
   2. In GameMaker: create Pixellari Font resources under folder CommonUI/Fonts
      (parent { name:"Fonts", path:"folders/CommonUI/Fonts.yy" }).
        - fontName "Pixellari", styleName "Medium"
        - suggested names: fnPix_16 / fnPix_32 (native + x2). Add more only at
          integer multiples of 16 if needed.
   3. CRITICAL — set glyph ranges to include Cyrillic, copy from fnUI_16:
        ranges = [ {32,127}, {1024,1279}, {9647,9647} ]   // Latin + Cyrillic + default box
   4. Let the IDE regenerate/bake the bitmap; verify RU + EN sample text renders.
   5. Point scrText / card rendering at the Pixellari resources where a pixel look
      is wanted; leave the smallest body text on fnUI_* (Open Sans).

   Pixel-size caveat (the reason for the split)
   --------------------------------------------
   Current fnUI_* (Open Sans Condensed) render at a wide ladder: 7,8,9,10,12,14,
   15,16,17,24,32,48 px. Bitmap pixel fonts are crisp ONLY at their native size and
   INTEGER multiples (x2, x3); across that whole ladder they blur. Hence the chosen
   split: Pixellari at FIXED native sizes (16, 32) for titles / card names / UI;
   keep Open Sans (fnUI_7..fnUI_12) for tiny body text where no pixel font reads.
*/