package game

draw_ui_overlay :: proc(game_state: ^GameState) {
	draw_dashboard(game_state)
	if current, ok := game_state.gameplay.dialog.current_instance.?; ok {
		draw_dialog(game_state, &game_state.gameplay.dialog)
	}
	draw_tips(game_state)
	// render_border(game_state, {10, 10}, 20, 20, rl.BLUE, background = rl.RED)
}
