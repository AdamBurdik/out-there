package game

import "core:fmt"
import random "core:math/rand"
import "core:strconv"
import "core:strings"
import "core:unicode/utf8"
import rl "vendor:raylib"

DEPOT_UI_WIDTH :: 64
DEPOT_UI_HEIGHT :: 21
DEPOT_MAX_DIALOG_WIDTH :: DEPOT_UI_WIDTH - 6

DepotState :: struct {
	dialog:     Dialog,
	last_event: DepotLineEvent,
	last_index: int,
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

load_depot_scene :: proc(game_state: ^GameState) {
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
	}
}

draw_depot_upgrades :: proc(game_state: ^GameState, origin: Coord) {

}

draw_depot_deliveries :: proc(game_state: ^GameState, origin: Coord) {

}

draw_depot_delivery_info :: proc(game_state: ^GameState, origin: Coord) {

}

draw_depot_scene :: proc(game_state: ^GameState) {
	center_x := game_state.columns / 2
	center_y := game_state.rows / 2

	origin := Coord{center_x - DEPOT_UI_WIDTH / 2, center_y - DEPOT_UI_HEIGHT / 2}

	render_border(game_state, origin, DEPOT_UI_WIDTH, DEPOT_UI_HEIGHT)
	draw_depot_dialog(game_state, {origin.x + 3, origin.y + 1})
	draw_depot_bag(game_state, {origin.x + 3, origin.y + 5})
}

update_depot_scene :: proc(game_state: ^GameState) {
	update_dialog(game_state, &game_state.depot.dialog)
}
