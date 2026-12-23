global.uiModal = true
global.cutsceneActive = true

targetRoom = DemoWorld
state = CutsceneState.Playing
inputCooldown = 6 // чтобы нажатие по кнопке меню не засчиталось сразу

// Видео лежит во включённых файлах (datafiles). Если файла нет — заглушка
videoPath = INTRO_CUTSCENE_VIDEO
videoReady = file_exists(videoPath)
videoOpen = false
videoStarted = false
if (videoReady) {
    stopMusic()
    video_open(videoPath)
    video_enable_loop(false)
    video_set_volume(global.volMaster * global.volMusic)
    videoOpen = true
}

closeVideo = function() {
    if (!videoOpen) { return }
    videoOpen = false
    video_close()
}

finishCutscene = function() {
    closeVideo()
    global.uiModal = false
    global.cutsceneActive = false
    room_goto(targetRoom)
}
