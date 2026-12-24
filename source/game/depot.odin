package game

import "core:fmt"
import "core:strconv"
import "core:strings"
import rl "vendor:raylib"

DEPOT_UI_WIDTH :: 64
DEPOT_UI_HEIGHT :: 21

DepotState :: struct {
	input_buffer:   strings.Builder,
	input_feedback: strings.Builder,
}

load_depot_scene :: proc(game_state: ^GameState) {
	strings.builder_reset(&game_state.depot.input_feedback)
}

draw_depot_messages :: proc(game_state: ^GameState, coord: Coord) -> int {
	render_glyph_string(game_state, coord, "[ ??? ]", rl.WHITE)
	render_glyph_string(game_state, {coord.x, coord.y + 1}, "\"Lorem Ipsum\"", rl.WHITE)

	draw_separator(game_state, {coord.x, coord.y + 3})

	return 2
}

draw_depot_inventory :: proc(game_state: ^GameState, coord: Coord) -> int {
	render_glyph_string(
		game_state,
		coord,
		fmt.tprintf(
			"BAG (%d/%d)",
			len(game_state.gameplay.inventory),
			get_inventory_capacity(game_state),
		),
		rl.WHITE,
	)
	render_glyph_string(
		game_state,
		{coord.x + DEPOT_UI_WIDTH - 6 - 5, coord.y},
		fmt.tprintf("%4d$", game_state.gameplay.money),
		rl.WHITE,
	)


	for item_type, i in game_state.gameplay.inventory {
		display_name := get_item_display_name(item_type)
		render_glyph(game_state, coord.x, coord.y + 1 + i, '•', rl.WHITE)
		render_glyph_string(
			game_state,
			{coord.x + 2, coord.y + 1 + i},
			fmt.tprintf("%s", display_name),
			rl.WHITE,
		)

		// Price
		price := get_item_sell_price(item_type)
		render_glyph_string(
			game_state,
			{coord.x + 12, coord.y + 1 + i},
			fmt.tprintf("%d$", price),
			rl.WHITE,
		)
	}

	draw_separator(game_state, {coord.x, coord.y + 2 + len(game_state.gameplay.inventory)})

	return 1 + len(game_state.gameplay.inventory)
}

draw_depot_upgrades :: proc(game_state: ^GameState, coord: Coord) -> int {
	render_glyph_string(game_state, coord, "UPGRADES", rl.WHITE)

	depot_upgrades: bit_set[UpgradeType] = {.BAG}

	for upgrade_type in depot_upgrades {
		definition := get_upgrade_definition(upgrade_type)
		upgrade, exist := get_upgrade(game_state, upgrade_type)
		if !exist {
			give_upgrade(game_state, {upgrade_type, 1})
			upgrade = &game_state.gameplay.upgrades[upgrade_type]
		}
		current_level := upgrade.level
		is_max_level := current_level >= definition.max_level

		line: string
		if !is_max_level {
			line = fmt.tprintf(
				"• %-9s %d -> %d %38d$",
				definition.display_name,
				current_level,
				current_level + 1,
				definition.price,
			)
		} else {
			line = fmt.tprintf("• %-12s MAX", definition.display_name)
		}

		render_glyph_string(game_state, {coord.x, coord.y + 1}, line, rl.WHITE)
	}

	draw_separator(game_state, {coord.x, coord.y + 3})
	return 2
}

draw_depot_commands :: proc(game_state: ^GameState, coord: Coord) -> int {

	offset := 0
	if strings.builder_len(game_state.depot.input_feedback) > 0 {
		offset += 1
		render_glyph_string(
			game_state,
			{coord.x, coord.y},
			strings.to_string(game_state.depot.input_feedback),
			rl.WHITE,
		)
	}

	render_glyph_string(game_state, {coord.x, coord.y + offset}, ">", rl.WHITE)
	render_glyph_string(
		game_state,
		{coord.x + 2, coord.y + offset},
		strings.to_string(game_state.depot.input_buffer),
		rl.WHITE,
	)

	return 1 + offset
}

draw_separator :: proc(game_state: ^GameState, coord: Coord) {
	render_glyph(game_state, coord.x, coord.y, '─', rl.WHITE, repeat = DEPOT_UI_WIDTH - 6)
}

draw_depot_scene :: proc(game_state: ^GameState) {
	center_x := game_state.columns / 2
	center_y := game_state.rows / 2

	origin := Coord{center_x - DEPOT_UI_WIDTH / 2, center_y - DEPOT_UI_HEIGHT / 2}

	render_border(game_state, origin, DEPOT_UI_WIDTH, DEPOT_UI_HEIGHT)

	offset := 2

	offset += draw_depot_messages(game_state, {origin.x + 3, origin.y + offset})
	offset += 3
	offset += draw_depot_inventory(game_state, {origin.x + 3, origin.y + offset})
	offset += 3
	offset += draw_depot_upgrades(game_state, {origin.x + 3, origin.y + offset})
	offset += 3
	offset += draw_depot_commands(game_state, {origin.x + 3, origin.y + offset})
}

