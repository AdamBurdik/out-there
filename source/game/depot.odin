package game

import "core:fmt"
import "core:log"
import random "core:math/rand"
import "core:unicode/utf8"
import rl "vendor:raylib"

DEPOT_UI_WIDTH :: 64
DEPOT_UI_HEIGHT :: 15
DEPOT_MAX_DIALOG_WIDTH :: DEPOT_UI_WIDTH - 6

DepotState :: struct {
	unlocked:              bool,
	repair_unlocked:       bool,
	delivery_unlocked:     bool,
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
		"you again?",
		"BOO! - i hope i got you",
	},
	.SELL            = {
		"i would appreciate something more valuable.",
		"this again?",
		"I NEEDED THAT!",
	},
	.SELL_ALL        = {
		"thats all?",
		"nice founds.",
		"all garbage.",
		"next time get better things.",
	},
	.BUY             = {"good choice.", "as you wish.", "do you really want that?", "you should reconsider..."},
	.CANT_AFFORD     = {"come once you got money.", "not today.", "this is no charity."},
	.DELIVERY_ACCEPT = {""},
	.DELIVERY_ACTIVE = {""},
	.BAG_FULL        = {""},
}

@(private = "file")
CURSOR_SLOTS := [][]Coord {
	{
		// Bag
		{0, 0},
		{0, 1},
		{0, 2},
		{0, 3},
		{0, 4},
		{0, 5}, // Sell all
		// Upgrades
		{0, 8},
		{0, 9},
		{0, 10},
		// Leave
		{0, 12},
	},
	{
		// Deliveries
		{1, 0},
		{1, 1},
		{1, 2},
		{1, 3},
		{1, 4},
		{1, 5},
	},
}

