package game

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
		return 0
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
	}

	// Horizontal movement
	if dir.x != 0 {
		column = min(max(0, column + dir.x), 1)
		row_count := get_row_count_in_column(game_state, column)
		row = clamp(row, 0, get_row_count_in_column(game_state, column) - 1)
	}

	if column == 0 {
		main_menu.selected_category = Category(row)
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
    case .CREDITS:
    // TODO: Add settings
    case .QUIT:
        shutdown()
    }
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

	render_glyph(
		game_state,
		categories_origin.x + main_menu.cursor_pos.x + 2,
		categories_origin.y + main_menu.cursor_pos.y + 1,
		'>',
		rl.WHITE,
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
