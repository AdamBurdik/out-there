package game

import "base:runtime"
import "core:fmt"
import rl "vendor:raylib"

ASSET_MAP: map[string][]byte
ASSETS_SOUND_EFFECTS: []runtime.Load_Directory_File = #load_directory("../../assets/sound_effects")

TRANSPARENT_COLOR :: rl.Color{0, 0, 0, 0}

iosevka_font: rl.Font
jetbrains_mono_font: rl.Font

click_sound_effect: rl.Sound

init_assets :: proc() {
	add_assets("sound_effects", ASSETS_SOUND_EFFECTS)
}

add_assets :: proc(folder: string, files: []runtime.Load_Directory_File) {
	for file in files {
		key := fmt.aprintf("%s/%s", folder, file.name)
		ASSET_MAP[key] = file.data
	}
}

load_ascii_font :: proc(path: cstring, font_size: i32) -> rl.Font {
	codepoints := make([dynamic]rune)
	defer delete(codepoints)

	for r in rune(32) ..= rune(126) {
		append(&codepoints, r)
	}

	extras := [?]rune {
		'┌',
		'┐',
		'└',
		'┘',
		'─',
		'│',
		'├',
		'┤',
		'┬',
		'┴',
		'┼',
		'░',
		'▒',
		'▓',
		'█',
		'·',
		'•',
		'∧',
		'∨',
		'<',
		'>',
		'→',
		'↗',
		'↑',
		'↖',
		'←',
		'↙',
		'↓',
		'↘',
		'▲',
		'а',
		'н',
		'г',
		'с',
		'т',
		'р',
		'е',
		'м',
	}
	for r in extras {
		append(&codepoints, r)
	}

	font := rl.LoadFontEx(path, font_size, raw_data(codepoints), i32(len(codepoints)))
	rl.SetTextureFilter(font.texture, .POINT)
	return font
}

load_assets :: proc() {
	iosevka_font = load_ascii_font("./assets/fonts/IosevkaFixed-Regular.ttf", 24)
	jetbrains_mono_font = load_ascii_font("./assets/fonts/JetBrainsMono-Regular.ttf", 24)
	click_sound_effect = load_sound("sound_effects/click.wav")
}

get_asset_data :: proc(name: string) -> []u8 {
	return ASSET_MAP[name]
}
load_sound :: proc(name: string) -> rl.Sound {
	data := get_asset_data(name)
	wave := rl.LoadWaveFromMemory(".wav", raw_data(data), i32(len(data)))
	sound := rl.LoadSoundFromWave(wave)
	rl.UnloadWave(wave)
	return sound
}

unload_assets :: proc() {
	// rl.UnloadFont(iosevka_font)
	rl.UnloadSound(click_sound_effect)
}

get_font :: proc(game_state: ^GameState) -> rl.Font {
	// TODO: Do some settings or smth
	return jetbrains_mono_font
}

play_click_sound :: proc(volume: f32 = 1, pitch: f32 = 1) {
	rl.SetSoundVolume(click_sound_effect, volume)
	rl.SetSoundPitch(click_sound_effect, pitch)
	rl.PlaySound(click_sound_effect)
}
