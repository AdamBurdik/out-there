package game

Scene :: enum {
    GAMEPLAY,
    DEPOT,
}

switch_scene :: proc(game_state: ^GameState, scene: Scene) {
    game_state.scene = scene
}