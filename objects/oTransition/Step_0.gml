switch (state) {
    case TransitionState.FadeOut:
        alpha += speed;
        if (alpha >= 1) {
            alpha = 1;
            room_goto(target_room);
            state = TransitionState.FadeIn;
        }
    break;

    case TransitionState.FadeIn:
        alpha -= speed;
        if (alpha <= 0) {
            alpha = 0;
            state = TransitionState.Idle;
        }
    break;
}
