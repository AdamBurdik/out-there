package game

import "core:math"
import rl "vendor:raylib"

BAND_WIDTH :: f32(5)
BASE_PLAYER_RADIUS :: f64(30)

FOG_FG :: rl.Color{45, 45, 48, 255}
DARKNESS_CHARS := []rune{'▒', '░', ':', '.'}

cell_dist :: proc(a, b: Coord) -> f32 {
	dx := f32(a.x - b.x)
	dy := f32(a.y - b.y) * 2.0
	return math.sqrt(dx * dx + dy * dy)
}

cell_dist_to_rect :: proc(p: Coord, origin: Coord, size: Dimensions) -> f32 {
	clamped := Coord {
		clamp(p.x, origin.x, origin.x + max(0, size.width - 1)),
		clamp(p.y, origin.y, origin.y + max(0, size.height - 1)),
	}
	return cell_dist(p, clamped)
}

hash01 :: proc(x, y: int) -> f32 {
	h := u32(x) * 374761393 + u32(y) * 668265263
	h = (h ~ (h >> 13)) * 1274126177
	h = h ~ (h >> 16)
	return f32(h & 0xFFFF) / 65535.0
}

darkness_t :: proc(dist, inner: f32) -> f32 {
	return (dist - inner) / BAND_WIDTH
}

get_structure_light_radius :: proc(structure_type: StructureType) -> f32 {
	switch structure_type {
	case .DEPOT:
		return 40
	}
	return 0
}

get_player_light_radius :: proc(game_state: ^GameState) -> f32 {
	distance_from_depot := cell_dist(game_state.gameplay.player_pos, DEPOT_POSITION)

	R :: f32(BASE_PLAYER_RADIUS) // 30 cells at distance 0
	D :: f32(220.0) // Depot light hits 0 at 220 cells
	P :: f32(0.6) // Curve shape

	// Cool function that will make the light decrease nicely
	// y = 30\left(\max\left(0,1-\frac{x}{220}\right)\right)^{0.6}\left\{x\ge0\right\}
	// Just paste it into desmos or smth. I pasted it in here for future me
	depot_light: f32 = 0
	if distance_from_depot < D {
		depot_light = R * math.pow(max(0.0, 1.0 - distance_from_depot / D), P)
	}

	upgrade_bonus: f32 = 0
	if upgrade := get_upgrade(game_state, .LIGHT); upgrade != nil {
		upgrade_bonus = f32(upgrade.level * LIGHT_UPGRADE_BASE)
	}
	return depot_light + upgrade_bonus
}

draw_darkness :: proc(game_state: ^GameState) {
	center_x := game_state.columns / 2
	center_y := game_state.rows / 2
	player_pos := game_state.gameplay.player_pos

	cam_x := f32(player_pos.x) + game_state.gameplay.camera_offset.x
	cam_y := f32(player_pos.y) + game_state.gameplay.camera_offset.y

	min_x := int(math.floor(cam_x)) - center_x - 2
	max_x := min_x + game_state.columns + 4
	min_y := int(math.floor(cam_y)) - center_y - 2
	max_y := min_y + game_state.rows + 4

	for world_y := min_y; world_y <= max_y; world_y += 1 {
		for world_x := min_x; world_x <= max_x; world_x += 1 {
			world := Coord{world_x, world_y}

			best_t := darkness_t(cell_dist(world, player_pos), get_player_light_radius(game_state))

			for structure in game_state.gameplay.structures {
				d_struct := cell_dist_to_rect(world, structure.pos, structure.size)
				best_t = min(
					best_t,
					darkness_t(d_struct, get_structure_light_radius(structure.type)),
				)
			}

			cx := int(math.floor(f32(world_x) / 3.0))
			cy := int(math.floor(f32(world_y) / 3.0))
			noise :=
				((hash01(cx, cy) - 0.5) * 4.0 + (hash01(world_x, world_y) - 0.5) * 2.5) /
				BAND_WIDTH

			t := best_t + noise

			if t < 0.0 {
				continue
			} else if t >= 1.0 {
				render_world_glyph(game_state, world_x, world_y, ' ', rl.BLACK, rl.BLACK)
			} else {
				index := clamp(int(t * f32(len(DARKNESS_CHARS))), 0, len(DARKNESS_CHARS) - 1)
				render_world_glyph(
					game_state,
					world_x,
					world_y,
					DARKNESS_CHARS[index],
					FOG_FG,
					rl.BLACK,
				)
			}
		}
	}
}
