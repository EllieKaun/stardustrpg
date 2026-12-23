
if (global.gamePaused) { exit }

if (global.uiModal) { exit }
if (variable_global_exists("cutsceneActive") && global.cutsceneActive) { exit }

depth = -bbox_bottom

if (vanishing) {
    image_alpha -= IGNITE_VANISH_SPEED
    if (image_alpha <= 0) { instance_destroy() }
    exit // исчезающий враг не ходит и не начинает бой
}

// наступило утро
if (!triggered) {
    var nightNow = isNight()
    if (wasNight && !nightNow && isIgnited) { endIgniteAtDawn() }
    wasNight = nightNow
    if (vanishing) { exit }
}

// Предмет больше недоступен (добыт / квест сменился) - моб перестаёт быть носителем
if (carriedItem != noone && !carryItemDef(carriedItem).available()) {
    carrySetCarrierExists(carriedItem, false)
    carriedItem = noone
    image_blend = c_white
}

// Берём первый доступный предмет из инвентаря, у которого ещё нет носителя
if (carriedItem == noone) {
    for (var carryIndex = 0; carryIndex < array_length(carryInventory); carryIndex++) {
        var carryCandidate = carryInventory[carryIndex]
        var carryDef = carryItemDef(carryCandidate)
        if (carryDef.available() && !carryCarrierExists(carryCandidate)) {
            carriedItem = carryCandidate
            carrySetCarrierExists(carryCandidate, true)
            if (carryDef.worldSprite() == noone) { image_blend = carryDef.worldTint }
            break
        }
    }
}

var leader = oGameController.selected_character
if (!instance_exists(leader)) { exit }

// Код для превращения врага в игнайт когда наступает ночь
if (!triggered && !isIgnited) {
    if (isNight()) {
        if (!nightIgniteRolled) {
            nightIgniteRolled = true
            if (random(1) < worldIgniteChance()) { 
                becomeIgnited() 
            }
        }
    } else {
        nightIgniteRolled = false
    }
}

// Ночью ignite-враг гонится за игроком
var isChasing = false
if (!triggered && isIgnited && isNight()
    && point_distance(x, y, leader.x, leader.y) <= IGNITE_CHASE_RADIUS) {
    isChasing = true
    var chaseStep = stepTowardsPoint(x, y, leader.x, leader.y, IGNITE_CHASE_SPEED)
    if (!place_meeting(x + chaseStep.x, y, oWall)) { x += chaseStep.x }
    if (!place_meeting(x, y + chaseStep.y, oWall)) { y += chaseStep.y }
    if (chaseStep.x != 0) { image_xscale = (chaseStep.x < 0) ? 1 : -1 }
}

// логика прогулки
if (!isChasing && !triggered && shouldWalk) {
    var minX = homeX - patrolAmp, maxX = homeX + patrolAmp
    var minY = homeY - patrolAmp, maxY = homeY + patrolAmp
    if (instance_exists(my_spawner)) {
        minX = max(minX, my_spawner.bbox_left) 
        maxX = min(maxX, my_spawner.bbox_right)
        minY = max(minY, my_spawner.bbox_top) 
        maxY = min(maxY, my_spawner.bbox_bottom)
    }
    var moved = false
    if (patrolAxis == 0) {
        var nextX = x + patrolDir * patrolSpeed
        if (nextX < minX || nextX > maxX || place_meeting(nextX, y, oWall)) { patrolDir = -patrolDir }
        else { 
            x = nextX
            moved = true 
        }
        image_xscale = (patrolDir < 0) ?  1 : -1
    } else {
        var nextY = y + patrolDir * patrolSpeed
        if (nextY < minY || nextY > maxY || place_meeting(x, nextY, oWall)) { patrolDir = -patrolDir }
        else { 
            y = nextY
            moved = true 
        }
    }

    // Упёрлись в обе стороны оси (например, стоим у стены) - пробуем другую ось,
    // а если и там некуда идти, просто стоим, а не вертимся на месте
    if (moved) {
        patrolStuckSteps = 0
        patrolAxisSwitches = 0
    } else {
        patrolStuckSteps++
        if (patrolStuckSteps >= 2) {
            patrolStuckSteps = 0
            patrolAxis = 1 - patrolAxis
            patrolAxisSwitches++
            if (patrolAxisSwitches >= 2) { shouldWalk = false }
        }
    }
}

if (place_meeting(x, y, leader)) {
    if (!triggered && !battleEntryInProgress()) {
        triggered = true
        global.fightEnemy = id
        global.returningFromBattle = true
        global.battleSection = spawnSection
        var encounter = getEncounter()
        encounter.carryItem = carriedItem
        encounter.canFlee = (carriedItem == noone || !carryItemDef(carriedItem).battleNoFlee)
        encounter.ignited = isIgnited // ignite-враг делает весь бой ignite
        global.returnX = leader.x
        global.returnY = leader.y
        leader.can_move = false

        // Вход в бой
        var enterBattle = method({ encounter: encounter }, function() { launchBattle(encounter) })
        if (encounter.isBoss && !storyFlagSeen("bossMeet")) {
            storyMarkSeen("bossMeet")
            say(storyBossMeetLines(), enterBattle)
        } else {
            enterBattle()
        }
    }
} else {
    var distance = point_distance(x, y, leader.x, leader.y)
    if (triggered && distance > rearmDistance) { triggered = false }
    if (spawnedDynamically && distance > oSpawnerManager.spawnDistance) {
        if (carriedItem != noone) { carrySetCarrierExists(carriedItem, false) }
        instance_destroy()
    }
}