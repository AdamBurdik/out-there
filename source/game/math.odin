package game

import "core:fmt"
import "core:log"
import math "core:math"
import random "core:math/rand"
import rl "vendor:raylib"

CardinalDirection :: enum {
	UP,
	DOWN,
	LEFT,
	RIGHT,
}

Coord :: struct {
	x: int,
	y: int,
}

format_x_coord :: proc(x: int) -> string {
	return fmt.tprintf("%d%c", math.abs(x), 'W' if x < 0 else 'E')
}

format_y_coord :: proc(y: int) -> string {
	return fmt.tprintf("%d%c", math.abs(y), 'N' if y < 0 else 'S')
}

Dimensions :: struct {
	width:  int,
	height: int,
}

get_direction_vector :: proc(direction: CardinalDirection) -> rl.Vector2 {
	switch (direction) {
	case CardinalDirection.UP:
		return {0, -1}
	case CardinalDirection.DOWN:
		return {0, 1}
	case CardinalDirection.LEFT:
		return {-1, 0}
	case CardinalDirection.RIGHT:
		return {1, 0}
	}
	panic("unhandled CardinalDirection rotated case")
}

get_direction_rotation :: proc(direction: CardinalDirection) -> f32 {
	switch (direction) {
	case CardinalDirection.UP:
		return 0
	case CardinalDirection.DOWN:
		return 180
	case CardinalDirection.LEFT:
		return 270
	case CardinalDirection.RIGHT:
		return 90
	}
	panic("unhandled CardinalDirection rotated case")
}

get_rotated_direction :: proc(
	direction: CardinalDirection,
	anti_clockwise: bool,
) -> CardinalDirection {
	if !anti_clockwise {
		switch (direction) {
		case .UP:
			return .RIGHT
		case .RIGHT:
			return .DOWN
		case .DOWN:
			return .LEFT
		case .LEFT:
			return .UP
		}
	} else {
		switch (direction) {
		case .UP:
			return .LEFT
		case .LEFT:
			return .DOWN
		case .DOWN:
			return .RIGHT
		case .RIGHT:
			return .UP
		}
	}
	panic("unhandled CardinalDirection rotated case")
}

get_oposite_direction :: proc(direction: CardinalDirection) -> CardinalDirection {
	switch direction {
	case .UP:
		return .DOWN
	case .DOWN:
		return .UP
	case .LEFT:
		return .RIGHT
	case .RIGHT:
		return .LEFT
	}
	panic("unhandled CardinalDirection opposite case")
}

check_collision_rect_point :: proc(rect: rl.Rectangle, point: rl.Vector2) -> bool {
	return check_collision_rect_xy(rect, point.x, point.y)
}

check_collision_rect_xy :: proc(rect: rl.Rectangle, x: f32, y: f32) -> bool {
	return x >= rect.x && x <= rect.x + rect.width && y >= rect.y && y <= rect.y + rect.height
}

check_collision :: proc {
	check_collision_rect_point,
	check_collision_rect_xy,
}

ease_in_out_cubic :: proc(t: f32) -> f32 {
	if t < 0.5 {
		return 4 * t * t * t
	}
	return 1 - math.pow(-2 * t + 2, 3) / 2
}

ease_out_cubic :: proc(t: f32) -> f32 {
	inv := 1 - t
	return 1 - inv * inv * inv
}

get_direction_between :: proc(from, to: Coord) -> CardinalDirection {
	delta_x := to.x - from.x
	delta_y := to.y - from.y

	for direction in CardinalDirection {
		vec := get_direction_vector(direction)
		if int(vec.x) == delta_x && int(vec.y) == delta_y {
			return direction
		}
	}

	log.panicf("Coords are not adjacent: from=%v to=%v", from, to)
}

// Converts value from [0, 1] to specified range [min, max]
_map_range_01 :: proc(t: f32, min: f32, max: f32) -> f32 {
	return min + t * (max - min)
}

// Converts value from initial range [in_min, in_max] to target range [out_min, out_max]
_map_range_bounds :: proc(x, in_min, in_max, out_min, out_max: f32) -> f32 {
	t := (x - in_min) / (in_max - in_min)
	return out_min + t * (out_max - out_min)
}

_map_range_bounds_int :: proc(x, in_min, in_max, out_min, out_max: int) -> int {
	return out_min + (x - in_min) * (out_max - out_min) / (in_max - in_min)
}

// 3. Create the procedure group for overloading
map_range :: proc {
	_map_range_01,
	_map_range_bounds,
	_map_range_bounds_int,
}
// Returns angle in radians
get_coord_angle :: proc(origin: Coord, other: Coord) -> f32 {
	dx := f32(other.x - origin.x)
	dy := f32(other.y - origin.y)

	return math.atan2(dy, dx)
}

get_tile_from_angle :: proc(start: Coord, angle_rad: f32, distance: f32) -> Coord {
	x1 := start.x
	y1 := start.y

	x2 := f32(x1) + distance * math.cos(angle_rad)
	y2 := f32(y1) + distance * math.sin(angle_rad)

	return {int(math.round(x2)), int(math.round(y2))}
}

shuffle_slice :: proc(arr: [dynamic]$T) {
	n := len(arr)
	if n <= 1 do return

	for i := n - 1; i > 0; i -= 1 {
		j := random.int_max(i + 1)

		arr[i], arr[j] = arr[j], arr[i]
	}
}

distance_squared :: proc(a, b: Coord) -> int {
	dx := a.x - b.x
	dy := a.y - b.y
	return dx * dx + dy * dy
}

distance :: proc(a, b: Coord) -> f64 {
	dx := f64(a.x - b.x)
	dy := f64(a.y - b.y)
	return math.sqrt(dx * dx + dy * dy)
}

cell_dist :: proc(a, b: Coord) -> f32 {
	dx := f32(a.x - b.x)
	dy := f32(a.y - b.y) * 2.0
	return math.sqrt(dx * dx + dy * dy)
}

cell_dist_to_rect :: proc(p: Coord, origin: Coord, size: Dimensions) -> f32 {
	clamped := Coord {
		clamp(p.x, origin.x, origin.x + max(0, size.width - 1)),
		clamp(p.y, origin.y, origin.y + max(0, size.height - 1)),
	}
	return cell_dist(p, clamped)
}

hash01 :: proc(x, y: int) -> f32 {
	h := u32(x) * 374761393 + u32(y) * 668265263
	h = (h ~ (h >> 13)) * 1274126177
	h = h ~ (h >> 16)
	return f32(h & 0xFFFF) / 65535.0
}