clear_input_feedback :: proc(game_state: ^GameState) {
	strings.builder_reset(&game_state.depot.input_feedback)
}

sell_item_at_index :: proc(game_state: ^GameState, i: int) -> (ItemType, int) {
	item := game_state.gameplay.inventory[i]
	if item == .NONE {
		return item, 0
	}

	price := get_item_sell_price(item)
	ordered_remove(&game_state.gameplay.inventory, i)
	add_money(game_state, price)
	return item, price
}

sell_all_items :: proc(game_state: ^GameState) -> (int, int) {
	amount := 0
	sum := 0

	for item in game_state.gameplay.inventory {
		if item == .NONE do continue

		price := get_item_sell_price(item)
		add_money(game_state, price)
		amount += 1
		sum += price
	}
	clear(&game_state.gameplay.inventory)
	return amount, sum
}

execute_command :: proc(game_state: ^GameState) {
	command := strings.to_string(game_state.depot.input_buffer)

	split: []string = strings.split(command, " ", context.temp_allocator)
	if len(split) < 1 {
		return
	}

	root := split[0]
	switch root {
	case "exit":
		switch_scene(game_state, .GAMEPLAY)
	case "sell":
		if len(split) < 2 {
			clear_input_feedback(game_state)
			fmt.sbprintf(&game_state.depot.input_feedback, "Missing arguments")
			break
		}
		clear_input_feedback(game_state)

		arg := split[1]
		if arg == "all" {
			amount, sum := sell_all_items(game_state)
			fmt.sbprintf(&game_state.depot.input_feedback, "Sold %d items for %d$", amount, sum)
		} else {
			index, ok := strconv.parse_int(arg, 10)
			if !ok {
				fmt.sbprintf(&game_state.depot.input_feedback, "Invalid index: %s", arg)
				break
			}
			if index >= len(game_state.gameplay.inventory) {
				fmt.sbprintf(&game_state.depot.input_feedback, "No item to sold at %d", index)
				break
			}

			item_sold, price := sell_item_at_index(game_state, index)
			if item_sold == .NONE {
				fmt.sbprintf(&game_state.depot.input_feedback, "No item to sold at %d", index)
			} else {
				fmt.sbprintf(
					&game_state.depot.input_feedback,
					"Sold %v for %d$",
					get_item_display_name(item_sold),
					price,
				)
			}
		}
	case "buy":
		clear_input_feedback(game_state)
		if len(split) < 2 {
			fmt.sbprintf(&game_state.depot.input_feedback, "Missing arguments")
			break
		}

		arg := split[1]
		switch arg {
		case "bag":
			upgrade, exist := get_upgrade(game_state, .BAG)
			if !exist {
				give_upgrade(game_state, {.BAG, 1})
				upgrade = &game_state.gameplay.upgrades[.BAG]
			}
			definition := get_upgrade_definition(.BAG)

			if upgrade.level >= definition.max_level {
				fmt.sbprintf(&game_state.depot.input_feedback, "Upgrade already at max level")
				break
			}

			if game_state.gameplay.money < definition.price {
				fmt.sbprintf(&game_state.depot.input_feedback, "Insufficient funds")
				break
			}

			take_money(game_state, definition.price)

			upgrade.level += 1
			fmt.sbprintf(
				&game_state.depot.input_feedback,
				"Upgrade %s upgraded to level %d",
				definition.display_name,
				upgrade.level,
			)
		}
	case:
		clear_input_feedback(game_state)
		fmt.sbprintf(&game_state.depot.input_feedback, "Unknown command: %s", command)
	}


	strings.builder_reset(&game_state.depot.input_buffer)
}

update_depot_scene :: proc(game_state: ^GameState) {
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

		rl.PlaySound(click_sound_effect)
		strings.write_rune(&game_state.depot.input_buffer, r)
	}

	if rl.IsKeyPressed(.BACKSPACE) && strings.builder_len(game_state.depot.input_buffer) > 0 {
		rl.PlaySound(click_sound_effect)
		strings.pop_rune(&game_state.depot.input_buffer)
	}

	if rl.IsKeyPressed(.ENTER) && strings.builder_len(game_state.depot.input_buffer) > 0 {
		rl.PlaySound(click_sound_effect)
		execute_command(game_state)
	}
}
