package game

import "core:fmt"
import "core:log"
import "core:strings"
import rl "vendor:raylib"

FONT_SIZE :: 24
CAMERA_MOVE_DURATION :: 0.3
ALLOWED_CHARS :: "abcdefghijklmnopqrstuvwxyz_-?!.,@#()[]"

GameplayState :: struct {
	// Player stuff
	player_pos:                    Coord,
	camera_offset:                 rl.Vector2,
	camera_start_offset:           rl.Vector2,
	camera_moving_t:               f32,
	player_direction:              CardinalDirection,

	// Trail
	trail_map:                     map[Coord]TrailCell,
	trail:                         [dynamic]Coord,

	// Collectables
	collectables_lookup:           map[Coord]CollectableCell,
	collectables_map:              map[int]Collectable,

	// Inventory
	inventory:                     [MAXIMUM_INVENTORY_SIZE]ItemType,

	// Fixed cells
	fixed_cells:                   map[Coord]FixedCell,

	// Structures
	structures:                    [dynamic]Structure,

	// Money
	money:                         int,

	// Upgrades
	upgrades:                      map[UpgradeType]Upgrade,

	// Dialog
	using dialog:                  Dialog,

	// Tasks
	active_tasks:                  bit_set[Task],
	completed_tasks:               bit_set[Task],

	// Tips
	current_tip:                   Maybe(Tip),

	// Stats
	characters_typed:              int,
	garbage_collected:             int,

	// Non important stats
	// Used for showing stuck? tip
	characters_typed_stuck_streak: int,

	// Tracker
	using tracker:                 Tracker,

	// UI
	dashboard:                     Dashboard,

	// Settings ig?
	is_lamp_on:                    bool,
}

FixedCell :: struct {
	char:       rune,
	coord:      Coord,
	foreground: rl.Color,
	background: rl.Color,
	blocks:     bool,
}

TrailCell :: struct {
	char:           rune,
	coord:          Coord,
	direction:      CardinalDirection,
	foreground:     rl.Color,
	background:     rl.Color,
	is_highlighted: bool,
}

load_gameplay_state :: proc(game_state: ^GameState) {
	if !has_seen_dialog(&game_state.gameplay.dialog, .INTRO_DIALOG) {
		add_dialog_to_queue(&game_state.gameplay.dialog, .INTRO_DIALOG)
	}
}

get_n_from_trail :: proc(game_state: ^GameState, amount: int) -> (string, int) {
	trail := &game_state.gameplay.trail
	builder := strings.builder_make(context.temp_allocator)

	for i := 0; i < amount; i += 1 {

		if i >= len(trail) {
			return strings.to_string(builder), i
		}

		trail_coord := trail[len(trail) - 1 - i]
		strings.write_rune(&builder, game_state.gameplay.trail_map[trail_coord].char)
	}

	return strings.to_string(builder), amount
}

