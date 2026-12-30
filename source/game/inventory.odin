package game

MAXIMUM_INVENTORY_SIZE :: 5

give_item :: proc(game_state: ^GameState, item: ItemType) -> bool {
	for slot := 0; slot < get_inventory_capacity(game_state); slot += 1 {
		if game_state.gameplay.inventory[slot] == .NONE {
			game_state.gameplay.inventory[slot] = item
			return true
		}
	}
	return false
}

get_inventory_capacity :: proc(game_state: ^GameState) -> int {
	upgrade := get_upgrade(game_state, .BAG)
	if upgrade == nil {
		return 0
	}
	return upgrade.level
}

get_inventory_item_amount :: proc(game_state: ^GameState) -> int {
	amount := 0
	for item_type in game_state.gameplay.inventory {
		if item_type != .NONE {
			amount += 1
		}
	}
	return amount
}

clear_inventory :: proc(game_state: ^GameState) {
	for i := 0; i < MAXIMUM_INVENTORY_SIZE; i += 1 {
		game_state.gameplay.inventory[i] = .NONE
	}
}