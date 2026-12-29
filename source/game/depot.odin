package game

import "core:fmt"
import random "core:math/rand"
import "core:unicode/utf8"
import rl "vendor:raylib"

DEPOT_UI_WIDTH :: 64
DEPOT_UI_HEIGHT :: 16
DEPOT_MAX_DIALOG_WIDTH :: DEPOT_UI_WIDTH - 6

DepotState :: struct {
	dialog:                Dialog,
	last_event:            DepotLineEvent,
	last_index:            int,
	cursor_slot_column:    int,
	cursor_slot_row_index: int,
}

DepotLineEvent :: enum {
	ENTER,
	SELL,
	SELL_ALL,
	BUY,
	CANT_AFFORD,
	DELIVERY_ACCEPT,
	DELIVERY_ACTIVE,
	BAG_FULL,
}

DEPOT_LINES := [DepotLineEvent][]string {
	.ENTER           = {
		"still breathing. good.",
		"air is kinda thick today.",
		"show me what you found.",
	},
	.SELL            = {},
	.SELL_ALL        = {},
	.BUY             = {},
	.CANT_AFFORD     = {},
	.DELIVERY_ACCEPT = {},
	.DELIVERY_ACTIVE = {},
	.BAG_FULL        = {},
}

CURSOR_SLOTS := [][]Coord {
	{
		// Bag
		{0, 0},
		{0, 1},
		{0, 2},
		{0, 3}, // Sell all
		// Upgrades
		{0, 6},
		{0, 7},
		{0, 8},
		// Leave
		{0, 10},
	},
	{
		// Deliveries
		{1, 0},
		{1, 1},
		{1, 2},
		{1, 3},
	},
}

load_depot_scene :: proc(game_state: ^GameState) {
	game_state.depot.cursor_slot_column = 0
	game_state.depot.cursor_slot_row_index = 7
	if !has_seen_dialog(&game_state.depot.dialog, .FIRST_DEPOT_VISIT) {
		add_dialog_to_queue(&game_state.depot.dialog, .FIRST_DEPOT_VISIT, DEPOT_MAX_DIALOG_WIDTH)
	} else {
		depot_say(game_state, .ENTER)
	}
}

depot_say :: proc(game_state: ^GameState, event: DepotLineEvent) {
	depot := &game_state.depot

	pool := DEPOT_LINES[event]

	idx := random.int_max(len(pool))
	if len(pool) > 1 && event == depot.last_event && idx == depot.last_index {
		idx = (idx + 1) % len(pool)
	}
	depot.last_event = event
	depot.last_index = idx

	add_dialog_to_queue_raw(&depot.dialog, .DEPOT_GENERIC, {{"???", pool[idx]}})
}

move_cursor :: proc(game_state: ^GameState, dir: Coord) {
	depot := &game_state.depot

	column := depot.cursor_slot_column
	row := depot.cursor_slot_row_index

	// Some really magical shit. It works, its kinda simple
	// but no idea how to explain it, soo maybe dont touch it?

	// Horizontal cursor movement
	if row + dir.y >= 0 {
		column_length := len(CURSOR_SLOTS[column])

		if row + dir.y < column_length {
			// Cursor is in bounds
			depot.cursor_slot_row_index += dir.y
		} else {
			// Cursor is out of bounds
			if dir.y == -1 {
				depot.cursor_slot_row_index = column_length - 2
			}
		}
	}

	// Vertical cursor movement
	if column + dir.x >= 0 &&
	   column + dir.x < len(CURSOR_SLOTS) &&
	   column + dir.x < len(CURSOR_SLOTS[column + dir.x]) {
		depot.cursor_slot_column += dir.x

		new_column_length := len(CURSOR_SLOTS[column + dir.x])
	}
}

