if (videoOpen) {
    var status = video_get_status()
    if (status == video_status_playing) { videoStarted = true }
    // Запасной выход, если событие конца видео не пришло
    if (videoStarted && status == video_status_closed) {
        finishCutscene()
        exit
    }
}

if (inputCooldown > 0) {
    inputCooldown--
    exit
}

var anyPressed = keyboard_check_pressed(vk_anykey) || mouse_check_button_pressed(mb_any)

switch (state) {
    case CutsceneState.Playing:
        if (anyPressed) { state = CutsceneState.AskSkip }
    break

    case CutsceneState.AskSkip:
        if (keyboard_check_pressed(vk_space)) { finishCutscene() }
    break
}
