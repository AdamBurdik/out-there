#+feature dynamic-literals

package game

import "core:c"
import "core:fmt"
import "core:log"
import "core:strings"
import rl "vendor:raylib"

run: bool

// Global generic contants
DISPLAY_WIDTH :: 1920
DISPLAY_HEIGHT :: 1080

game_state: GameState

GameState :: struct {}

init :: proc() {
	run = true
	when ODIN_OS == .JS {
		rl.SetConfigFlags({.WINDOW_RESIZABLE, .VSYNC_HINT})
		rl.InitWindow(960, 540, "Out There")
	} else {
		rl.SetConfigFlags({.FULLSCREEN_MODE, .WINDOW_RESIZABLE, .VSYNC_HINT})
		rl.InitWindow(DISPLAY_WIDTH, DISPLAY_HEIGHT, "Out There")
	}
	rl.SetExitKey(.KEY_NULL)
}

update :: proc() {

	// -- Actual Drawing --
	rl.BeginDrawing()
	{
		rl.ClearBackground(rl.RED)
	}

	rl.EndDrawing()

	free_all(context.temp_allocator)
}

parent_window_size_changed :: proc(w, h: int) {
	rl.SetWindowSize(c.int(w), c.int(h))
}

shutdown :: proc() {
	rl.CloseWindow()
}

should_run :: proc() -> bool {
	when ODIN_OS != .JS {
		if rl.WindowShouldClose() {
			run = false
		}
	}

	return run
}
