global.uiModal = true
global.cutsceneActive = true

targetRoom = DemoWorld
state = CutsceneState.Playing
inputCooldown = 6 // чтобы нажатие по кнопке меню не засчиталось сразу

// Пытаемся открыть видео. Файла пока нет — работаем как заглушка.
videoPath = INTRO_CUTSCENE_VIDEO
videoReady = file_exists(videoPath)
videoStarted = false
if (videoReady) {
    video_open(videoPath)
}

finishCutscene = function() {
    if (videoReady) { video_close() }
    global.uiModal = false
    global.cutsceneActive = false
    room_goto(targetRoom)
}