load_depot_scene :: proc(game_state: ^GameState) {
	clear_dialog_queue(&game_state.depot.dialog)
	game_state.depot.cursor_slot_column = 0
	game_state.depot.cursor_slot_row_index = 9
	if !has_seen_dialog(&game_state.depot.dialog, .FIRST_DEPOT_VISIT) {
		add_dialog_to_queue(&game_state.depot.dialog, .FIRST_DEPOT_VISIT, DEPOT_MAX_DIALOG_WIDTH)
	} else {
		if !game_state.depot.unlocked {
			if get_inventory_item_amount(game_state) < 3 {
				add_dialog_to_queue(&game_state.depot.dialog, .DEPOT_EARLY_RETURN)
			} else {
				add_dialog_to_queue(&game_state.depot.dialog, .DEPOT_FIRST_TURN_IN)
			}
			return
		}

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

	clear_dialog_queue(&depot.dialog)
	add_dialog_to_queue_raw(&depot.dialog, .DEPOT_GENERIC, {{"???", pool[idx]}})
}

@(private="file")
move_cursor :: proc(game_state: ^GameState, dir: Coord) {
	depot := &game_state.depot

	column := depot.cursor_slot_column
	row := depot.cursor_slot_row_index

	// Vertical movement
	if dir.y != 0 {
		col_len := len(CURSOR_SLOTS[column])
		for test_row := row + dir.y; test_row >= 0 && test_row < col_len; test_row += dir.y {
			if can_cursor_move_on(game_state, test_row, column) {
				row = test_row
				break
			}
		}
	}

	// Horizontal movement
	if dir.x != 0 {
		for test_col := column + dir.x;
		    test_col >= 0 && test_col < len(CURSOR_SLOTS);
		    test_col += dir.x {
			col_len := len(CURSOR_SLOTS[test_col])
			if col_len == 0 {
				continue
			}

			start_row := clamp(row, 0, col_len - 1)
			if found_row, ok := find_nearest_valid_row(game_state, test_col, start_row); ok {
				column = test_col
				row = found_row
				break
			}
		}
	}

	depot.cursor_slot_column = column
	depot.cursor_slot_row_index = row
}

@(private="file")
find_nearest_valid_row :: proc(
	game_state: ^GameState,
	column: int,
	start_row: int,
) -> (
	int,
	bool,
) {
	col_len := len(CURSOR_SLOTS[column])
	if can_cursor_move_on(game_state, start_row, column) {
		return start_row, true
	}

	for offset := 1; start_row - offset >= 0 || start_row + offset < col_len; offset += 1 {
		up := start_row - offset
		if up >= 0 && can_cursor_move_on(game_state, up, column) {
			return up, true
		}

		down := start_row + offset
		if down < col_len && can_cursor_move_on(game_state, down, column) {
			return down, true
		}
	}

	return 0, false
}

@(private="file")
can_cursor_move_on :: proc(game_state: ^GameState, row: int, column: int) -> bool {
	log.debugf("row: %d column: %d", row, column)
	if column == 0 {
		// Bag
		if row >= 0 && row <= 4 {
			return game_state.gameplay.inventory[row] != .NONE
		}

		// Sell all
		if row == 5 {
			return true
		}

		if row >= 6 && row <= 8 {
			upgrade_type := UpgradeType(row - 6)
			upgrade := get_upgrade(game_state, upgrade_type)
			if upgrade == nil {
				return false
			}

			upgrade_definition := get_upgrade_definition(upgrade_type)

			return upgrade.level < upgrade_definition.max_level
		}

		// Leave
		if row == 9 {
			return true
		}
	}

	return false
}

attempt_sell_item :: proc(game_state: ^GameState, slot: int) -> bool {
	item_type := game_state.gameplay.inventory[slot]
	if item_type == .NONE {
		return false
	}

	price := get_item_sell_price(item_type)
	game_state.gameplay.inventory[slot] = .NONE
	add_money(game_state, price)
	return true
}

attempt_buy_upgrade :: proc(game_state: ^GameState, slot: int) -> bool {
	upgrade_type: UpgradeType

	switch slot {
	case 0:
		// Bag
		upgrade_type = .BAG
	case 1:
		// Light
		upgrade_type = .LIGHT
	case:
		return false
	}

	upgrade := get_upgrade(game_state, upgrade_type)
	if upgrade == nil {
		// TODO: idk
	}

	upgrade_definition := get_upgrade_definition(upgrade_type)

	if upgrade.level >= upgrade_definition.max_level {
		// Already max level
		return false
	}

	if game_state.gameplay.money < upgrade_definition.price {
		// Not enough money :(
		return false
	}
	// TODO: Do some scaling of price based on level
	game_state.gameplay.money -= upgrade_definition.price
	upgrade.level += 1

	return true
}

on_cursor_press :: proc(game_state: ^GameState) {
	row := game_state.depot.cursor_slot_row_index
	column := game_state.depot.cursor_slot_column

	if column == 0 {
		switch row {
		case 0, 1, 2, 3, 4:
			// Sell item
			if attempt_sell_item(game_state, row) do depot_say(game_state, .SELL)
		case 5:
			// Sell all
			success := false
			for slot := 0; slot < len(game_state.gameplay.inventory); slot += 1 {
				if attempt_sell_item(game_state, slot) {
					success = true
				}
			}
			if success do depot_say(game_state, .SELL_ALL)
		case 6, 7, 8:
			// Upgrade
			if attempt_buy_upgrade(game_state, row - 6) {
				depot_say(game_state, .BUY)
			} else {
				depot_say(game_state, .CANT_AFFORD)
			}
		case 9:
			// Leave
			switch_scene(game_state, .GAMEPLAY)
		}

	} else {

	}
}

draw_depot_dialog :: proc(game_state: ^GameState, origin: Coord) {
	dialog := &game_state.depot.dialog

	current_instance, ok := dialog.current_instance.?
	if !ok {
		return
	}

	render_border(game_state, origin, DEPOT_UI_WIDTH, 3)

	current_page := current_instance.pages[current_instance.current_page_index]
	name_length := utf8.rune_count_in_string(current_page.name)


	render_glyph(game_state, origin.x + 2, origin.y + 1, '[', rl.WHITE)
	render_glyph_string(game_state, {origin.x + 4, origin.y + 1}, current_page.name, rl.WHITE)
	render_glyph(game_state, origin.x + 5 + name_length, origin.y + 1, ']', rl.WHITE)

	char_count := 0
	outer: for line, i in current_page.lines {
		for glyph, col in line {
			if char_count >= dialog.char_counter {
				break outer
			}
			render_glyph(game_state, origin.x + col + 2, origin.y + 2 + i, glyph, rl.WHITE)
			if glyph != ' ' {
				char_count += 1
			}
		}
	}
}

draw_depot_bag :: proc(game_state: ^GameState, origin: Coord) {
	inventory_capacity := get_inventory_capacity(game_state)
	inventory_length := len(game_state.gameplay.inventory)

	bag_header := fmt.tprintf(
		"BAG (%d/%d)",
		get_inventory_item_amount(game_state),
		inventory_capacity,
	)
	render_glyph_string(game_state, origin, bag_header, rl.WHITE)

	for slot := 0; slot < inventory_length; slot += 1 {
		item_type := game_state.gameplay.inventory[slot]

		if slot >= inventory_capacity {
			continue
		}
		if item_type == .NONE {
			render_glyph(game_state, origin.x + 2, origin.y + 1 + slot, '-', rl.WHITE)
			continue
		}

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
		{origin.x + 2, origin.y + 1 + inventory_length},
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
		upgrade := get_upgrade(game_state, upgrade_type)
		if upgrade == nil {
			give_upgrade(game_state, {upgrade_type, 1})
			upgrade = get_upgrade(game_state, upgrade_type)
		}
		definition := get_upgrade_definition(upgrade_type)

		label: string
		if upgrade.level >= definition.max_level {
			// Max level
			label = fmt.tprintf("%-22s MAX", definition.display_name)
		} else {
			label = fmt.tprintf(
				"%-9s %2d -> %-2d %6d$",
				definition.display_name,
				upgrade.level,
				upgrade.level + 1,
				definition.price,
			)
		}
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
	rl.ClearBackground(BACKGROUND_COLOR)

	center_x := game_state.columns / 2
	center_y := game_state.rows / 2

	origin := Coord{center_x - DEPOT_UI_WIDTH / 2, center_y - DEPOT_UI_HEIGHT / 2 + 4}
	draw_depot_dialog(
		game_state,
		{origin.x, origin.y - 5 + (10 if !game_state.depot.unlocked else 0)},
	)

	if game_state.depot.unlocked {
		render_border(game_state, origin, DEPOT_UI_WIDTH, DEPOT_UI_HEIGHT)
		draw_depot_bag(game_state, {origin.x + 3, origin.y + 1})
		draw_depot_upgrades(game_state, {origin.x + 3, origin.y + 9})
		if game_state.depot.delivery_unlocked {
			draw_depot_deliveries(game_state, {origin.x + 3 + 31, origin.y + 1})
		}
		if game_state.depot.delivery_unlocked {
			// TODO: draw_depot_suit
		}
		render_glyph_string(game_state, {origin.x + 5, origin.y + 14}, "leave", rl.WHITE)

		draw_depot_cursor(game_state, {origin.x + 3, origin.y + 2})

		render_glyph_string(
			game_state,
			{origin.x + DEPOT_UI_WIDTH - 9, origin.y + 1},
			fmt.tprintf("%6d$", game_state.gameplay.money),
			rl.WHITE,
		)
	}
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
