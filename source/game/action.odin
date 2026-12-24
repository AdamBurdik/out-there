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

try_change_direction :: proc(game_state: ^GameState, new_dir: CardinalDirection, length: int) {
	fg: rl.Color
	bg: rl.Color

	if new_dir != get_oposite_direction(game_state.gameplay.player_direction) {
		game_state.gameplay.player_direction = new_dir
		fg = rl.WHITE
		bg = rl.WHITE
	} else {
		bg = rl.RED
		fg = rl.RED
	}

	highlight_last_n_from_trail(game_state, length, fg, bg)
}

execute_action :: proc(game_state: ^GameState, action: ActionType) {
	log.debugf("Executing action: %v", action)

	switch action {
	case .CHANGE_DIRECTION_UP:
		try_change_direction(game_state, .UP, 2)
	case .CHANGE_DIRECTION_DOWN:
		try_change_direction(game_state, .DOWN, 4)
	case .CHANGE_DIRECTION_LEFT:
		try_change_direction(game_state, .LEFT, 4)
	case .CHANGE_DIRECTION_RIGHT:
		try_change_direction(game_state, .RIGHT, 5)
	case .ENTER_STRUCTURE:
		found, structure := get_highlighted_structure(game_state)
		if !found do return

		switch structure.type {
		case .DEPOT:
			switch_scene(game_state, .DEPOT)
		}

		log.debugf("Entering structure: %v", structure.type)
		highlight_last_n_from_trail(game_state, 5, rl.ORANGE)
		game_state.gameplay.camera_moving_t = 0
		game_state.gameplay.camera_start_offset = {}
		game_state.gameplay.camera_offset = {}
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
