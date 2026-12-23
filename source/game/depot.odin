package game

import "core:fmt"
import rl "vendor:raylib"

DEPOT_UI_WIDTH :: 64
DEPOT_UI_HEIGHT :: 21

DepotState :: struct {}

draw_depot_messages :: proc(game_state: ^GameState, coord: Coord) -> int {
	render_glyph_string(game_state, coord, "[ ??? ]", rl.WHITE)
	render_glyph_string(game_state, {coord.x, coord.y + 1}, "\"Lorem Ipsum\"", rl.WHITE)

	draw_separator(game_state, {coord.x, coord.y + 3})

	return 2
}

draw_depot_inventory :: proc(game_state: ^GameState, coord: Coord) -> int {
	render_glyph_string(game_state, coord, "BAG (2/3)", rl.WHITE)
	render_glyph_string(game_state, {coord.x + DEPOT_UI_WIDTH - 6 - 3, coord.y}, "15$", rl.WHITE)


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
    render_glyph_string(game_state, {coord.x, coord.y}, "> ", rl.WHITE)
	return 1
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

update_depot_scene :: proc(game_state: ^GameState) {

}
