class_name DDMath
extends RefCounted

## Trig, exp, log and pow that every machine computes the same.
##
## Godot's sin / cos / atan2 / pow / exp (and ease, angle(), from_angle(),
## rotated(), angle_to()) call the platform's math library, and a desktop build
## and a web build can differ in the last bit. A fight that is compared tick for
## tick between machines (NOTES.md sections 19, 20) must not use them: these are
## built from + - * / sqrt and round only, which IEEE 754 makes exact and
## identical everywhere, with constants written out as literals. Accuracy is
## about 1e-15 (near full double precision); drawing may keep using the engine's.
##
## Inside this class every call to a function of this file must be written
## `DDMath.sin(...)`: an unqualified `sin(...)` here is the ENGINE's (a built-in
## wins over a static function of the same name), which is the bug this file
## had on its first try. `--mathprobe` (tools/web_hash_check.py --math) checks it.

const PI_ := 3.141592653589793
const TAU_ := 6.283185307179586
const PIO2_1 := 1.5707963267341256   # pi/2 split in two for a clean reduction
const PIO2_1T := 6.077100506506192e-11
const LN2 := 0.6931471805599453
const SQRT_HALF := 0.7071067811865476


## [cos, sin] of (r + quadrant * pi/2), in doubles (a Vector2 would round to
## float32). `r` is already within pi/4 of zero.
static func _kernel(r: float, quadrant: int) -> PackedFloat64Array:
	var r2 := r * r
	var s: float = r * (1.0 + r2 * (-0.16666666666666666 + r2 * (0.008333333333333333 + r2 * (-0.0001984126984126984 + r2 * (2.7557319223985893e-06 + r2 * (-2.505210838544172e-08 + r2 * (1.6059043836821613e-10 + r2 * (-7.647163731819816e-13 + r2 * (2.8114572543455206e-15 + r2 * (-8.22063524662433e-18))))))))))
	var c: float = 1.0 + r2 * (-0.5 + r2 * (0.041666666666666664 + r2 * (-0.001388888888888889 + r2 * (2.48015873015873e-05 + r2 * (-2.755731922398589e-07 + r2 * (2.08767569878681e-09 + r2 * (-1.1470745597729725e-11 + r2 * (4.779477332387385e-14 + r2 * (-1.5619206968586225e-16)))))))))
	match quadrant & 3:
		0: return PackedFloat64Array([c, s])
		1: return PackedFloat64Array([-s, c])
		2: return PackedFloat64Array([-c, -s])
		_: return PackedFloat64Array([s, -c])


static func _cos_sin(a: float) -> PackedFloat64Array:
	var k := roundf(a / PIO2_1)
	var r: float = (a - k * PIO2_1) - k * PIO2_1T
	return _kernel(r, int(k))


static func from_angle(a: float) -> Vector2:
	var cs := _cos_sin(a)
	return Vector2(cs[0], cs[1])


static func cos(a: float) -> float:
	return _cos_sin(a)[0]


static func sin(a: float) -> float:
	return _cos_sin(a)[1]


## atan(t) for t >= 0.
static func _atan_pos(t: float) -> float:
	var inv := false
	if t > 1.0:
		t = 1.0 / t
		inv = true
	# atan(t) = 2 atan(t / (1 + sqrt(1 + t^2))), twice: t <= 0.2
	t = t / (1.0 + sqrt(1.0 + t * t))
	t = t / (1.0 + sqrt(1.0 + t * t))
	var t2 := t * t
	var a: float = 4.0 * t * (1.0 + t2 * (-0.3333333333333333 + t2 * (0.2 + t2 * (-0.14285714285714285 + t2 * (0.1111111111111111 + t2 * (-0.09090909090909091 + t2 * (0.07692307692307693 + t2 * (-0.06666666666666667 + t2 * (0.058823529411764705 + t2 * (-0.05263157894736842 + t2 * (0.047619047619047616 + t2 * (-0.043478260869565216))))))))))))
	return (PIO2_1 + PIO2_1T) - a if inv else a


static func atan2(y: float, x: float) -> float:
	if x == 0.0 and y == 0.0:
		return 0.0
	var a: float = _atan_pos(absf(y) / absf(x)) if x != 0.0 else PIO2_1 + PIO2_1T
	if x < 0.0:
		a = (PI_) - a
	return -a if y < 0.0 else a


## The angle of a vector (Vector2.angle()).
static func angle_of(v: Vector2) -> float:
	return DDMath.atan2(v.y, v.x)


## The signed angle from a to b (Vector2.angle_to()).
static func angle_to(a: Vector2, b: Vector2) -> float:
	return DDMath.atan2(a.cross(b), a.dot(b))


## v turned by `a` radians (Vector2.rotated()).
static func rotated(v: Vector2, a: float) -> Vector2:
	var cs := _cos_sin(a)
	return Vector2(v.x * cs[0] - v.y * cs[1], v.x * cs[1] + v.y * cs[0])


## 2^k for an integer k, by doubling.
static func _two_pow(k: int) -> float:
	var out := 1.0
	var m := absi(k)
	for _i in m:
		out *= 2.0
	return out if k >= 0 else 1.0 / out


