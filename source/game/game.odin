#+feature dynamic-literals

package game

import "core:c"
import "core:fmt"
import "core:log"
import "core:strings"
import "core:unicode/utf8"
import rl "vendor:raylib"

run: bool

// Global generic constants
DISPLAY_WIDTH :: 1920
DISPLAY_HEIGHT :: 1080

game_state: GameState

GameState :: struct {
	gameplay: GameplayState,
	rows:     int,
	columns:  int,
	cell_w:   f32,
}

init :: proc() {
	init_assets()

	run = true

	when ODIN_OS == .JS {
		rl.SetConfigFlags({.WINDOW_RESIZABLE, .VSYNC_HINT})
		rl.InitWindow(960, 540, "Out There")
	} else {
		rl.SetConfigFlags({.FULLSCREEN_MODE, .WINDOW_RESIZABLE, .VSYNC_HINT})
		rl.InitWindow(DISPLAY_WIDTH, DISPLAY_HEIGHT, "Out There")
	}
	rl.SetExitKey(.KEY_NULL)
	rl.InitAudioDevice()

	load_assets()

	// Measure once after loading the font
	cell_size := rl.MeasureTextEx(get_font(&game_state), "M", FONT_SIZE, 0)
	game_state.cell_w = cell_size.x
	game_state.gameplay = {
		player_direction   = .RIGHT,
		player_pos         = {20, 20},
		inventory_capacity = 3,
	}

	game_state.gameplay.collectables_map[0] = {
		id       = 0,
		coord    = {28, 5},
		sequence = utf8.string_to_runes("scrap"),
		color    = rl.GREEN,
		item     = .SCRAP,
	}
	game_state.gameplay.collectables_lookup[{28, 5}] = {0, 0}
	game_state.gameplay.collectables_lookup[{29, 5}] = {0, 1}
	game_state.gameplay.collectables_lookup[{30, 5}] = {0, 2}
	game_state.gameplay.collectables_lookup[{31, 5}] = {0, 3}
	game_state.gameplay.collectables_lookup[{32, 5}] = {0, 4}
}

update :: proc() {
	// Update grid dimensions based on actual screen size
	game_state.columns = int(f32(rl.GetScreenWidth()) / game_state.cell_w)
	game_state.rows = int(rl.GetScreenHeight() / FONT_SIZE)

	// Update stuff
	update_gameplay(&game_state)

	// -- Actual Drawing --
	rl.BeginDrawing()
	{
		rl.ClearBackground(rl.BLACK)

		draw_gameplay(&game_state)
	}

	rl.EndDrawing()

	free_all(context.temp_allocator)
}

parent_window_size_changed :: proc(w, h: int) {
	rl.SetWindowSize(c.int(w), c.int(h))
}

shutdown :: proc() {
	rl.CloseAudioDevice()
	rl.CloseWindow()
	unload_assets()
}

should_run :: proc() -> bool {
	when ODIN_OS != .JS {
		if rl.WindowShouldClose() {
			run = false
		}
	}

	return run
}
