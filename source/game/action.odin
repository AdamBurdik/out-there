package game

import "core:log"
import "core:strings"

ActionType :: enum {
	CHANGE_DIRECTION_UP,
	CHANGE_DIRECTION_DOWN,
	CHANGE_DIRECTION_LEFT,
	CHANGE_DIRECTION_RIGHT,
}

ActionDefinition :: struct {
	sequence: string,
}

ACTION_DEFINITIONS :: [ActionType]ActionDefinition {
	.CHANGE_DIRECTION_UP = {sequence = "up"},
	.CHANGE_DIRECTION_DOWN = {sequence = "down"},
	.CHANGE_DIRECTION_LEFT = {sequence = "left"},
	.CHANGE_DIRECTION_RIGHT = {sequence = "right"},
}

try_change_direction :: proc(game_state: ^GameState, new_dir: CardinalDirection) {
	if new_dir != get_oposite_direction(game_state.gameplay.player_direction) {
		game_state.gameplay.player_direction = new_dir
	}
}

execute_action :: proc(game_state: ^GameState, action: ActionType) {
	log.debugf("Executing action: %v", action)

	switch action {
	case .CHANGE_DIRECTION_UP:
		try_change_direction(game_state, .UP)
	case .CHANGE_DIRECTION_DOWN:
		try_change_direction(game_state, .DOWN)
	case .CHANGE_DIRECTION_LEFT:
		try_change_direction(game_state, .LEFT)
	case .CHANGE_DIRECTION_RIGHT:
		try_change_direction(game_state, .RIGHT)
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
