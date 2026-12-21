extends RefCounted
## DDMath: deterministic trig / exp / pow (same bits on every machine), checked
## against the engine's own functions to ~1e-13.

const TOL := 1.0e-13


func _worst_angle(f: Callable, g: Callable) -> float:
	var worst := 0.0
	var a := -40.0
	while a < 40.0:
		worst = maxf(worst, absf(float(f.call(a)) - float(g.call(a))))
		a += 0.0137
	return worst


func test_sin_cos_match_the_engine(t) -> void:
	t.check("sin", _worst_angle(func(a): return DDMath.sin(a), func(a): return sin(a)) < TOL)
	t.check("cos", _worst_angle(func(a): return DDMath.cos(a), func(a): return cos(a)) < TOL)
	t.equal("sin(0)", DDMath.sin(0.0), 0.0)
	t.equal("cos(0)", DDMath.cos(0.0), 1.0)
	t.near("sin(pi/2)", DDMath.sin(PI * 0.5), 1.0, 1e-15)
	var v := DDMath.from_angle(2.5)
	t.near("from_angle x (float32)", v.x, cos(2.5), 1e-6)
	t.near("from_angle y (float32)", v.y, sin(2.5), 1e-6)


func test_atan2_and_angles_match_the_engine(t) -> void:
	var worst := 0.0
	for i in 721:
		var a := -TAU + float(i) * TAU * 2.0 / 720.0
		var v := Vector2(cos(a), sin(a)) * 3.7
		worst = maxf(worst, absf(angle_difference(DDMath.angle_of(v), atan2(float(v.y), float(v.x)))))
	t.check("angle_of over two turns", worst < TOL, str(worst))
	t.near("angle_of(0, 0)", DDMath.angle_of(Vector2.ZERO), 0.0, 0.0)
	t.near("angle_of left", DDMath.angle_of(Vector2(-1, 0)), PI, 1e-15)
	t.near("angle_of up", DDMath.angle_of(Vector2(0, -1)), -PI * 0.5, 1e-15)
	var a := Vector2(1.0, 0.3)
	var b := Vector2(-0.4, 0.9)
	t.near("angle_to", DDMath.angle_to(a, b), a.angle_to(b), 1e-6)
	var r := DDMath.rotated(a, 0.7)
	t.near("rotated x", r.x, a.rotated(0.7).x, 1e-6)
	t.near("rotated y", r.y, a.rotated(0.7).y, 1e-6)


func test_exp_log_pow_ease_match_the_engine(t) -> void:
	var worst_e := 0.0
	var worst_l := 0.0
	var x := -20.0
	while x < 20.0:
		worst_e = maxf(worst_e, absf(DDMath.exp(x) / exp(x) - 1.0))
		x += 0.0731
	x = 0.001
	while x < 500.0:
		worst_l = maxf(worst_l, absf(DDMath.log(x) - log(x)))
		x *= 1.037
	t.check("exp (relative)", worst_e < TOL, str(worst_e))
	t.check("log", worst_l < TOL, str(worst_l))
	t.equal("pow with a whole exponent is repeated multiplication", DDMath.pow(1.1, 3.0), 1.1 * 1.1 * 1.1)
	t.near("pow fractional", DDMath.pow(0.37, 0.4), pow(0.37, 0.4), TOL)
	for c in [0.35, 0.4, 0.6, 2.0, -1.5]:
		var worst := 0.0
		for i in 101:
			var f := float(i) / 100.0
			worst = maxf(worst, absf(DDMath.ease(f, c) - ease(f, c)))
		t.check("ease(x, %s)" % str(c), worst < TOL, str(worst))
