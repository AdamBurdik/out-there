package game

import "core:log"
import "core:strings"
import rl "vendor:raylib"

ActionType :: enum {
	CHANGE_DIRECTION_UP,
	CHANGE_DIRECTION_DOWN,
	CHANGE_DIRECTION_LEFT,
	CHANGE_DIRECTION_RIGHT,
	ENTER_STRUCTURE,
}

ActionDefinition :: struct {
	sequence: string,
}

ACTION_DEFINITIONS :: [ActionType]ActionDefinition {
	.CHANGE_DIRECTION_UP = {sequence = "up"},
	.CHANGE_DIRECTION_DOWN = {sequence = "down"},
	.CHANGE_DIRECTION_LEFT = {sequence = "left"},
	.CHANGE_DIRECTION_RIGHT = {sequence = "right"},
	.ENTER_STRUCTURE = {sequence = "enter"},
}

try_change_direction :: proc(game_state: ^GameState, new_dir: CardinalDirection) -> bool {
	if new_dir != get_oposite_direction(game_state.gameplay.player_direction) {
		game_state.gameplay.player_direction = new_dir
		return true
	}
	return false
}

execute_action :: proc(game_state: ^GameState, action: ActionType) {
	log.debugf("Executing action: %v", action)

	switch action {
	case .CHANGE_DIRECTION_UP:
		if try_change_direction(game_state, .UP) do highlight_last_n_from_trail(game_state, 2)
	case .CHANGE_DIRECTION_DOWN:
		if try_change_direction(game_state, .DOWN) do highlight_last_n_from_trail(game_state, 4)
	case .CHANGE_DIRECTION_LEFT:
		if try_change_direction(game_state, .LEFT) do highlight_last_n_from_trail(game_state, 4)
	case .CHANGE_DIRECTION_RIGHT:
		if try_change_direction(game_state, .RIGHT) do highlight_last_n_from_trail(game_state, 5)
	case .ENTER_STRUCTURE:
		found, structure := get_highlighted_structure(game_state)
		if !found do return

		// TODO: Enter structure UI

		log.debugf("Entering structure: %v", structure.type)
		highlight_last_n_from_trail(game_state, 5, rl.ORANGE)
	}
}

check_actions :: proc(game_state: ^GameState) {
	for definition, type in ACTION_DEFINITIONS {
		sequence_length := len(definition.sequence)

		last_typed, amount := get_n_from_trail(game_state, len(definition.sequence))
		if amount != sequence_length {
			continue
		}

		rev := strings.reverse(definition.sequence, context.temp_allocator)
		if last_typed == rev {
			execute_action(game_state, type)
			return
		}
	}
}
