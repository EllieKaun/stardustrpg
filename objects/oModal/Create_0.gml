windows = []
uiModalBefore = false 
releasePending = false 
inputState = { lastX: -1, lastY: -1 }

pushWindow = function(modalWindow) {
    if (array_length(windows) == 0 && !releasePending) {
        uiModalBefore = global.uiModal
    }
    releasePending = false 
    array_push(windows, modalWindow)
    global.uiModal = true
    modalWindow.enterPage(0)
    if (modalWindow.spec.onOpen != undefined) {
        modalWindow.spec.onOpen(modalWindow)
    }
}

topWindow = function() {
    var count = array_length(windows)
    return (count > 0) ? windows[count - 1] : undefined
}

hasWindow = function(tag) {
    for (var windowIndex = 0; windowIndex < array_length(windows); windowIndex++) {
        var modalWindow = windows[windowIndex]
        if (!modalWindow.closed && (tag == undefined || modalWindow.spec.tag == tag)) { 
            return true 
        }
    }
    return false
}

removeClosed = function() {
    var removed = false 
    for (var windowIndex = array_length(windows) - 1; windowIndex >= 0; windowIndex--) {
        if (windows[windowIndex].closed) {
            array_delete(windows, windowIndex, 1)
            removed = true
        }
    }
    if (removed && array_length(windows) == 0) {
        releasePending = true
    }
}

readInput = function() {
    return uiReadInput(inputState)
}
