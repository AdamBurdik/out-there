package game

import "core:fmt"
import "core:strconv"
import "core:strings"
import "core:unicode/utf8"
import rl "vendor:raylib"

DEPOT_UI_WIDTH :: 64
DEPOT_UI_HEIGHT :: 21
DEPOT_MAX_DIALOG_WIDTH :: DEPOT_UI_WIDTH - 6

DepotState :: struct {
	dialog: Dialog,
}

load_depot_scene :: proc(game_state: ^GameState) {
	if !has_seen_dialog(&game_state.depot.dialog, .FIRST_DEPOT_VISIT) {
		add_dialog_to_queue(&game_state.depot.dialog, .FIRST_DEPOT_VISIT, DEPOT_MAX_DIALOG_WIDTH)
	}
}

draw_depot_dialog :: proc(game_state: ^GameState, origin: Coord) {
	dialog := &game_state.depot.dialog

	current_instance, ok := dialog.current_instance.?
	if !ok {
		return
	}

	current_page := current_instance.pages[current_instance.current_page_index]

	name_length := utf8.rune_count_in_string(current_page.name)

	render_glyph(game_state, origin.x, origin.y, '[', rl.WHITE)
	render_glyph_string(game_state, {origin.x + 2, origin.y}, current_page.name, rl.WHITE)
	render_glyph(game_state, origin.x + 3 + name_length, origin.y, ']', rl.WHITE)

	char_count := 0
	outer: for line, i in current_page.lines {
		for glyph, col in line {
			if char_count >= dialog.char_counter {
				break outer
			}
			render_glyph(game_state, origin.x + col, origin.y + 1 + i, glyph, rl.WHITE)
			if glyph != ' ' {
				char_count += 1
			}
		}
	}
}

draw_depot_bag :: proc(game_state: ^GameState, origin: Coord) {

}

draw_depot_upgrades :: proc(game_state: ^GameState, origin: Coord) {

}

draw_depot_deliveries :: proc(game_state: ^GameState, origin: Coord) {

}

draw_depot_delivery_info :: proc(game_state: ^GameState, origin: Coord) {

}

draw_depot_scene :: proc(game_state: ^GameState) {
	center_x := game_state.columns / 2
	center_y := game_state.rows / 2

	origin := Coord{center_x - DEPOT_UI_WIDTH / 2, center_y - DEPOT_UI_HEIGHT / 2}

	render_border(game_state, origin, DEPOT_UI_WIDTH, DEPOT_UI_HEIGHT)
	draw_depot_dialog(game_state, {origin.x + 3, origin.y + 1})
}

update_depot_scene :: proc(game_state: ^GameState) {
	update_dialog(game_state, &game_state.depot.dialog)
}
