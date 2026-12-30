package game

import "core:fmt"
import "core:strings"
import "core:unicode/utf8"
import rl "vendor:raylib"

@(private = "file")
draw_dashboard_header :: proc(game_state: ^GameState, origin: Coord, draw: bool) -> Dimensions {
	char, distance, ok := get_tracker_character(game_state)
	if !ok {
		return {0, 0}
	}

	text := fmt.tprintf("DEPOT: %2d%c          %4d$", distance, char, game_state.gameplay.money)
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

@(private = "file")
draw_dashboard :: proc(game_state: ^GameState) {
	size := draw_dashboard_contents(game_state, {0, 0}, false)

	border_width := max(31, size.width + 4)
	border_height := size.height
	origin: Coord = {2, game_state.rows - border_height - 2}

	// Pass 2: draw border first, then contents
	render_border(game_state, origin, border_width, border_height)
	draw_dashboard_contents(game_state, {origin.x + 2, origin.y + 1}, true)
}

draw_ui_overlay :: proc(game_state: ^GameState) {
	draw_dashboard(game_state)
	if current, ok := game_state.gameplay.dialog.current_instance.?; ok {
		draw_dialog(game_state, &game_state.gameplay.dialog)
	}
	draw_tips(game_state)
	// render_border(game_state, {10, 10}, 20, 20, rl.BLUE, background = rl.RED)
}
