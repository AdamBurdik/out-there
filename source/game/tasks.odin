package game

Task :: enum {
	INTO_GET_TO_DEPOT,
}

TaskDefinition :: struct {
	label: string,
}

TASK_DEFINITIONS := [Task]TaskDefinition {
	.INTO_GET_TO_DEPOT = {"Get to depot"},
}

get_task_definition :: proc(task: Task) -> TaskDefinition {
	return TASK_DEFINITIONS[task]
}

give_task :: proc(game_state: ^GameState, task: Task) {
	game_state.gameplay.active_tasks += {task}
}

complete_task :: proc(game_state: ^GameState, task: Task) {
	game_state.gameplay.active_tasks -= {task}
	game_state.gameplay.completed_tasks -= {task}
}