static func exp(x: float) -> float:
	var k := roundf(x / LN2)
	var r: float = x - k * LN2
	var r2 := r * r
	var e: float = 1.0 + r + r2 * (0.5 + r * (0.16666666666666666 + r * (0.041666666666666664 + r * (0.008333333333333333 + r * (0.001388888888888889 + r * (0.0001984126984126984 + r * (2.48015873015873e-05 + r * (2.7557319223985893e-06 + r * (2.755731922398589e-07 + r * (2.505210838544172e-08 + r * (2.08767569878681e-09 + r * (1.6059043836821613e-10 + r * (1.1470745597729725e-11 + r * (7.647163731819816e-13 + r * (4.779477332387385e-14 + r * (2.8114572543455206e-15 + r * (1.5619206968586225e-16 + r * (8.22063524662433e-18))))))))))))))))))
	return e * _two_pow(int(k))


## ln(x) for x > 0.
static func log(x: float) -> float:
	var k := 0
	while x >= 1.4142135623730951:
		x *= 0.5
		k += 1
	while x < 0.7071067811865476:
		x *= 2.0
		k -= 1
	var z: float = (x - 1.0) / (x + 1.0)
	var z2 := z * z
	var series: float = 1.0 + z2 * (1.0 / 3.0 + z2 * (1.0 / 5.0 + z2 * (1.0 / 7.0 + z2 * (1.0 / 9.0 + z2 * (1.0 / 11.0 + z2 * (1.0 / 13.0 + z2 * (1.0 / 15.0 + z2 * (1.0 / 17.0 + z2 * (1.0 / 19.0 + z2 * (1.0 / 21.0))))))))))
	return float(k) * LN2 + 2.0 * z * series


## base ^ e. A whole-number exponent is repeated multiplication (exact);
## otherwise exp(e ln base). Base <= 0 gives 0.
static func pow(base: float, e: float) -> float:
	if e == 0.0:
		return 1.0
	if absf(e) <= 64.0 and e == roundf(e):
		var out := 1.0
		for _i in int(absf(e)):
			out *= base
		return out if e > 0.0 else 1.0 / out
	if base <= 0.0:
		return 0.0
	if base == 1.0:
		return 1.0
	return DDMath.exp(e * DDMath.log(base))


## Godot's ease(x, curve) with this pow.
static func ease(x: float, curve: float) -> float:
	x = clampf(x, 0.0, 1.0)
	if curve > 0.0:
		if curve < 1.0:
			return 1.0 - DDMath.pow(1.0 - x, 1.0 / curve)
		return DDMath.pow(x, curve)
	if curve < 0.0:
		if x < 0.5:
			return DDMath.pow(x * 2.0, -curve) * 0.5
		return (1.0 - DDMath.pow(1.0 - (x - 0.5) * 2.0, -curve)) * 0.5 + 0.5
	return 0.0


## --mathprobe: print the exact bits of every function here (and the engine's own
## for comparison) over a grid of inputs, then quit. Run on two platforms and
## diff the lines: a `DM` line that differs is a bug in this file; an `EN` line
## that differs is the platform's math library (why this file exists).
static func probe() -> void:
	var b := PackedByteArray()
	b.resize(8)
	var bits := func(v: float) -> String:
		b.encode_double(0, v)
		return "%016x" % b.decode_s64(0)
	# angle_of over float32 vectors from an integer generator (exact everywhere)
	var lcg := 12345
	for blk in 80:
		var row: Array = []
		for _j in 50:
			lcg = (lcg * 1103515245 + 12345) & 0x7fffffff
			var vx := float((lcg >> 4) % 20001 - 10000) / 7.3
			lcg = (lcg * 1103515245 + 12345) & 0x7fffffff
			var vy := float((lcg >> 4) % 20001 - 10000) / 7.3
			row.append(bits.call(DDMath.angle_of(Vector2(vx, vy))))
		print("MATH %d DM %s" % [1000 + blk, " ".join(row)])
	# how each platform parses a float literal (it is the engine's own parser)
	print("MATH 900 LIT a=%s b=%s c=%s d=%s e=%s f=%s g=%s" % [bits.call(1.5707963267341256), bits.call(6.077100506506192e-11),
		bits.call(0.6931471805599453), bits.call(0.3826834323650898), bits.call(2.7557319223985893e-06), bits.call(0.16666666666666666),
		bits.call(1.4142135623730951)])
	for i in 400:
		var a: float = -30.0 + float(i) * 0.1537
		var y: float = -7.0 + float(i) * 0.0361
		var x: float = 5.0 - float(i) * 0.0297
		var pos: float = 0.01 + float(i) * 0.0123
		print("MATH %d DM sin=%s cos=%s atan2=%s exp=%s log=%s pow=%s ease=%s" % [i, bits.call(DDMath.sin(a)),
			bits.call(DDMath.cos(a)), bits.call(DDMath.atan2(y, x)), bits.call(DDMath.exp(a * 0.3)),
			bits.call(DDMath.log(pos)), bits.call(DDMath.pow(pos, 0.37)), bits.call(DDMath.ease(fmod(pos, 1.0), 0.4))])
		print("MATH %d EN sin=%s cos=%s atan2=%s exp=%s log=%s pow=%s ease=%s" % [i, bits.call(sin(a)),
			bits.call(cos(a)), bits.call(atan2(y, x)), bits.call(exp(a * 0.3)),
			bits.call(log(pos)), bits.call(pow(pos, 0.37)), bits.call(ease(fmod(pos, 1.0), 0.4))])

