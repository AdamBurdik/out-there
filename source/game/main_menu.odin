package game

import "core:fmt"
import rl "vendor:raylib"

TITLE := []string {
	`   ____        _     _______ _                    `,
	`  / __ \      | |   |__   __| |                   `,
	` | |  | |_   _| |_     | |  | |__   ___ _ __ ___  `,
	` | |  | | | | | __|    | |  | '_ \ / _ \ '__/ _ \ `,
	` | |__| | |_| | |_     | |  | | | |  __/ | |  __/ `,
	`  \____/ \__,_|\__|    |_|  |_| |_|\___|_|  \___| `,
}

ORIGIN :: Coord{40, 10}
SETTINGS_ROWS :: 4

@(private = "file")
Category :: enum {
	PLAY,
	SETTINGS,
	CREDITS,
	QUIT,
}

MainMenuState :: struct {
	selected_category: Category,
	cursor_pos:        Coord,
}

load_main_menu_scene :: proc(game_state: ^GameState) {

}

@(private = "file")
get_row_count_in_column :: proc(game_state: ^GameState, column: int) -> int {
	if column == 0 {
		return 4
	}

	main_menu := &game_state.main_menu

	switch main_menu.selected_category {
	case .PLAY:
		return 0
	case .SETTINGS:
		return 1
	case .CREDITS:
		return 1
	case .QUIT:
		return 0
	}

	return 0
}

@(private = "file")
move_cursor :: proc(game_state: ^GameState, dir: Coord) {
	main_menu := &game_state.main_menu

	column := main_menu.cursor_pos.x
	row := main_menu.cursor_pos.y

	// Vertical movement
	if dir.y != 0 {
		row = min(max(0, row + dir.y), get_row_count_in_column(game_state, column) - 1)

		if column == 0 {
			main_menu.selected_category = Category(row)
		}
	}

	// Horizontal movement
	if dir.x != 0 {
		temp_column := min(max(0, column + dir.x), 1)
		row_count := get_row_count_in_column(game_state, temp_column)
		if row_count > 0 {
			column = temp_column
			row = clamp(row, 0, get_row_count_in_column(game_state, column) - 1)
		}
	}

	if column == 0 {
		row = int(main_menu.selected_category)
	}

	main_menu.cursor_pos.x = column
	main_menu.cursor_pos.y = row
}


@(private = "file")
on_cursor_press :: proc(game_state: ^GameState) {
	main_menu := &game_state.main_menu

	switch main_menu.selected_category {
	case .PLAY:
		switch_scene(game_state, .GAMEPLAY)
	case .SETTINGS:
		// TODO: Add settings
		switch main_menu.cursor_pos.y {
		case 0:
			game_state.settings.helper_arrows = !game_state.settings.helper_arrows
		}
	case .CREDITS:
	// TODO: Add settings
	case .QUIT:
		shutdown()
	}
}

draw_settings_category :: proc(game_state: ^GameState, origin: Coord) {
	settings := &game_state.settings
	main_menu := &game_state.main_menu

	list_origin := Coord{origin.x + 4, origin.y + 1}

	render_border(game_state, origin, 39, SETTINGS_ROWS)
	render_glyph_string(
		game_state,
		{list_origin.x, list_origin.y},
		fmt.tprintf("Helper arrows [%s]", "ON" if settings.helper_arrows else "OFF"),
		rl.WHITE,
	)

	description_origin := Coord{origin.x + 2, origin.y + SETTINGS_ROWS}
	switch main_menu.cursor_pos.y {
	case 0:
		render_glyph_string(
			game_state,
			{description_origin.x, description_origin.y - 1},
			"Helps you plan when to start",
			rl.WHITE,
		)
		render_glyph_string(
			game_state,
			{description_origin.x, description_origin.y},
			"typing word for turning",
			rl.WHITE,
		)
	}
}

draw_credits_category :: proc(game_state: ^GameState, origin: Coord) {
	render_border(game_state, origin, 24, SETTINGS_ROWS)
	render_glyph_string(game_state, {origin.x + 4, origin.y + 1}, "Nothing here yet", rl.WHITE)
}

draw_main_menu_scene :: proc(game_state: ^GameState) {
	main_menu := &game_state.main_menu

	rl.ClearBackground(BACKGROUND_COLOR)

	draw_background_props(game_state)

	for row, i in TITLE {
		render_glyph_string(game_state, {ORIGIN.x, ORIGIN.y + i}, row, rl.WHITE)
	}

	categories_origin := Coord{ORIGIN.x, ORIGIN.y + len(TITLE) + 2}
	render_border(game_state, categories_origin, 15, 4)
	render_glyph_string(
		game_state,
		{categories_origin.x + 4, categories_origin.y + 1},
		"Play",
		rl.WHITE,
	)
	render_glyph_string(
		game_state,
		{categories_origin.x + 4, categories_origin.y + 2},
		"Settings",
		rl.WHITE,
	)
	render_glyph_string(
		game_state,
		{categories_origin.x + 4, categories_origin.y + 3},
		"Credits",
		rl.WHITE,
	)
	render_glyph_string(
		game_state,
		{categories_origin.x + 4, categories_origin.y + 4},
		"Quit",
		rl.WHITE,
	)

	origin := Coord{categories_origin.x + 15, categories_origin.y}
	switch main_menu.selected_category {
	case .PLAY:
	case .SETTINGS:
		draw_settings_category(game_state, origin)
	case .CREDITS:
		draw_credits_category(game_state, origin)
	case .QUIT:
	}

	render_glyph(
		game_state,
		categories_origin.x + main_menu.cursor_pos.x * 15 + 2,
		categories_origin.y + main_menu.cursor_pos.y + 1,
		'>',
		rl.WHITE,
	)

	render_glyph_string(
		game_state,
		{categories_origin.x + 1, categories_origin.y + 6},
		"[↑←↓→] [ENTER]",
		rl.GRAY,
		TRANSPARENT_COLOR,
	)
}

update_main_menu_scene :: proc(game_state: ^GameState) {
	// Controls for cursor
	if rl.IsKeyPressed(.UP) {
		move_cursor(game_state, {0, -1})
	}
	if rl.IsKeyPressed(.DOWN) {
		move_cursor(game_state, {0, 1})
	}
	if rl.IsKeyPressed(.LEFT) {
		move_cursor(game_state, {-1, 0})
	}
	if rl.IsKeyPressed(.RIGHT) {
		move_cursor(game_state, {1, 0})
	}
	if rl.IsKeyPressed(.ENTER) {
		on_cursor_press(game_state)
	}
}
