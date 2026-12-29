package game

LIGHT_UPGRADE_BASE :: 20

UpgradeType :: enum {
	BAG,
	LIGHT,
}

Upgrade :: struct {
	type:  UpgradeType,
	level: int,
}

UpgradeDefinition :: struct {
	display_name: string,
	price:        int,
	max_level:    int,
}

UPGRADE_DEFINITIONS := [UpgradeType]UpgradeDefinition {
	.BAG   = {"bag", 100, 5},
	.LIGHT = {"light", 120, 5},
}

get_upgrade_definition :: proc(upgrade: UpgradeType) -> UpgradeDefinition {
	return UPGRADE_DEFINITIONS[upgrade]
}

get_upgrade :: proc(game_state: ^GameState, type: UpgradeType) -> ^Upgrade {
	return &game_state.gameplay.upgrades[type]
}

give_upgrade :: proc(game_state: ^GameState, upgrade: Upgrade) {
	game_state.gameplay.upgrades[upgrade.type] = upgrade
}
