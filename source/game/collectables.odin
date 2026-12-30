package game

import log "core:log"
import rl "vendor:raylib"

Collectable :: struct {
	id:           int,
	coord:        Coord,
	color:        rl.Color,
	is_collected: bool,
	item:         ItemType,
}

CollectableCell :: struct {
	id:             int,
	sequence_index: int,
}

check_collectable :: proc(game_state: ^GameState, collectable: ^Collectable) -> bool {
	if collectable.item == .NONE {
		log.panicf("Collectable item is of type NONE")
	}

	trail_map := &game_state.gameplay.trail_map
	definition := get_item_definition(collectable.item)

	for char, i in definition.sequence {
		current_pos := Coord{collectable.coord.x + i, collectable.coord.y}

		trail_cell := trail_map[current_pos]
		if char != trail_cell.char {
			return false
		}
	}

	if !give_item(game_state, collectable.item) {
		return false
	}

	game_state.gameplay.garbage_collected += 1
	if game_state.gameplay.garbage_collected >= 8 {
		add_dialog_to_queue(&game_state.gameplay.dialog, .DEPOT_RADIO)
	}

	collectable.is_collected = true
	return true
}

check_collectables :: proc(game_state: ^GameState) {
	to_remove := make([dynamic]type_of(Collectable{}.id), context.temp_allocator)

	for _, &collectable in game_state.gameplay.collectables_map {
		if collectable.is_collected {
			continue
		}

		if check_collectable(game_state, &collectable) {
			append(&to_remove, collectable.id)
		}
	}

	for id in to_remove {
		collectable := &game_state.gameplay.collectables_map[id]
		definition := get_item_definition(collectable.item)
		for _, i in definition.sequence {
			current_pos := Coord{collectable.coord.x + i, collectable.coord.y}
			delete_key(&game_state.gameplay.collectables_lookup, current_pos)

			if trail_cell, exist := &game_state.gameplay.trail_map[current_pos]; exist {
				trail_cell.foreground = collectable.color
				trail_cell.is_highlighted = true
			}

		}
		delete_key(&game_state.gameplay.collectables_map, id)
	}
}

spawn_collectable :: proc(game_state: ^GameState, origin: Coord, item: ItemType, id: int) {
	definition := get_item_definition(item)

	game_state.gameplay.collectables_map[id] = {
		id    = id,
		coord = origin,
		color = rl.GREEN,
		item  = item,
	}
	for i := 0; i < len(definition.sequence); i += 1 {
		game_state.gameplay.collectables_lookup[{origin.x + i, origin.y}] = {id, i}
	}
}
