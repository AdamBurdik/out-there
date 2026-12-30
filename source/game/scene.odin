package game

Scene :: enum {
	GAMEPLAY,
	DEPOT,
}

switch_scene :: proc(game_state: ^GameState, scene: Scene) {
	game_state.scene = scene

	switch scene {
	case .GAMEPLAY:
		load_gameplay_state(game_state)
	case .DEPOT:
		load_depot_scene(game_state)
	}
}
