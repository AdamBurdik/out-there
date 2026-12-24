package game

UpgradeType :: enum {
	BAG,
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
	.BAG = {"bag", 100, 4},
}

get_upgrade_definition :: proc(upgrade: UpgradeType) -> UpgradeDefinition {
	return UPGRADE_DEFINITIONS[upgrade]
}

get_upgrade :: proc(game_state: ^GameState, type: UpgradeType) -> (^Upgrade, bool) {
	upgrade, exist := &game_state.gameplay.upgrades[type]
	return upgrade, exist
}

give_upgrade :: proc(game_state: ^GameState, upgrade: Upgrade) {
	game_state.gameplay.upgrades[upgrade.type] = upgrade
}
