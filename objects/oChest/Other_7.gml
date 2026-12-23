switch (chestState) {
    case ChestState.Opening:
	   if (!battleEntryInProgress()) { changeChestState(ChestState.Done) }
    break    
}