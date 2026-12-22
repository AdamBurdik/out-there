package game

import "core:log"
import "core:strings"
import rl "vendor:raylib"

FONT_SIZE :: 24

ALLOWED_CHARS :: "abcdefghijklmnopqrstuvwxyz_-?!.,@#()[]"

GameplayState :: struct {
	player_pos:       Coord,
	player_direction: CardinalDirection,
	trail_map:        map[Coord]TrailCell,
	trail:            [dynamic]Coord,
}

TrailCell :: struct {
	char:      rune,
	coord:     Coord,
	direction: CardinalDirection,
}

get_n_from_trail :: proc(game_state: ^GameState, amount: int) -> (string, int) {
	trail := &game_state.gameplay.trail
	builder := strings.builder_make(context.temp_allocator)

	for i := 0; i < int(amount); i += 1 {

		if i >= len(trail) {
			return strings.to_string(builder), i
		}

		trail_coord := trail[len(trail) - 1 - i]
		strings.write_rune(&builder, game_state.gameplay.trail_map[trail_coord].char)
	}

	return strings.to_string(builder), amount
}

get_player_icon :: proc(game_state: ^GameState) -> rune {
	switch game_state.gameplay.player_direction {
	case .UP:
		return '∧'
	case .DOWN:
		return '∨'
	case .LEFT:
		return '<'
	case .RIGHT:
		return '>'
	}
	log.panicf("Unhandled CardinalDirection case: %v", game_state.gameplay.player_direction)
}

draw_gameplay :: proc(game_state: ^GameState) {
	cell_size := rl.MeasureTextEx(iosevka_font, "M", FONT_SIZE, 0)
	cell_w := cell_size.x
	cell_h := i32(FONT_SIZE)

	for y: i32 = 0; y < game_state.rows; y += 1 {
		for x: i32 = 0; x < game_state.columns; x += 1 {
			rl.DrawTextCodepoint(
				iosevka_font,
				' ', // or tile.glyph
				{f32(x) * cell_w, f32(y * cell_h)},
				FONT_SIZE,
				rl.WHITE,
			)
		}
	}

	// Draw trail
	for trail_coord in game_state.gameplay.trail {
        if trail_coord == game_state.gameplay.player_pos {
            continue
        }
        
		trail_cell, exists := game_state.gameplay.trail_map[trail_coord]
        if !exists {
            continue
        }

		rl.DrawTextCodepoint(
			iosevka_font,
			trail_cell.char,
			{f32(trail_cell.coord.x) * cell_w, f32(trail_cell.coord.y * cell_h)},
			FONT_SIZE,
			rl.WHITE,
		)
	}

	rl.DrawTextCodepoint(
		iosevka_font,
		get_player_icon(game_state),
		{
			f32(game_state.gameplay.player_pos.x) * cell_w,
			f32(game_state.gameplay.player_pos.y * cell_h),
		},
		FONT_SIZE,
		rl.WHITE,
	)
}

update_gameplay :: proc(game_state: ^GameState) {
	for r := rl.GetCharPressed(); r > 0; r = rl.GetCharPressed() {
		// Force A-Z to lowercase
		if r >= 'A' && r <= 'Z' {
			r += 32
		}

		if !strings.contains_rune(ALLOWED_CHARS, r) {
			continue
		}

		current_pos := game_state.gameplay.player_pos

		append(&game_state.gameplay.trail, current_pos)
        game_state.gameplay.trail_map[current_pos] = TrailCell{r, current_pos, game_state.gameplay.player_direction}

		dir := get_direction_vector(game_state.gameplay.player_direction)
		new_pos := Coord{current_pos.x + i32(dir.x), current_pos.y + i32(dir.y)}
		game_state.gameplay.player_pos = new_pos

		check_actions(game_state)
	}

	if rl.IsKeyPressed(.BACKSPACE) && len(game_state.gameplay.trail) > 0 {
		trail_coord := pop(&game_state.gameplay.trail)
        trail_cell := game_state.gameplay.trail_map[trail_coord]
		game_state.gameplay.player_pos = trail_coord
		game_state.gameplay.player_direction = trail_cell.direction
        delete_key(&game_state.gameplay.trail_map, trail_coord)
	}
}
