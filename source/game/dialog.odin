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

DialogId :: enum {
	NONE,
	INTRO_DIALOG,
	FIRST_DEPOT_VISIT,
	DEPOT_EARLY_RETURN,
	DEPOT_FIRST_TURN_IN,
	DEPOT_RADIO,
	DEPOT_GENERIC,
}

Dialog :: struct {
	is_animation_active: bool,
	char_counter:        int,
	char_counter_t:      f32,
	current_instance:    Maybe(DialogInstance),
	queue:               [dynamic]DialogInstance,
	seen_dialogs:        bit_set[DialogId],
}

DialogInstance :: struct {
	id:                 DialogId,
	current_page_index: int,
	pages:              []DialogPage,
	box_width:          int,
	box_height:         int,
}

DialogPage :: struct {
	name:            string,
	lines:           []string,
	character_count: int,
}

DialogPageDef :: struct {
	name: string,
	text: string,
}

DIALOG_DEFINITIONS := #partial [DialogId][]DialogPageDef {
	.NONE                = {},
	.INTRO_DIALOG        = {{"???", "..."}, {"???", "are you alive?"}},
	.FIRST_DEPOT_VISIT   = {
		{"???", "woah, I cant believe it... you are actually alive."},
		{"???", "caught your emergency ping. im kinda impressed that my receiver actually works."},
		{"???", "anyway. who are you?"},
		{"???", "you dont remember? what a coincidence..."},
		{
			"???",
			"if you can actually survive out there, be useful and bring me some wires or other garbage you find.",
		},
	},
	.DEPOT_EARLY_RETURN  = {{"???", "thats not three. go back out."}},
	.DEPOT_FIRST_TURN_IN = {
		{"???", "you actually did it. thought you would die or get lost out there."},
		{"???", "know what? bring me more of it and i will pay you."},
	},
	.DEPOT_RADIO         = {
		{"???", "hello? can you hear me?"},
		{"???", "IT WORKED!"},
		{"???", "with that scrap you brought me i got the old transmitter working."},
		{"???", "it has some weird text on it ангстрем-2029."},
		{"???", "i wonder what that is."},
	},
}

has_seen_dialog :: proc(dialog: ^Dialog, id: DialogId) -> bool {
	return id in dialog.seen_dialogs
}

create_dialog_page :: proc(
	page_definition: DialogPageDef,
	max_line_width := MAX_CHARACTERS_PER_LINE,
) -> DialogPage {
	text := page_definition.text
	name := page_definition.name

	lines := make([dynamic]string)
	page: DialogPage = {
		// Clone the name, cause it could be string literal
		name = strings.clone(name),
	}

	// Split the text into mutliple lines at spaces so its not long as fuck
	// Max line length is defined by max_line_width
	split := strings.split(text, " ", context.temp_allocator)

	line_builder := strings.builder_make(context.temp_allocator)
	line_width := 0

	for word in split {
		word_len := len(word)
		needed := word_len + (1 if line_width > 0 else 0)

		if line_width > 0 && line_width + needed > max_line_width {
			append(&lines, strings.clone(strings.to_string(line_builder)))
			strings.builder_reset(&line_builder)
			line_width = 0
		}

		if line_width > 0 {
			strings.write_byte(&line_builder, ' ')
			line_width += 1
		}

		strings.write_string(&line_builder, word)
		line_width += word_len

		page.character_count += word_len
	}

	if line_width > 0 {
		append(&lines, strings.clone(strings.to_string(line_builder)))
	}

	// Create slice from the split lines
	// It could have used same dynamic array, but I feel like its better design
	// to use slice, cause the lines wont ever change again. Soo yeah...
	page.lines = lines[:]

	return page
}

create_dialog_instance :: proc(
	id: DialogId,
	pages: []DialogPageDef,
	max_line_width := MAX_CHARACTERS_PER_LINE,
) -> DialogInstance {
	instance: DialogInstance = {
		id                 = id,
		current_page_index = 0,
		pages              = make([]DialogPage, len(pages)),
	}

	for page_definition, i in pages {
		instance.pages[i] = create_dialog_page(page_definition, max_line_width)
	}

	// Iterate all pages and get length of their lines and names. And find the longest one.
	max_line_width := 0
	max_page_height := 0
	for page in instance.pages {
		if count := utf8.rune_count_in_string(page.name); count > max_line_width {
			max_line_width = count
		}

		for line in page.lines {
			if count := utf8.rune_count_in_string(line); count > max_line_width {
				max_line_width = count
			}
		}

		if len := len(page.lines); len > max_page_height {
			max_page_height = len
		}
	}

	instance.box_width = max_line_width
	instance.box_height = max_page_height

	// Make the box width odd, so its nicely aligned with player head
	if instance.box_width % 2 == 0 {
		instance.box_width += 1
	}

	return instance
}

delete_dialog_instance :: proc(dialog_instance: ^DialogInstance) {
	for page in dialog_instance.pages {
		for line in page.lines {
			delete(line)
		}
		delete(page.lines)

		delete(page.name)
	}
}

