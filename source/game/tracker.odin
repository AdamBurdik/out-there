package game

import "core:log"
import "core:math"

TRACKER_CHARACTERS := []rune{'→', '↗', '↑', '↖', '←', '↙', '↓', '↘'}

Tracker :: struct {
	tracking_structure: Maybe(StructureType),
	elements:           [dynamic]TrackerField,
}

TrackerField :: struct {
	structure:  StructureType,
	is_unknown: bool, // Replaces the name in UI with ???. for more dramatic effect
	coord:      Coord,
}

get_angle_and_distance_from_structure :: proc(
	game_state: ^GameState,
	origin: Coord,
	structure_type: StructureType,
) -> (
	angle: f64,
	distance: f32,
	ok: bool,
) {
	x1 := origin.x
	y1 := origin.y

	for structure in game_state.gameplay.structures {
		if structure.type != structure_type do continue

		x2 := structure.pos.x
		y2 := structure.pos.y

		dx := f64(x2 - x1)
		dy := f64(y2 - y1)

		deg := math.to_degrees(math.atan2(-dy, dx))
		if deg < 0 {
			deg += 360
		}

		distance := cell_dist_to_rect(origin, structure.pos, structure.size)

		return deg, distance, true
	}

	return
}

get_tracker_character :: proc(game_state: ^GameState) -> (char: rune, distance: int, ok: bool) {
	tracking_structure := game_state.gameplay.tracking_structure
	structure_type, exist := tracking_structure.?
	if !exist {
		return
	}

	angle, dist, found := get_angle_and_distance_from_structure(
		game_state,
		game_state.gameplay.player_pos,
		structure_type,
	)
	if !found {
		return
	}

	idx := int(math.round(angle / 45)) % len(TRACKER_CHARACTERS)
	return TRACKER_CHARACTERS[idx], int(dist), true
}

track_structure :: proc(game_state: ^GameState, structure_type: StructureType) {
	game_state.gameplay.tracking_structure = structure_type
}

add_structure_to_tracker_element :: proc(
	game_state: ^GameState,
	structure: StructureType,
	coord: Coord,
	unknown := false,
) {
	append(&game_state.gameplay.elements, {structure, unknown, coord})
}
