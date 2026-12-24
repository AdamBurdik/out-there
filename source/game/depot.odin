package game

import "core:fmt"
import "core:strings"
import rl "vendor:raylib"

DEPOT_UI_WIDTH :: 64
DEPOT_UI_HEIGHT :: 21

DepotState :: struct {
	input_buffer:   strings.Builder,
	input_feedback: strings.Builder,
}

load_depot_scene :: proc(game_state: ^GameState) {
	strings.builder_reset(&game_state.depot.input_feedback)
}

draw_depot_messages :: proc(game_state: ^GameState, coord: Coord) -> int {
	render_glyph_string(game_state, coord, "[ ??? ]", rl.WHITE)
	render_glyph_string(game_state, {coord.x, coord.y + 1}, "\"Lorem Ipsum\"", rl.WHITE)

	draw_separator(game_state, {coord.x, coord.y + 3})

	return 2
}

draw_depot_inventory :: proc(game_state: ^GameState, coord: Coord) -> int {
	render_glyph_string(game_state, coord, "BAG (2/3)", rl.WHITE)
	render_glyph_string(
		game_state,
		{coord.x + DEPOT_UI_WIDTH - 6 - 5, coord.y},
		fmt.tprintf("%4d$", game_state.gameplay.money),
		rl.WHITE,
	)


	for item_type, i in game_state.gameplay.inventory {
		display_name := get_item_display_name(item_type)
		render_glyph(game_state, coord.x, coord.y + 1 + i, '•', rl.WHITE)
		render_glyph_string(game_state, {coord.x + 2, coord.y + 1 + i}, display_name, rl.WHITE)

		// Price
		price := get_item_sell_price(item_type)
		render_glyph_string(
			game_state,
			{coord.x + 12, coord.y + 1 + i},
			fmt.tprintf("%d$", price),
			rl.WHITE,
		)
	}

	draw_separator(game_state, {coord.x, coord.y + 2 + len(game_state.gameplay.inventory)})

	return 1 + len(game_state.gameplay.inventory)
}

draw_depot_upgrades :: proc(game_state: ^GameState, coord: Coord) -> int {
	render_glyph_string(game_state, coord, "UPGRADES", rl.WHITE)
	render_glyph_string(game_state, {coord.x, coord.y + 1}, "• bag       3 -> 4", rl.WHITE)

	draw_separator(game_state, {coord.x, coord.y + 3})
	return 2
}

draw_depot_commands :: proc(game_state: ^GameState, coord: Coord) -> int {

	offset := 0
	if strings.builder_len(game_state.depot.input_feedback) > 0 {
		offset += 1
		render_glyph_string(
			game_state,
			{coord.x, coord.y},
			strings.to_string(game_state.depot.input_feedback),
			rl.WHITE,
		)
	}

	render_glyph_string(game_state, {coord.x, coord.y + offset}, ">", rl.WHITE)
	render_glyph_string(
		game_state,
		{coord.x + 2, coord.y + offset},
		strings.to_string(game_state.depot.input_buffer),
		rl.WHITE,
	)

	return 1 + offset
}

draw_separator :: proc(game_state: ^GameState, coord: Coord) {
	render_glyph(game_state, coord.x, coord.y, '─', rl.WHITE, repeat = DEPOT_UI_WIDTH - 6)
}

draw_depot_scene :: proc(game_state: ^GameState) {
	center_x := game_state.columns / 2
	center_y := game_state.rows / 2

	origin := Coord{center_x - DEPOT_UI_WIDTH / 2, center_y - DEPOT_UI_HEIGHT / 2}

	render_border(game_state, origin, DEPOT_UI_WIDTH, DEPOT_UI_HEIGHT)

	offset := 2

	offset += draw_depot_messages(game_state, {origin.x + 3, origin.y + offset})
	offset += 3
	offset += draw_depot_inventory(game_state, {origin.x + 3, origin.y + offset})
	offset += 3
	offset += draw_depot_upgrades(game_state, {origin.x + 3, origin.y + offset})
	offset += 3
	offset += draw_depot_commands(game_state, {origin.x + 3, origin.y + offset})
}

execute_command :: proc(game_state: ^GameState) {
	command := strings.to_string(game_state.depot.input_buffer)

	split: []string = strings.split(command, " ", context.temp_allocator)
	if len(split) < 0 {
		return
	}

	root := split[0]
	switch root {
	case "exit":
		switch_scene(game_state, .GAMEPLAY)
	case:
		strings.builder_reset(&game_state.depot.input_feedback)
		fmt.sbprintf(&game_state.depot.input_feedback, "Unknown command: %s", command)
	}


	strings.builder_reset(&game_state.depot.input_buffer)
}

update_depot_scene :: proc(game_state: ^GameState) {
	for k := rl.GetKeyPressed(); k != .KEY_NULL; k = rl.GetKeyPressed() {
		r: rune

		#partial switch k {
		case .A ..= .Z:
			r = rune(int(k) + 32)
		case .ZERO ..= .NINE:
			r = rune(k)
		case .SPACE:
			r = ' '
		case:
			continue
		}

		rl.PlaySound(click_sound_effect)
		strings.write_rune(&game_state.depot.input_buffer, r)
	}

	if rl.IsKeyPressed(.BACKSPACE) && strings.builder_len(game_state.depot.input_buffer) > 0 {
		rl.PlaySound(click_sound_effect)
		strings.pop_rune(&game_state.depot.input_buffer)
	}

	if rl.IsKeyPressed(.ENTER) && strings.builder_len(game_state.depot.input_buffer) > 0 {
		rl.PlaySound(click_sound_effect)
		execute_command(game_state)
	}
}
