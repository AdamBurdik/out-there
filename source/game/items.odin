package game

ItemType :: enum {
	NONE,
	SCRAP,
	WIRE,
	CAN,
}

ItemDefinition :: struct {
	price: int,
}

ITEM_DEFINITIONS := [ItemType]ItemDefinition {
	.NONE  = {0},
	.SCRAP = {10},
	.WIRE  = {12},
	.CAN   = {15},
}

get_item_definition :: proc(item: ItemType) -> ItemDefinition {
	return ITEM_DEFINITIONS[item]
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

get_item_sell_price :: proc(item: ItemType) -> int {
	return get_item_definition(item).price
}

give_item :: proc(game_state: ^GameState, item: ItemType) {
	if len(game_state.gameplay.inventory) >= game_state.gameplay.inventory_capacity {
		return
	}

	append(&game_state.gameplay.inventory, item)
}