on_cursor_press :: proc(game_state: ^GameState) {
	// cursor := game_state.depot.cursor

	// switch cursor {
	// case {0, 10}:
	// 	switch_scene(game_state, .GAMEPLAY)
	// }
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
	bag_header := fmt.tprintf(
		"BAG (%d/%d)",
		len(game_state.gameplay.inventory),
		get_inventory_capacity(game_state),
	)
	render_glyph_string(game_state, origin, bag_header, rl.WHITE)

	inventory_capacity := get_inventory_capacity(game_state)
	for slot := 0; slot < inventory_capacity; slot += 1 {
		if slot >= len(game_state.gameplay.inventory) {
			render_glyph(game_state, origin.x + 2, origin.y + 1 + slot, '-', rl.WHITE)
			continue
		}

		item_type := game_state.gameplay.inventory[slot]

		render_glyph_string(
			game_state,
			{origin.x + 2, origin.y + 1 + slot},
			get_item_display_name(item_type),
			rl.WHITE,
		)

		price := get_item_sell_price(item_type)
		render_glyph_string(
			game_state,
			{origin.x + 23, origin.y + 1 + slot},
			fmt.tprintf("%4d$", price),
			rl.WHITE,
		)
	}
	render_glyph_string(
		game_state,
		{origin.x + 2, origin.y + 1 + inventory_capacity},
		"sell all",
		rl.WHITE,
	)
}

draw_depot_upgrades :: proc(game_state: ^GameState, origin: Coord) {
	render_glyph_string(game_state, origin, "UPGRADES", rl.WHITE)

	for i := 0; i < 3; i += 1 {
		if i >= len(UpgradeType) {
			render_glyph(game_state, origin.x + 2, origin.y + 1 + i, '-', rl.WHITE)
			continue
		}

		upgrade_type := UpgradeType(i)
		upgrade, ok := get_upgrade(game_state, upgrade_type)
		// TODO: Handle when upgrade is not present (when ok is false)
		definition := get_upgrade_definition(upgrade_type)
		// TODO: Show MAX when upgrade is at max level

		label := fmt.tprintf(
			"%-9s %2d -> %-2d %6d$",
			definition.display_name,
			upgrade.level,
			upgrade.level + 1,
			definition.price,
		)
		render_glyph_string(game_state, {origin.x + 2, origin.y + 1 + i}, label, rl.WHITE)
	}
}

draw_depot_deliveries :: proc(game_state: ^GameState, origin: Coord) {
	render_glyph_string(game_state, origin, "DELIVERIES", rl.WHITE)
}

draw_depot_delivery_info :: proc(game_state: ^GameState, origin: Coord) {

}

draw_depot_cursor :: proc(game_state: ^GameState, origin: Coord) {
	depot := &game_state.depot
	column := CURSOR_SLOTS[depot.cursor_slot_column]
	column_length := len(column)
	row := depot.cursor_slot_row_index
	if row >= column_length {
		row = column_length - 1
	}
	slot := column[row]

	render_glyph(game_state, origin.x + slot.x * 31, origin.y + slot.y, '>', rl.WHITE)
}

draw_depot_scene :: proc(game_state: ^GameState) {
	center_x := game_state.columns / 2
	center_y := game_state.rows / 2

	origin := Coord{center_x - DEPOT_UI_WIDTH / 2, center_y - DEPOT_UI_HEIGHT / 2}

	render_border(game_state, origin, DEPOT_UI_WIDTH, DEPOT_UI_HEIGHT)
	draw_depot_dialog(game_state, {origin.x + 3, origin.y + 1})
	draw_depot_bag(game_state, {origin.x + 3, origin.y + 5})
	draw_depot_upgrades(game_state, {origin.x + 3, origin.y + 11})
	draw_depot_deliveries(game_state, {origin.x + 3 + 31, origin.y + 5})

	render_glyph_string(game_state, {origin.x + 5, origin.y + 16}, "leave", rl.WHITE)

	draw_depot_cursor(game_state, {origin.x + 3, origin.y + 6})
}

update_depot_scene :: proc(game_state: ^GameState) {
	update_dialog(game_state, &game_state.depot.dialog)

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
	if rl.IsKeyPressed(.HOME) {
		game_state.depot.cursor_slot_row_index = 0
	}
	if rl.IsKeyPressed(.END) {
		game_state.depot.cursor_slot_row_index =
			len(CURSOR_SLOTS[game_state.depot.cursor_slot_column]) - 1
	}
}
