package game

ItemType :: enum {
	NONE,
	SCRAP,
	WIRE,
	CAN,
}

get_item_display_name :: proc(item: ItemType) -> string {
	switch item {
	case .NONE:
		return ""
	case .SCRAP:
		return "Scrap"
	case .WIRE:
		return "Wire"
	case .CAN:
		return "Can"
	}
	return ""
}

give_item :: proc(game_state: ^GameState, item: ItemType) {
	if len(game_state.gameplay.inventory) >= game_state.gameplay.inventory_capacity {
		return
	}

	append(&game_state.gameplay.inventory, item)
}
