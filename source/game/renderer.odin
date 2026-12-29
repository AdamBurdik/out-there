package game

import "core:unicode/utf8"
import rl "vendor:raylib"

// Renders glyph to world space. This means it's position is influenced by camera.
// And player position is always the center.
render_world_glyph :: proc(
	game_state: ^GameState,
	column: int,
	row: int,
	glyph: rune,
	foreground: rl.Color,
	background := BACKGROUND_COLOR,
	flipped: bool = false,
) {
	center_x := game_state.columns / 2
	center_y := game_state.rows / 2

	cam_x := f32(game_state.gameplay.player_pos.x) + game_state.gameplay.camera_offset.x
	cam_y := f32(game_state.gameplay.player_pos.y) + game_state.gameplay.camera_offset.y

	screen_x := f32(center_x) + (f32(column) - cam_x)
	screen_y := f32(center_y) + (f32(row) - cam_y)

	pos: rl.Vector2 = {screen_x * game_state.cell_w, screen_y * FONT_SIZE}

	fg := foreground
	bg := background
	if flipped {
		fg = background
		bg = foreground
	}

	rl.DrawRectangleRec({pos.x, pos.y, game_state.cell_w, FONT_SIZE}, background)
	rl.DrawTextCodepoint(get_font(game_state), glyph, pos, FONT_SIZE, foreground)
}

// Renders glyph to UI. Exactly where specified, no offsets or anything.
render_glyph :: proc(
	game_state: ^GameState,
	column: int,
	row: int,
	glyph: rune,
	foreground: rl.Color,
	background := BACKGROUND_COLOR,
	flipped: bool = false,
	repeat: int = 1,
) {
	fg := foreground
	bg := background
	if flipped {
		fg = background
		bg = foreground
	}

	for i := 0; i < repeat; i += 1 {
		pos: rl.Vector2 = {f32(column + i) * game_state.cell_w, f32(row) * FONT_SIZE}
		rl.DrawRectangleRec({pos.x, pos.y, game_state.cell_w, FONT_SIZE}, background)
		rl.DrawTextCodepoint(get_font(game_state), glyph, pos, FONT_SIZE, foreground)
	}
}

render_border :: proc(
	game_state: ^GameState,
	origin: Coord,
	width: int,
	height: int,
	foreground := rl.WHITE,
	background := BACKGROUND_COLOR,
	title: Maybe(string) = nil,
) {
	if height < 1 {
		return
	}

	rl.DrawRectangleRec(
		{
			f32(origin.x) * game_state.cell_w,
			f32(origin.y) * FONT_SIZE,
			f32(width) * game_state.cell_w,
			f32(height + 2) * FONT_SIZE,
		},
		background,
	)

	// Top
	render_glyph(game_state, origin.x, origin.y, '┌', foreground)
	render_glyph(game_state, origin.x + 1, origin.y, '─', foreground, repeat = width - 2)
	render_glyph(game_state, origin.x + width - 1, origin.y, '┐', foreground)

	if title_string, ok := title.?; ok && len(title_string) > 0 {
		title_len := utf8.rune_count_in_string(title_string)
		inner_width := width - 2

		if title_len <= inner_width {
			start_x := origin.x + (width - title_len) / 2
			if title_len + 2 <= inner_width {
				render_glyph(game_state, start_x - 1, origin.y, ' ', foreground, background)
				render_glyph(
					game_state,
					start_x + title_len,
					origin.y,
					' ',
					foreground,
					background,
				)
			}
			render_glyph_string(
				game_state,
				{start_x, origin.y},
				title_string,
				foreground,
				background,
			)
		}
	}
	render_glyph(game_state, origin.x + width - 1, origin.y, '┐', foreground)

	// Sides
	for i := 1; i <= height; i += 1 {
		render_glyph(game_state, origin.x, origin.y + i, '│', foreground)
		render_glyph(game_state, origin.x + width - 1, origin.y + i, '│', foreground)
	}

	// Bottom
	render_glyph(game_state, origin.x, origin.y + height + 1, '└', foreground)
	render_glyph(
		game_state,
		origin.x + 1,
		origin.y + height + 1,
		'─',
		foreground,
		repeat = width - 2,
	)
	render_glyph(game_state, origin.x + width - 1, origin.y + height + 1, '┘', foreground)
}

render_glyph_string :: proc(
	game_state: ^GameState,
	origin: Coord,
	sequence: string,
	foreground: rl.Color,
	background := BACKGROUND_COLOR,
	flipped: bool = false,
) {
	col := 0
	for glyph in sequence {
		render_glyph(game_state, origin.x + col, origin.y, glyph, foreground, background, flipped)
		col += 1
	}
}
