package game

import "core:fmt"
import "core:strings"
import "core:unicode/utf8"
import rl "vendor:raylib"

DashboardCategory :: enum {
	TRACKER,
	LAMP,
}

@(private = "file")
draw_tracker_category :: proc(game_state: ^GameState, origin: Coord) {
	tracker := game_state.gameplay.tracker

	for element, i in game_state.gameplay.tracker.elements {
		label := get_structure_label(element.structure)

		label_formatted := fmt.tprintf(
			"[%s] %s %s" if tracker.tracking_structure == element.structure else " %s  %s %s",
			label if !element.is_unknown else "???",
			format_x_coord(element.coord.x),
			format_y_coord(element.coord.y),
		)
		render_glyph_string(game_state, {origin.x, origin.y + i}, label_formatted, rl.WHITE)
	}
}

@(private = "file")
draw_lamp_category :: proc(game_state: ^GameState, origin: Coord) {
	render_glyph_string(
		game_state,
		{origin.x, origin.y},
		"STATE: [ON]" if game_state.gameplay.is_lamp_on else "STATE: [OFF]",
		rl.WHITE,
	)
}

draw_dashboard_expansion :: proc(
	game_state: ^GameState,
	dashboard_origin: Coord,
	dashboard_width: int,
) {
	dashboard := &game_state.gameplay.dashboard

	origin := Coord{dashboard_origin.x, dashboard_origin.y - 5}

	render_border(game_state, origin, dashboard_width, 4)
	render_border(game_state, origin, 9 + (2 if dashboard.cursor_pos.x == 0 else 0), 4)

	categories_offset := 2 if dashboard.cursor_pos.x == 0 else 0

	render_glyph_string(
		game_state,
		{origin.x + 2 + categories_offset, origin.y + 1},
		"Track",
		rl.WHITE,
	)
	render_glyph_string(
		game_state,
		{origin.x + 2 + categories_offset, origin.y + 2},
		"Lamp",
		rl.WHITE,
	)


	render_glyph(
		game_state,
		origin.x + 2 + dashboard.cursor_pos.x * 8,
		origin.y + 1 + dashboard.cursor_pos.y,
		'>',
		rl.WHITE,
	)

	stuff_origin := Coord{origin.x + 12 , origin.y + 1}

	switch game_state.gameplay.dashboard.selected_field {
	case .TRACKER:
		draw_tracker_category(game_state, stuff_origin)
	case .LAMP:
		draw_lamp_category(game_state, stuff_origin)

	}
}
