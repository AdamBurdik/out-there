package game

Scene :: enum {
	GAMEPLAY,
	DEPOT,
	MAIN_MENU,
}

switch_scene :: proc(game_state: ^GameState, scene: Scene) {
	game_state.scene = scene

	switch scene {
	case .GAMEPLAY:
		load_gameplay_state(game_state)
	case .DEPOT:
		load_depot_scene(game_state)
	case .MAIN_MENU:
		load_main_menu_scene(game_state)
	}
}
