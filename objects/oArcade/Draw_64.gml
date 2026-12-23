guiSyncCrisp()
if (arcadeState != ArcadeState.Intermission) { exit }
if (instance_exists(oDeckBuilder) && oDeckBuilder.open) { exit }

intermission.focused = !global.uiModal
intermission.draw()
