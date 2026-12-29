package game

import "core:math"
import rl "vendor:raylib"

CHUNK_W :: 12
CHUNK_H :: 6

PROP_SPAWN_CHANCE :: 30
PROP_FG :: rl.Color{48, 48, 52, 255}

PALETTES := [?][]rune{{'/', '\\'}, {'=', '-', '_'}, {'.', ',', ':'}}

hash_coord :: proc(x, y: int) -> u32 {
	h := u32(x) * 374761393 + u32(y) * 668265263
	h = (h ~ (h >> 13)) * 1274126177
	return h ~ (h >> 16)
}

overlaps_structure :: proc(game_state: ^GameState, wx, wy, width: int, margin := 1) -> bool {
	for s in game_state.gameplay.structures {
		x0 := s.pos.x - margin
		y0 := s.pos.y - margin
		x1 := s.pos.x + max(0, s.size.width - 1) + margin
		y1 := s.pos.y + max(0, s.size.height - 1) + margin
		if wy >= y0 && wy <= y1 && wx + width - 1 >= x0 && wx <= x1 {
			return true
		}
	}
	return false
}

draw_background_props :: proc(game_state: ^GameState) {
	center_x := game_state.columns / 2
	center_y := game_state.rows / 2
	cam_x := f32(game_state.gameplay.player_pos.x) + game_state.gameplay.camera_offset.x
	cam_y := f32(game_state.gameplay.player_pos.y) + game_state.gameplay.camera_offset.y

	min_wx := int(math.floor(cam_x)) - center_x - 2
	max_wx := min_wx + game_state.columns + 4
	min_wy := int(math.floor(cam_y)) - center_y - 2
	max_wy := min_wy + game_state.rows + 4

	min_cx := int(math.floor(f32(min_wx) / CHUNK_W))
	max_cx := int(math.floor(f32(max_wx) / CHUNK_W))
	min_cy := int(math.floor(f32(min_wy) / CHUNK_H))
	max_cy := int(math.floor(f32(max_wy) / CHUNK_H))

	for cy := min_cy; cy <= max_cy; cy += 1 {
		for cx := min_cx; cx <= max_cx; cx += 1 {
			h := hash_coord(cx, cy)

			if h % 100 >= PROP_SPAWN_CHANCE do continue

			palette := PALETTES[(h >> 8) % u32(len(PALETTES))]
			run_len := 2 + int((h >> 12) % 4)

			max_ox := max(1, CHUNK_W - run_len + 1)
			ox := int((h >> 16) % u32(max_ox))
			oy := int((h >> 24) % u32(CHUNK_H))

			wx := cx * CHUNK_W + ox
			wy := cy * CHUNK_H + oy

			if overlaps_structure(game_state, wx, wy, run_len) do continue

			for i in 0 ..< run_len {
				ch_h := hash_coord(wx + i, wy)
				ch := palette[ch_h % u32(len(palette))]
				render_world_glyph(game_state, wx + i, wy, ch, PROP_FG)
			}
		}
	}
}
