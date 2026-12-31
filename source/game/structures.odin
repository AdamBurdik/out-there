package game

import "core:unicode/utf8"
import rl "vendor:raylib"

ENTER_MINIMUM_DISTANCE :: 20
DEPOT_POSITION :: Coord{-30, 5}

StructureType :: enum {
	DEPOT,
}

Structure :: struct {
	pos:            Coord,
	type:           StructureType,
	size:           Dimensions,
	is_highlighted: bool,
}

StructureDefinitionHighlight :: struct {
	row:   int,
	start: int,
	end:   int,
}

StructureDefinition :: struct {
	layout:    []string,
	highlight: StructureDefinitionHighlight,
	label:     string,
}

STRUCTURE_DEFINITIONS := [StructureType]StructureDefinition {
	.DEPOT = {
		layout = {
			"┌───────────┐",
			"│   DEPOT   │",
			"└───────────┘",
			"    enter    ",
		},
		highlight = {3, 4, 8},
		label = "Depot",
	},
}

get_structure_label :: proc(structure_type: StructureType) -> string {
	return STRUCTURE_DEFINITIONS[structure_type].label
}

place_structure :: proc(game_state: ^GameState, origin: Coord, type: StructureType) {
	definition := STRUCTURE_DEFINITIONS[type]
	hl := definition.highlight
	new_origin := get_structure_top_left(origin, definition)

	for row, y in definition.layout {
		x := 0
		for glyph in row {
			pos := Coord{new_origin.x + x, new_origin.y + y}
			is_highlight_cell := y == hl.row && x >= hl.start && x <= hl.end

			game_state.gameplay.fixed_cells[pos] = {
				char       = glyph,
				coord      = pos,
				foreground = is_highlight_cell ? rl.ORANGE : rl.WHITE,
				background = BACKGROUND_COLOR,
				blocks     = glyph != ' ',
			}
			x += 1
		}
	}

	append(
		&game_state.gameplay.structures,
		Structure {
			origin,
			type,
			{utf8.rune_count_in_string(definition.layout[0]), len(definition.layout)},
			false,
		},
	)
}

get_structure_top_left :: proc(origin: Coord, definition: StructureDefinition) -> Coord {
	structure_width := utf8.rune_count_in_string(definition.layout[0])
	structure_height := len(definition.layout)
	return {origin.x - structure_width / 2, origin.y - structure_height / 2}
}

set_structure_highlight :: proc(game_state: ^GameState, structure: Structure, highlighted: bool) {
	definition := STRUCTURE_DEFINITIONS[structure.type]
	top_left := get_structure_top_left(structure.pos, definition)
	hl := definition.highlight

	fg := highlighted ? BACKGROUND_COLOR : rl.ORANGE
	bg := highlighted ? rl.ORANGE : BACKGROUND_COLOR

	for x in hl.start ..= hl.end {
		pos := Coord{top_left.x + x, top_left.y + hl.row}
		if cell, ok := &game_state.gameplay.fixed_cells[pos]; ok {
			cell.foreground = fg
			cell.background = bg
		}
	}
}

check_structures :: proc(game_state: ^GameState) {
	player_pos := game_state.gameplay.player_pos

	for &structure in game_state.gameplay.structures {
		in_range :=
			distance_squared(structure.pos, player_pos) <=
			ENTER_MINIMUM_DISTANCE * ENTER_MINIMUM_DISTANCE

		if in_range && !structure.is_highlighted {
			set_structure_highlight(game_state, structure, true)
			structure.is_highlighted = true

			if has_tip(game_state, .CHANGE_DIRECTION) {
				show_tip(game_state, .ENTER_STRUCTURE)
			}

		} else if !in_range && structure.is_highlighted {
			set_structure_highlight(game_state, structure, false)
			structure.is_highlighted = false
		}
	}
}

get_highlighted_structure :: proc(game_state: ^GameState) -> (found: bool, structure: ^Structure) {
	for &structure in game_state.gameplay.structures {
		if structure.is_highlighted {
			return true, &structure
		}
	}
	return false, {}
}
