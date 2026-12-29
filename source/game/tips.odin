package game

import "core:unicode/utf8"
import rl "vendor:raylib"

Tip :: enum {
	ANY_KEY_TO_MOVE,
	CHANGE_DIRECTION,
	ENTER_STRUCTURE,
	STUCK,
}

TipDefinition :: struct {
	lines: []string,
}

TIP_DEFINITIONS := [Tip]TipDefinition {
	.ANY_KEY_TO_MOVE  = {{"Type any key to move"}},
	.CHANGE_DIRECTION = {{"Type up/down/left/right", "to change direction"}},
	.ENTER_STRUCTURE  = {{"Type enter near structure", "to enter it"}},
	.STUCK            = {{"Stuck? use backspace to", "delete typed chars"}},
}

show_tip :: proc(game_state: ^GameState, tip: Tip) {
	game_state.gameplay.current_tip = tip
}

has_tip :: proc(game_state: ^GameState, predicate: Tip) -> bool {
	tip, ok := game_state.gameplay.current_tip.?
	return ok && tip == predicate
}

get_longest_line_width :: proc(tip: Tip) -> int {
	tip_definition := TIP_DEFINITIONS[tip]

	max_width := 0
	for line in tip_definition.lines {
		if count := utf8.rune_count_in_string(line); count > max_width {
			max_width = count
		}
	}

	return max_width
}

draw_tips :: proc(game_state: ^GameState) {
	tip, ok := game_state.gameplay.current_tip.?
	if !ok {
		return
	}

	max_width := get_longest_line_width(tip)
	tip_definition := TIP_DEFINITIONS[tip]

	border_width := max_width + 4
	border_height := len(tip_definition.lines)

	origin: Coord = {game_state.columns - border_width, game_state.rows - border_height - 2}

	render_border(game_state, origin, border_width, border_height, title = "tips")

	for line, i in tip_definition.lines {
		render_glyph_string(game_state, {origin.x + 2, origin.y + 1 + i}, line, rl.WHITE)
	}
}
