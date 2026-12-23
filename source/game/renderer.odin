package game

import rl "vendor:raylib"

render_world_glyph :: proc(
	game_state: ^GameState,
	column: int,
	row: int,
	glyph: rune,
	foreground: rl.Color,
	background: rl.Color = rl.BLACK,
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
	rl.DrawTextCodepoint(iosevka_font, glyph, pos, FONT_SIZE, foreground)
}