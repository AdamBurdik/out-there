#+feature global-context

package game

import "core:unicode/utf8"

ItemType :: enum {
	NONE,
	SCRAP,
	WIRE,
	CAN,
}

ItemDefinition :: struct {
	price:    int,
	sequence: []rune,
}

ITEM_DEFINITIONS: [ItemType]ItemDefinition

@(init)
init_item_definitions :: proc() {
	ITEM_DEFINITIONS = {
		.NONE  = {0, {}},
		.SCRAP = {10, utf8.string_to_runes("scrap")},
		.WIRE  = {12, utf8.string_to_runes("wire")},
		.CAN   = {15, utf8.string_to_runes("can")},
	}
}

@(fini)
fini_item_definitions :: proc() {
	for def in ITEM_DEFINITIONS {
		delete(def.sequence)
	}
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

give_item :: proc(game_state: ^GameState, item: ItemType) -> bool {
	if len(game_state.gameplay.inventory) >= get_inventory_capacity(game_state) {
		return false
	}

	append(&game_state.gameplay.inventory, item)
	return true
}
