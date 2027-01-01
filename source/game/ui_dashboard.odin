package game

import "core:fmt"
import "core:math"
import "core:strings"
import "core:unicode/utf8"
import rl "vendor:raylib"

DASHBOARD_CATEGORY_AMOUNT :: 4

Dashboard :: struct {
	is_expanded:    bool,
	selected_field: DashboardCategory,
	cursor_pos:     Coord,
}

@(private = "file")
get_row_count_in_column :: proc(game_state: ^GameState, column: int) -> int {
	if column == 0 {
		// TODO: Make it return DASHBOARD_CATEGORY_AMOUNT, when all categories are implemented
		return 2
	}

	dashboard := &game_state.gameplay.dashboard

	switch dashboard.selected_field {
	case .TRACKER:
		return math.min(len(game_state.gameplay.tracker.elements), DASHBOARD_CATEGORY_AMOUNT)
	case .LAMP:
		return 1
	}

	return 0
}

@(private = "file")
move_cursor :: proc(game_state: ^GameState, dir: Coord) {
	dashboard := &game_state.gameplay.dashboard

	column := dashboard.cursor_pos.x
	row := dashboard.cursor_pos.y

	// Vertical movement
	if dir.y != 0 {
		row = math.min(math.max(0, row + dir.y), get_row_count_in_column(game_state, column) - 1)
	}

	// Horizontal movement
	if dir.x != 0 {
		column = math.min(math.max(0, column + dir.x), 1)
		row = clamp(row, 0, get_row_count_in_column(game_state, column) - 1)
	}

	if column == 0 {
		switch row {
		case 0:
			dashboard.selected_field = .TRACKER
		case 1:
			dashboard.selected_field = .LAMP
		}
	}

	dashboard.cursor_pos.x = column
	dashboard.cursor_pos.y = row
}

@(private = "file")
on_cursor_press :: proc(game_state: ^GameState) {
	dashboard := &game_state.gameplay.dashboard
	tracker := &game_state.gameplay.tracker

	if dashboard.cursor_pos.x == 0 {
		// TODO: Category switching
	} else {
		switch dashboard.selected_field {
		case .TRACKER:
			new := tracker.elements[dashboard.cursor_pos.y].structure

			if old, ok := tracker.tracking_structure.?; ok && old == new {
				tracker.tracking_structure = nil
			} else {
				tracker.tracking_structure = new
			}
		case .LAMP:
			game_state.gameplay.is_lamp_on = !game_state.gameplay.is_lamp_on
		}
	}
}

@(private = "file")
draw_dashboard_header :: proc(game_state: ^GameState, origin: Coord, draw: bool) -> Dimensions {
	char, distance, ok := get_tracker_character(game_state)
	if !ok {
		return {0, 0}
	}

	text := fmt.tprintf("DEPOT: %2d%c", distance, char)
	if draw {
		render_glyph_string(game_state, origin, text, rl.WHITE)
	}
	return {utf8.rune_count_in_string(text), 1}
}

@(private = "file")
draw_dashboard_bag :: proc(game_state: ^GameState, origin: Coord, draw: bool) -> Dimensions {
	gameplay := &game_state.gameplay

	buf: [128]byte
	b := strings.builder_from_bytes(buf[:])
	strings.write_string(&b, "BAG:")
	for i in 0 ..< get_inventory_capacity(game_state) {
		strings.write_string(&b, " [")
		if i < len(gameplay.inventory) {
			strings.write_string(&b, get_item_display_name(gameplay.inventory[i]))
		}
		strings.write_byte(&b, ']')
	}

	label := strings.to_string(b)
	if draw {
		render_glyph_string(game_state, origin, label, rl.WHITE)
	}
	return {utf8.rune_count_in_string(label), 1}
}

@(private = "file")
draw_dashboard_tasks :: proc(game_state: ^GameState, origin: Coord, draw: bool) -> Dimensions {
	if draw {
		render_glyph_string(game_state, {origin.x, origin.y}, "Tasks:", rl.WHITE)
	}

	max_line_width := 0

	i := 0
	for task in Task {
		if !(task in game_state.gameplay.active_tasks) {
			continue
		}

		task_definition := get_task_definition(task)
		if draw {
			render_glyph_string(
				game_state,
				{origin.x + 7, origin.y + i},
				task_definition.label,
				rl.WHITE,
			)
		}

		if count := 7 + utf8.rune_count_in_string(task_definition.label); count > max_line_width {
			max_line_width = count
		}

		i += 1
	}

	return {max_line_width, i if i > 0 else 1}
}

@(private = "file")
draw_dashboard_contents :: proc(game_state: ^GameState, origin: Coord, draw: bool) -> Dimensions {
	y := origin.y
	max_width := 0

	header := draw_dashboard_header(game_state, {origin.x, y}, draw)
	y += header.height
	max_width = max(max_width, header.width)

	bag := draw_dashboard_bag(game_state, {origin.x, y}, draw)
	y += bag.height
	max_width = max(max_width, bag.width)

	tasks := draw_dashboard_tasks(game_state, {origin.x, y}, draw)
	y += tasks.height
	max_width = max(max_width, tasks.width)

	return {max_width, y - origin.y}
}

draw_dashboard :: proc(game_state: ^GameState) {
	size := draw_dashboard_contents(game_state, {0, 0}, false)

	border_width := max(31, size.width + 4)
	border_height := size.height
	origin: Coord = {2, game_state.rows - border_height - 3}

	// Main dashboard idk
	render_border(game_state, origin, border_width, border_height)
	draw_dashboard_contents(game_state, {origin.x + 2, origin.y + 1}, true)

	// Dashboard expansion
	if game_state.gameplay.dashboard.is_expanded {
		draw_dashboard_expansion(game_state, origin, border_width)
	}

	// Money
	render_glyph_string(
		game_state,
		{origin.x + border_width - 7, origin.y + 1},
		fmt.tprintf("%4d$", game_state.gameplay.money),
		rl.WHITE,
	)

	if game_state.gameplay.dashboard.is_expanded {
		render_glyph_string(
			game_state,
			{origin.x + (border_width - 20) / 2, origin.y + size.height + 2},
			"[↑←↓→] [TAB] [ENTER]",
			rl.GRAY,
			TRANSPARENT_COLOR,
		)
	} else {
		render_glyph_string(
			game_state,
			{origin.x + (border_width - 5) / 2, origin.y + size.height + 2},
			"[TAB]",
			rl.GRAY,
			TRANSPARENT_COLOR,
		)
	}
}

update_dashboard :: proc(game_state: ^GameState) {
	dashboard := &game_state.gameplay.dashboard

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

	if rl.IsKeyPressed(.TAB) {
		dashboard.is_expanded = !dashboard.is_expanded
	}
}
