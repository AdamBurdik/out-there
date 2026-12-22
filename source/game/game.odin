#+feature dynamic-literals

package game

import "core:c"
import "core:fmt"
import "core:log"
import "core:strings"
import rl "vendor:raylib"

run: bool

// Global generic constants
DISPLAY_WIDTH :: 1920
DISPLAY_HEIGHT :: 1080

game_state: GameState

GameState :: struct {
	gameplay: GameplayState,
	rows:     i32,
	columns:  i32,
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
	cell_size := rl.MeasureTextEx(iosevka_font, "M", FONT_SIZE, 0)
	game_state.cell_w = cell_size.x
	game_state.gameplay = {
		player_direction = .RIGHT,
		player_pos       = {20, 20},
	}
}

update :: proc() {
	// Update grid dimensions based on actual screen size
	game_state.columns = i32(f32(rl.GetScreenWidth()) / game_state.cell_w)
	game_state.rows = rl.GetScreenHeight() / FONT_SIZE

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
