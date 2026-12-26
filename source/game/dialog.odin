#+feature dynamic-literals

package game

import "base:builtin"
import "core:math"
import random "core:math/rand"
import "core:strings"
import "core:unicode/utf8"
import rl "vendor:raylib"

MAX_CHARACTERS_PER_LINE :: 32
CHARACTER_APPEAR_COOLDOWN :: 0.02

Dialog :: struct {
	is_animation_active: bool,
	char_counter:        int,
	char_counter_t:      f32,
	current:             Maybe(DialogInstance),
	queue:               [dynamic]DialogInstance,
}

DialogInstance :: struct {
	name:       string,
	lines:      [dynamic]string,
	char_count: int,
}

create_dialog_instance :: proc(name: string, text: string) -> DialogInstance {
	instance: DialogInstance = {
		name  = strings.clone(name),
		lines = make([dynamic]string),
	}

	split := strings.split(text, " ", context.temp_allocator)

	line_builder := strings.builder_make(context.temp_allocator)
	line_width := 0

	for word in split {
		word_len := len(word)
		needed := word_len + (1 if line_width > 0 else 0)

		if line_width > 0 && line_width + needed > MAX_CHARACTERS_PER_LINE {
			append(&instance.lines, strings.clone(strings.to_string(line_builder)))
			strings.builder_reset(&line_builder)
			line_width = 0
		}

		if line_width > 0 {
			strings.write_byte(&line_builder, ' ')
			line_width += 1
		}

		strings.write_string(&line_builder, word)
		line_width += word_len

		instance.char_count += word_len
	}

	if line_width > 0 {
		append(&instance.lines, strings.clone(strings.to_string(line_builder)))
	}

	return instance
}

delete_dialog_instance :: proc(dialog_instance: ^DialogInstance) {
	for line in dialog_instance.lines {
		delete(line)
	}
	delete(dialog_instance.lines)
	delete(dialog_instance.name)
}

delete_dialog :: proc(dialog: ^Dialog) {
	if current, ok := dialog.current.?; ok {
		delete_dialog_instance(&current)
		dialog.current = nil
	}
	for &item in dialog.queue {
		delete_dialog_instance(&item)
	}
	delete(dialog.queue)
}

show_dialog_instance :: proc(game_state: ^GameState, dialog_instance: DialogInstance) {
	dialog := &game_state.gameplay.dialog

	if current, ok := dialog.current.?; ok {
		delete_dialog_instance(&current)
	}

	dialog.current = dialog_instance
	dialog.is_animation_active = true
	dialog.char_counter = 0
	dialog.char_counter_t = 0
}

advance_dialog_queue :: proc(game_state: ^GameState) {
	dialog := &game_state.gameplay.dialog
	if current, ok := dialog.current.?; ok {
		delete_dialog_instance(&current)
		dialog.current = nil
	}

	if len(dialog.queue) > 0 {
		show_dialog_instance(game_state, pop(&dialog.queue))
	}
}

add_dialog_to_queue :: proc(game_state: ^GameState, name: string, text: string) {
	dialog := &game_state.gameplay.dialog

	dialog_instance := create_dialog_instance(name, text)

	if len(dialog.queue) < 1 {
		// Skip queue and show it directly
		show_dialog_instance(game_state, dialog_instance)
	} else {
		append(&dialog.queue, dialog_instance)
	}
}

update_dialog :: proc(game_state: ^GameState) {
	dialog := &game_state.gameplay.dialog

	current, ok := dialog.current.?
	if !ok {
		return
	}

	if dialog.is_animation_active {
		if dialog.char_counter >= current.char_count {
			dialog.is_animation_active = false
		}

		if dialog.char_counter_t <= 0 {
			dialog.char_counter += 1
			dialog.char_counter_t = 1

			if dialog.char_counter % 2 == 0 {
				progress := f32(dialog.char_counter) / f32(max(1, current.char_count))
				wave := math.sin(f32(dialog.char_counter) * 0.35) * 0.05
				pitch := (0.95 - progress * 0.15) + wave + random.float32_range(-0.02, 0.02)

				rl.SetSoundVolume(click_sound_effect, 0.25)
				rl.SetSoundPitch(click_sound_effect, pitch)
				rl.PlaySound(click_sound_effect)
			}
		} else {
			dialog.char_counter_t -= game_state.dt / CHARACTER_APPEAR_COOLDOWN
		}
	}

	if rl.IsKeyPressed(.SPACE) {
		if dialog.is_animation_active {
			dialog.is_animation_active = false
			dialog.char_counter = current.char_count
		} else {
			advance_dialog_queue(game_state)
		}
	}
}

draw_dialog :: proc(game_state: ^GameState) {
	dialog := &game_state.gameplay.dialog

	current, ok := dialog.current.?
	if !ok {
		return
	}

	max_line_width := utf8.rune_count_in_string(current.name) + 4
	for line in current.lines {
		count := utf8.rune_count_in_string(line)
		if count > max_line_width {
			max_line_width = count
		}
	}

	box_width := max_line_width + 6

	// Make the box width always odd, so player head is centered nicely
	if box_width % 2 == 0 {
		box_width += 1
	}
	box_height := 1 + len(current.lines)

	center_x := game_state.columns / 2
	center_y := int(f32(game_state.rows) / 1.67)

	origin := Coord{center_x - box_width / 2, center_y - box_height / 2}

	render_border(game_state, origin, box_width, box_height)
	render_glyph(game_state, origin.x + 2, origin.y + 1, '[', rl.WHITE)
	render_glyph_string(game_state, {origin.x + 4, origin.y + 1}, current.name, rl.WHITE)
	render_glyph(game_state, origin.x + 5 + len(current.name), origin.y + 1, ']', rl.WHITE)

	char_count := 0
	outer: for line, i in current.lines {
		for glyph, col in line {
			if char_count > dialog.char_counter {
				break outer
			}
			render_glyph(game_state, origin.x + 2 + col, origin.y + 2 + i, glyph, rl.WHITE)
			if glyph != ' ' {
				char_count += 1
			}
		}
	}

	render_glyph_string(
		game_state,
		{origin.x + (box_width - 7) / 2, origin.y + box_height + 2},
		"[space]",
		rl.GRAY,
	)
}
