package game

import rl "vendor:raylib"

on_character_typed :: proc(game_state: ^GameState, char: rune) {
	gameplay := &game_state.gameplay

	current_pos := gameplay.player_pos
	dir := get_direction_vector(gameplay.player_direction)
	new_pos := Coord{current_pos.x + int(dir.x), current_pos.y + int(dir.y)}

	if fixed_cell, exist := gameplay.fixed_cells[new_pos]; exist {
		if fixed_cell.blocks {
			gameplay.characters_typed_stuck_streak += 1
			if gameplay.characters_typed_stuck_streak > 3 {
				show_tip(game_state, .STUCK)
			}
			return
		}
	}

	gameplay.characters_typed_stuck_streak = 0

	append(&gameplay.trail, current_pos)
	gameplay.trail_map[current_pos] = TrailCell {
		char,
		current_pos,
		gameplay.player_direction,
		rl.WHITE,
		BACKGROUND_COLOR,
		false,
	}

	set_player_pos(game_state, new_pos)

	rl.PlaySound(click_sound_effect)

	check_actions(game_state)
	check_collectables(game_state)
	check_structures(game_state)

	game_state.gameplay.characters_typed += 1

	if has_tip(game_state, .ANY_KEY_TO_MOVE) && game_state.gameplay.characters_typed > 10 {
		show_tip(game_state, .CHANGE_DIRECTION)
	}
}