delete_dialog :: proc(dialog: ^Dialog) {
	if current, ok := dialog.current_instance.?; ok {
		delete_dialog_instance(&current)
		dialog.current_instance = nil
	}
	for &item in dialog.queue {
		delete_dialog_instance(&item)
	}
	delete(dialog.queue)
}

show_dialog_instance :: proc(dialog: ^Dialog, dialog_instance: DialogInstance) {
	if current, ok := dialog.current_instance.?; ok {
		delete_dialog_instance(&current)
	}

	dialog.current_instance = dialog_instance
	dialog.is_animation_active = true
	dialog.char_counter = 0
	dialog.char_counter_t = 0

	dialog.seen_dialogs += {dialog_instance.id}
}

advance_dialog_queue :: proc(game_state: ^GameState, dialog: ^Dialog) {
	if current_instance, ok := &dialog.current_instance.?; ok {
		if current_instance.current_page_index + 1 < len(current_instance.pages) {
			current_instance.current_page_index += 1
			dialog.char_counter = 0
			dialog.char_counter_t = 0
			dialog.is_animation_active = true
			return
		}

		hide_dialog(game_state, dialog, current_instance)
	}

	if len(dialog.queue) > 0 {
		show_dialog_instance(dialog, pop(&dialog.queue))
	}
}

add_dialog_to_queue_raw :: proc(
	dialog: ^Dialog,
	id: DialogId,
	pages: []DialogPageDef,
	max_line_width := MAX_CHARACTERS_PER_LINE,
) {
	dialog_instance := create_dialog_instance(id, pages, max_line_width)

	if len(dialog.queue) < 1 && dialog.current_instance == nil {
		// Skip queue and show it directly
		show_dialog_instance(dialog, dialog_instance)
	} else {
		append(&dialog.queue, dialog_instance)
	}
}

add_dialog_to_queue_definition :: proc(
	dialog: ^Dialog,
	id: DialogId,
	max_line_width := MAX_CHARACTERS_PER_LINE,
) {
	page_definition := DIALOG_DEFINITIONS[id]
	add_dialog_to_queue_raw(dialog, id, page_definition, max_line_width)
}

add_dialog_to_queue :: proc {
	add_dialog_to_queue_raw,
	add_dialog_to_queue_definition,
}

clear_dialog_queue :: proc(dialog: ^Dialog) {
	clear(&dialog.queue)
	dialog.current_instance = nil
}

hide_dialog :: proc(game_state: ^GameState, dialog: ^Dialog, dialog_instance: ^DialogInstance) {
	id := dialog_instance.id
	delete_dialog_instance(dialog_instance)
	dialog.current_instance = nil

	switch id {
	case .NONE:
	case .INTRO_DIALOG:
		give_task(game_state, .INTO_GET_TO_DEPOT)
		show_tip(game_state, .ANY_KEY_TO_MOVE)
		track_structure(game_state, .DEPOT)
		add_structure_to_tracker_element(game_state, .DEPOT, DEPOT_POSITION)
	case .FIRST_DEPOT_VISIT, .DEPOT_EARLY_RETURN:
		switch_scene(game_state, .GAMEPLAY)
	case .DEPOT_FIRST_TURN_IN:
		clear_inventory(game_state)
		game_state.depot.unlocked = true
	case .DEPOT_GENERIC:
	case .DEPOT_RADIO:
	}
}

update_dialog :: proc(game_state: ^GameState, dialog: ^Dialog) {
	current_instance, ok := dialog.current_instance.?
	if !ok {
		return
	}
	current_page := current_instance.pages[current_instance.current_page_index]

	if dialog.is_animation_active {
		if dialog.char_counter >= current_page.character_count {
			dialog.is_animation_active = false
		} else if dialog.char_counter_t <= 0 {
			dialog.char_counter += 1
			dialog.char_counter_t = 1

			if dialog.char_counter % 2 == 0 {
				progress := f32(dialog.char_counter) / f32(max(1, current_page.character_count))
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
			dialog.char_counter = current_page.character_count
		} else {
			advance_dialog_queue(game_state, dialog)
		}
	}
}

draw_dialog :: proc(game_state: ^GameState, dialog: ^Dialog) {
	current_instance, ok := dialog.current_instance.?
	if !ok {
		return
	}
	current_page := current_instance.pages[current_instance.current_page_index]

	box_width := current_instance.box_width + 4
	box_height := current_instance.box_height + 1

	center_x := game_state.columns / 2
	center_y := int(f32(game_state.rows) / 1.3)

	origin := Coord{center_x - box_width / 2, center_y - box_height / 2}

	render_border(game_state, origin, box_width, box_height)
	render_glyph(game_state, origin.x + 2, origin.y + 1, '[', rl.WHITE)
	render_glyph_string(game_state, {origin.x + 4, origin.y + 1}, current_page.name, rl.WHITE)
	render_glyph(game_state, origin.x + 5 + len(current_page.name), origin.y + 1, ']', rl.WHITE)

	char_count := 0
	outer: for line, i in current_page.lines {
		for glyph, col in line {
			if char_count >= dialog.char_counter {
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
		TRANSPARENT_COLOR,
	)
}
