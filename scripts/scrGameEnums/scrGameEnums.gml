enum ChestKind { // Вид сундука
    Gold,
    Card,
    Enemy
}

enum ChestState { // Состояние сундука
    Closed,
    Opening,
    Done
}

enum BattleEntryState { // Виды нимации перед входом в бой
    Idle,
    Intro, // катсцена появления врага
    Transition, // спрайт перехода
    Leaving
}

enum DeckTutorialStage { // Стадии прохождения туториала
    Inactive,
    Dialog,
    AwaitOpen,
    Steps,
    Done
}

enum QuestSpearState { // Состояние квеста Cафара
    Inactive,
    Active,
    SpearObtained,
    Completed
}

enum QuestFoxState { // Состояние квеста Лисички
    Inactive,
    Active,
    ItemsCollected,
    Completed
}

enum QuestFoxItem {
    PineCone,
    Petunia,
    Cauldron
}

enum QuestSafarItem {
    Spear
}

enum QuestId {
    Fox,
    Safar
}

enum QuestState {
    Inactive,
    Active,
    Ready,
    Completed
}

enum TransitionState { Idle, FadeIn, FadeOut }

enum CutsceneState { // Вступительная катсцена
    Playing,
    AskSkip
}

enum QuestObjectiveType {
    Collect,
    ObtainItem
}

// Предметы, которые носят мобы (порядок = приоритет в инвентаре)
enum CarryItem {
    Spear,
    Cauldron
}

enum ShopItemKind { // Виды товаров в магазине
    Card,
    Slot,
    Pack
}

enum FireflyState { // Состояния светлячков
    Appearing, 
    Flying, 
    Fading 
}
