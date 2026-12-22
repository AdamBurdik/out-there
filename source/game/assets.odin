package game

import "base:runtime"
import "core:fmt"
import "core:log"
import "core:strings"
import rl "vendor:raylib"

Load_Directory_File :: runtime.Load_Directory_File

iosevka_font: rl.Font

init_assets :: proc() {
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
}

unload_assets :: proc() {
    rl.UnloadFont(iosevka_font)
}