highlight_last_n_from_trail :: proc(
	game_state: ^GameState,
	amount: int,
	fg := rl.WHITE,
	bg := BACKGROUND_COLOR,
) {
	trail := &game_state.gameplay.trail

	for i := 0; i < amount; i += 1 {

		if i >= len(trail) {
			return
		}

		trail_coord := trail[len(trail) - 1 - i]
		trail_cell := &game_state.gameplay.trail_map[trail_coord]
		trail_cell.is_highlighted = true
		trail_cell.foreground = fg
		trail_cell.background = bg
	}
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

get_trail_prefix_amount :: proc(game_state: ^GameState, text: string) -> int {
	text_len := len(text)
	trail_len := len(game_state.gameplay.trail)

	if text_len == 0 || trail_len == 0 {
		return 0
	}

	max_match := min(text_len, trail_len)

	for match_len := max_match; match_len >= 1; match_len -= 1 {
		prefix := text[:match_len]
		is_match := true

		start_idx := trail_len - match_len
		for char, i in prefix {
			coord := game_state.gameplay.trail[start_idx + i]
			cell := game_state.gameplay.trail_map[coord]

			if cell.char != char {
				is_match = false
				break
			}
		}

		if is_match {
			return match_len
		}
	}

	return 0
}

draw_helper_arrows :: proc(game_state: ^GameState) {
	center_x := game_state.columns / 2
	center_y := game_state.rows / 2

	switch game_state.gameplay.player_direction {
	case .UP:
		render_glyph(
			game_state,
			center_x - 1,
			center_y - 4 + get_trail_prefix_amount(game_state, "left"),
			'<',
			rl.ORANGE,
		) // Left
		render_glyph(
			game_state,
			center_x + 1,
			center_y - 5 + get_trail_prefix_amount(game_state, "right"),
			'>',
			rl.ORANGE,
		) // Right
	case .DOWN:
		render_glyph(
			game_state,
			center_x - 1,
			center_y + 4 - get_trail_prefix_amount(game_state, "left"),
			'<',
			rl.ORANGE,
		) // Left
		render_glyph(
			game_state,
			center_x + 1,
			center_y + 5 - get_trail_prefix_amount(game_state, "right"),
			'>',
			rl.ORANGE,
		) // Right
	case .LEFT:
		render_glyph(
			game_state,
			center_x - 2 + get_trail_prefix_amount(game_state, "up"),
			center_y - 1,
			'∧',
			rl.ORANGE,
		) // Up
		render_glyph(
			game_state,
			center_x - 4 + get_trail_prefix_amount(game_state, "down"),
			center_y + 1,
			'∨',
			rl.ORANGE,
		) // Down
	case .RIGHT:
		render_glyph(
			game_state,
			center_x + 2 - get_trail_prefix_amount(game_state, "up"),
			center_y - 1,
			'∧',
			rl.ORANGE,
		) // Up
		render_glyph(
			game_state,
			center_x + 4 - get_trail_prefix_amount(game_state, "down"),
			center_y + 1,
			'∨',
			rl.ORANGE,
		) // Down
	}
}

draw_gameplay_scene :: proc(game_state: ^GameState) {
	draw_background_props(game_state)

	cell_size := rl.MeasureTextEx(get_font(game_state), "M", FONT_SIZE, 0)
	cell_w := cell_size.x
	cell_h := FONT_SIZE

	center_x := game_state.columns / 2
	center_y := game_state.rows / 2
	cam_x := f32(game_state.gameplay.player_pos.x) + game_state.gameplay.camera_offset.x
	cam_y := f32(game_state.gameplay.player_pos.y) + game_state.gameplay.camera_offset.y

	// for y := 0; y < game_state.rows; y += 1 {
	// 	for x := 0; x < game_state.columns; x += 1 {
	// 		rl.DrawTextCodepoint(
	// 			iosevka_font,
	// 			' ',
	// 			{f32(x) * cell_w, f32(y * cell_h)},
	// 			FONT_SIZE,
	// 			rl.WHITE,
	// 		)
	// 	}
	// }

	// Draw collectables
	for coord, collectable in game_state.gameplay.collectables_map {
		text_color := collectable.color
		if collectable.is_collected {
			text_color = BACKGROUND_COLOR}

		definition := get_item_definition(collectable.item)

		for char, i in definition.sequence {
			screen_x := f32(center_x) + (f32(collectable.coord.x + i) - cam_x)
			screen_y := f32(center_y) + (f32(collectable.coord.y) - cam_y)

			render_world_glyph(
				game_state,
				collectable.coord.x + i,
				collectable.coord.y,
				char,
				text_color,
			)
		}
	}

	for coord, fixed_cell in game_state.gameplay.fixed_cells {
		render_world_glyph(
			game_state,
			fixed_cell.coord.x,
			fixed_cell.coord.y,
			fixed_cell.char,
			fixed_cell.foreground,
			fixed_cell.background,
		)
	}

	// Draw trail relative to the eased camera position
	for trail_coord in game_state.gameplay.trail {
		if trail_coord == game_state.gameplay.player_pos {
			continue
		}

		trail_cell, exists := game_state.gameplay.trail_map[trail_coord]
		if !exists {
			continue
		}

		text_color := trail_cell.foreground
		background_color := trail_cell.background

		if trail_cell.is_highlighted {
			text_color = BACKGROUND_COLOR
			background_color = trail_cell.foreground
		}

		collectable_cell, exist := game_state.gameplay.collectables_lookup[trail_coord]
		if exist {
			colectable := game_state.gameplay.collectables_map[collectable_cell.id]
			definition := get_item_definition(colectable.item)

			if colectable.is_collected {
				text_color = BACKGROUND_COLOR
				background_color = colectable.color
			} else if trail_cell.char == definition.sequence[collectable_cell.sequence_index] {
				text_color = colectable.color
				background_color = BACKGROUND_COLOR
			} else {
				background_color = rl.RED
			}
		}

		render_world_glyph(
			game_state,
			trail_cell.coord.x,
			trail_cell.coord.y,
			trail_cell.char,
			text_color,
			background_color,
		)
	}

	render_world_glyph(
		game_state,
		game_state.gameplay.player_pos.x,
		game_state.gameplay.player_pos.y,
		get_player_icon(game_state),
		rl.WHITE,
	)

	if game_state.settings.helper_arrows {
		draw_helper_arrows(game_state)
	}

	draw_darkness(game_state)

	draw_ui_overlay(game_state)
}

update_gameplay_scene :: proc(game_state: ^GameState) {
	gameplay := &game_state.gameplay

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

		if !strings.contains_rune(ALLOWED_CHARS, r) {
			continue
		}

		on_character_typed(game_state, r)
	}

	if rl.IsKeyPressed(.BACKSPACE) && len(gameplay.trail) > 0 {
		trail_coord := pop(&gameplay.trail)
		trail_cell := gameplay.trail_map[trail_coord]
		set_player_pos(game_state, trail_coord)
		gameplay.player_direction = trail_cell.direction
		delete_key(&gameplay.trail_map, trail_coord)
		play_click_sound()

		check_structures(game_state)
	}

	// Ease camera_offset smoothly back to {0, 0}
	if gameplay.camera_moving_t < 1 {
		gameplay.camera_moving_t = min(
			gameplay.camera_moving_t + rl.GetFrameTime() / CAMERA_MOVE_DURATION,
			1,
		)
		eased := ease_out_cubic(gameplay.camera_moving_t)
		gameplay.camera_offset = {
			gameplay.camera_start_offset.x * (1 - eased),
			gameplay.camera_start_offset.y * (1 - eased),
		}
	}

	if ODIN_DEBUG {
		if rl.IsKeyPressed(.F1) {
			add_money(game_state, 999)
		}
	}

	if current, ok := game_state.gameplay.dialog.current_instance.?; ok {
		update_dialog(game_state, &game_state.gameplay.dialog)
	}

	update_dashboard(game_state)
}

set_player_pos :: proc(game_state: ^GameState, new_pos: Coord) {
	gameplay := &game_state.gameplay
	old_pos := gameplay.player_pos
	gameplay.player_pos = new_pos

	gameplay.camera_offset = {
		gameplay.camera_offset.x + f32(old_pos.x - new_pos.x),
		gameplay.camera_offset.y + f32(old_pos.y - new_pos.y),
	}
	gameplay.camera_start_offset = gameplay.camera_offset
	gameplay.camera_moving_t = 0
}

add_money :: proc(game_state: ^GameState, amount: int) -> int {
	game_state.gameplay.money += amount
	return game_state.gameplay.money
}

take_money :: proc(game_state: ^GameState, amount: int) {
	game_state.gameplay.money += amount
}

delete_gameplay_state :: proc(game_state: ^GameState) {

}
