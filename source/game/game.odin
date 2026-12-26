#+feature dynamic-literals

package game

import "core:c"
import "core:fmt"
import "core:log"
import random "core:math/rand"
import "core:strings"
import "core:unicode/utf8"
import rl "vendor:raylib"

run: bool

// Global generic constants
DISPLAY_WIDTH :: 1920
DISPLAY_HEIGHT :: 1080

game_state: GameState

GameState :: struct {
	dt:       f32,
	scene:    Scene,
	gameplay: GameplayState,
	depot:    DepotState,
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
		player_direction = .RIGHT,
		player_pos       = {20, 20},
	}
	// Give base bag upgrade, so everyone starts with 3 slots
	give_upgrade(&game_state, {.BAG, 3})

	for i := 0; i < 10; i += 1 {
		item_type := random.choice_enum(ItemType)
		offset_x := random.int_range(-100, 100)
		offset_y := random.int_range(-100, 100)

		spawn_collectable(&game_state, {offset_x, offset_y}, item_type, i)
	}

	place_structure(&game_state, {-30, 0}, .DEPOT)

	game_state.depot = {
		input_buffer = strings.builder_make(context.allocator),
	}
}

update :: proc() {
	game_state.dt = rl.GetFrameTime()

	// Update grid dimensions based on actual screen size
	game_state.columns = int(f32(rl.GetScreenWidth()) / game_state.cell_w)
	game_state.rows = int(rl.GetScreenHeight() / FONT_SIZE)

	// Update stuff
	switch game_state.scene {
	case .GAMEPLAY:
		update_gameplay_scene(&game_state)
	case .DEPOT:
		update_depot_scene(&game_state)
	}

	// -- Actual Drawing --
	rl.BeginDrawing()
	{
		rl.ClearBackground(rl.BLACK)
		switch game_state.scene {
		case .GAMEPLAY:
			draw_gameplay_scene(&game_state)
		case .DEPOT:
			draw_depot_scene(&game_state)
		}

		if ODIN_DEBUG {
			rl.DrawFPS(10, 10)
		}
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

	strings.builder_destroy(&game_state.depot.input_buffer)
	strings.builder_destroy(&game_state.depot.input_feedback)
	delete_dialog(&game_state.gameplay.dialog)
}

should_run :: proc() -> bool {
	when ODIN_OS != .JS {
		if rl.WindowShouldClose() {
			run = false
		}
	}

	return run
}
