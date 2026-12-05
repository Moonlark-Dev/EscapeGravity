class_name RunRoute
extends RefCounted
## Hidden map-generation route.  The galaxy is generated first, then a single
## forward-only polyline is laid through it; shops, safe zones and enemies are
## pre-placed relative to that polyline.  The route is never rendered and does
## not constrain the player — it is only the layout skeleton of a run.
##
## Every leg:
##   * turns less than 90 degrees from the previous leg (never doubles back),
##   * keeps moving along the initial forward axis (route order is meaningful),
##   * has a planet anchor near its middle so the route passes a gravity well,
##   * has one safe zone midway between the previous and the next enemy, clear
##     of both sprites,
##   * has a shop further away from the line than that safe zone.

const CHUNK := 2048.0                  # must match Galaxy.CHUNK
const PLAN_AHEAD := 12                 # encounters generated up front
const FIRST_LEG_MIN := 2000.0          # first enemy stays in the old spawn band
const FIRST_LEG_MAX := 2500.0
## 1.7.1：段距 2100~2700 → 2600~3200。星球放大后（R320~520）同样长度的
## 路线会把安全区、商店、检查站和天体挤在一起；段距拉开后每个节点之间
## 才有真正的“空旷区”。
const LEG_MIN := 2600.0
const LEG_MAX := 3200.0
const MAX_TURN := 0.55                 # ~31.5 deg per leg
const FORWARD_DOT := 0.35              # every leg keeps advancing along `forward`
## The safe zone sits at the midpoint of a leg so it is as far as possible
## from both adjacent enemy nodes, and the lateral offset pushes it off the
## line as well.  With LEG_MIN=2100 / SAFE_OFFSET_MIN=470 the planned distance
## to either neighbour is >= 1150, i.e. >=450px between the safe zone sprite
## (R280) and a turret sprite (R420) — a safe zone no longer opens right next
## to the attacker the player is still fighting.  The first leg has no previous
## enemy, so its zone stays early and clears the first attacker instead.
const SAFE_T := 0.50                   # where the safe zone sits along a leg
const SAFE_FIRST_T := 0.35             # ... and on the first leg (start -> enemy 0)
const SAFE_OFFSET_MIN := 560.0
const SAFE_OFFSET_MAX := 720.0
const SHOP_T := 0.72
const SHOP_OFFSET_MIN := 1350.0        # clearly farther out than the safe zone
const SHOP_OFFSET_MAX := 1750.0
## 1.5.0：安全区不再每段都有，可能间隔两个敌人；检查站每 3 段出现一次，
## 位置在段中点、与安全区/商店相反的一侧，玩家很远就能在地图上看到。
const SAFE_CHANCE := 0.55              # 普通段出现安全区的概率（不会连续两段缺失）
const CHECKPOINT_T := 0.50
const CHECKPOINT_OFFSET_MIN := 620.0
const CHECKPOINT_OFFSET_MAX := 800.0
const BODY_T := 0.50
## 侧方锚点的横向偏移改为“天体半径 + 表面留白”：星球放大后固定 380~480
## 的偏移会让路线直接从行星中间穿过去，所以按半径推算。
const BODY_SURFACE_MIN := 180.0
const BODY_SURFACE_MAX := 340.0
const BODY_RADIUS_MIN := 380.0
const BODY_RADIUS_MAX := 520.0
## 部分路线段会把引力锚点直接放进两个敌人之间的空白路径，形成“直线冲
## 进去、被行星带弯”的加速天体。它比侧方锚点小，只有避开安全区、商店、
## 两侧敌人和已生成路线天体时才采用；否则回退到侧方锚点。
const PATH_BODY_CHANCE := 0.42
const PATH_BODY_T_MIN := 0.56
const PATH_BODY_T_MAX := 0.78
const PATH_BODY_OFFSET_MAX := 240.0
const PATH_BODY_RADIUS_MIN := 200.0
const PATH_BODY_RADIUS_MAX := 280.0
const BODY_PAD := 260.0
const SELF_CLEAR := 1100.0             # keep new legs away from old ones

var rng := RandomNumberGenerator.new()
var seed_value := 0
var origin := Vector2.ZERO
var forward := Vector2.RIGHT           # main axis; route can never go backwards
var points: Array = []                 # origin + one point per enemy
var encounters: Array = []             # ordered [{enemy,safe,shop,body,...}]
var next_enemy := 0                    # next planned enemy node to consume
var next_safe := 0                     # next planned safe zone to consume
var next_shop := 0                     # next planned shop to consume
var next_checkpoint := 0               # next planned checkpoint to materialise
var _last_pos := Vector2.ZERO
var _last_dir := Vector2.RIGHT

func _init(p_seed: int, p_origin: Vector2) -> void:
	seed_value = p_seed
	origin = p_origin
	rng.seed = p_seed ^ 0x5f3759df
	forward = Vector2.RIGHT.rotated(rng.randf() * TAU)
	_last_pos = origin
	_last_dir = forward
	points = [origin]
	ensure_ahead(PLAN_AHEAD - 1)

## Makes sure encounters[0..index] exist.  Called with a rolling horizon so
## long runs keep getting the same pre-generated layout.
func ensure_ahead(index: int) -> bool:
	var grew := false
	while encounters.size() <= index:
		_append_leg()
		grew = true
	return grew

func _append_leg() -> void:
	var first := encounters.is_empty()
	var leg := rng.randf_range(FIRST_LEG_MIN, FIRST_LEG_MAX) if first else rng.randf_range(LEG_MIN, LEG_MAX)
	var dir := _choose_dir()
	var enemy := _last_pos + dir * leg
	# A lazy self-intersection guard: if the endpoint lands too close to an
	# older leg, swing once toward the main axis.
	for i in range(1, points.size()):
		if _dist_to_segment(enemy, points[i - 1], points[i]) < SELF_CLEAR:
			dir = (_last_dir + forward).normalized()
			enemy = _last_pos + dir * leg
			break
	var side := 1.0 if rng.randf() < 0.5 else -1.0
	var perp: Vector2 = dir.orthogonal() * side
	var safe_t := SAFE_FIRST_T if first else SAFE_T
	var safe := _last_pos + dir * (leg * safe_t) + perp * rng.randf_range(SAFE_OFFSET_MIN, SAFE_OFFSET_MAX)
	var shop := _last_pos + dir * (leg * SHOP_T) + perp * rng.randf_range(SHOP_OFFSET_MIN, SHOP_OFFSET_MAX)
	var leg_index := encounters.size()
	var has_checkpoint := leg_index > 0 and leg_index % EG.CHECKPOINT_EVERY == EG.CHECKPOINT_EVERY - 1
	var safe_active := true
	if leg_index > 0 and not has_checkpoint:
		safe_active = rng.randf() < SAFE_CHANCE
		# “最多间隔两个敌人”：上一段也没有任何休整点时，本段必须补一个。
		var prev: Dictionary = encounters[leg_index - 1]
		if not bool(prev["safe_active"]) and not bool(prev["has_checkpoint"]):
			safe_active = true
	if has_checkpoint:
		safe_active = false
	var checkpoint := Vector2.ZERO
	if has_checkpoint:
		checkpoint = _last_pos + dir * (leg * CHECKPOINT_T) - perp * rng.randf_range(
			CHECKPOINT_OFFSET_MIN, CHECKPOINT_OFFSET_MAX)
	var body := _make_route_body(_last_pos, dir, leg, perp, safe, safe_active, shop, checkpoint, enemy)
	encounters.append({
		"enemy": enemy,
		"safe": safe,
		"safe_active": safe_active,
		"shop": shop,
		"checkpoint": checkpoint,
		"has_checkpoint": has_checkpoint,
		"body": body,
	})
	points.append(enemy)
	_last_pos = enemy
	_last_dir = dir

## 一段路线只有一个引力锚点。多数段沿用侧方锚点（与安全区相反、离线
## 380~480px）；部分段尝试把更小的天体放进两敌之间的空白路径，只有
## 避开两侧敌人、安全区、商店和已规划天体时才采用。
func _make_route_body(prev: Vector2, dir: Vector2, leg: float, perp: Vector2,
		safe: Vector2, safe_active: bool, shop: Vector2, checkpoint: Vector2, enemy: Vector2) -> Dictionary:
	if rng.randf() < PATH_BODY_CHANCE:
		for _i in range(16):
			var t := rng.randf_range(PATH_BODY_T_MIN, PATH_BODY_T_MAX)
			var r := rng.randf_range(PATH_BODY_RADIUS_MIN, PATH_BODY_RADIUS_MAX)
			var p := prev + dir * (leg * t) + perp * rng.randf_range(-PATH_BODY_OFFSET_MAX, PATH_BODY_OFFSET_MAX)
			if _route_body_clear(p, r, safe, safe_active, shop, checkpoint, prev, enemy):
				return _body_dict(p, r, true)
	# 检查站与安全区/商店分列路线两侧；有检查站的段把侧方天体换到另一侧，
	# 避免 R280 检查站和行星表面挤在一起。普通段仍用 -perp（与安全区相反）。
	var body_perp: Vector2 = perp if checkpoint != Vector2.ZERO else -perp
	var br := rng.randf_range(BODY_RADIUS_MIN, BODY_RADIUS_MAX)
	var off: float = br + rng.randf_range(BODY_SURFACE_MIN, BODY_SURFACE_MAX)
	var bp := prev + dir * (leg * BODY_T) + body_perp * off
	return _body_dict(bp, br, false)

func _body_dict(p: Vector2, r: float, path: bool) -> Dictionary:
	return {
		"pos": p,
		"radius": r,
		"variant": rng.randi_range(1, 3),
		"chunk": Vector2i(floori(p.x / CHUNK), floori(p.y / CHUNK)),
		"path": path,
	}

## 加速天体不能挤到任何已规划节点上：安全区/商店按完整 R280 留白，
## 敌人按炮塔外壳，路线天体之间再留 BODY_PAD。
func _route_body_clear(p: Vector2, r: float, safe: Vector2, safe_active: bool, shop: Vector2,
		checkpoint: Vector2, prev: Vector2, enemy: Vector2) -> bool:
	var zone_need: float = EG.ZONE_RADIUS + r + EG.BODY_CONTENT_MARGIN
	# 只有真的会刷出来的安全区才占位；被间隔掉的安全区不强占天体空间。
	if safe_active and p.distance_to(safe) < zone_need:
		return false
	if p.distance_to(shop) < zone_need:
		return false
	if checkpoint != Vector2.ZERO and p.distance_to(checkpoint) < zone_need:
		return false
	var enemy_need: float = EG.TURRET_RADIUS + r + EG.BODY_CONTENT_MARGIN
	if p.distance_to(prev) < enemy_need or p.distance_to(enemy) < enemy_need:
		return false
	for enc in encounters:
		if bool(enc["safe_active"]) and p.distance_to(enc["safe"]) < zone_need:
			return false
		if p.distance_to(enc["shop"]) < zone_need:
			return false
		if bool(enc["has_checkpoint"]) and p.distance_to(enc["checkpoint"]) < zone_need:
			return false
		if p.distance_to(enc["enemy"]) < enemy_need:
			return false
		var ab: Dictionary = enc["body"]
		if p.distance_to(ab["pos"]) < float(ab["radius"]) + r + BODY_PAD:
			return false
	return true

func _choose_dir() -> Vector2:
	var dir := _last_dir.rotated(rng.randf_range(-MAX_TURN, MAX_TURN))
	# Hard no-backtracking: every leg must keep advancing along the main axis.
	var limit := acos(FORWARD_DOT)
	if dir.dot(forward) < FORWARD_DOT:
		dir = forward.rotated(clampf(forward.angle_to(dir), -limit, limit))
	# And it must not reverse the previous leg either.
	if dir.dot(_last_dir) < 0.15:
		dir = (_last_dir + forward).normalized()
	return dir.normalized()

func _dist_to_segment(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var l2 := ab.length_squared()
	if l2 < 0.001:
		return p.distance_to(a)
	var t := clampf((p - a).dot(ab) / l2, 0.0, 1.0)
	return p.distance_to(a + ab * t)

# ---- accessors (all keep the rolling horizon) ----

func enemy_at(index: int) -> Vector2:
	ensure_ahead(index)
	return encounters[index]["enemy"]

func safe_at(index: int) -> Vector2:
	ensure_ahead(index)
	return encounters[index]["safe"]

func shop_at(index: int) -> Vector2:
	ensure_ahead(index)
	return encounters[index]["shop"]

func safe_active_at(index: int) -> bool:
	ensure_ahead(index)
	return bool(encounters[index]["safe_active"])

func checkpoint_at(index: int) -> Vector2:
	ensure_ahead(index)
	return encounters[index]["checkpoint"]

func has_checkpoint_at(index: int) -> bool:
	ensure_ahead(index)
	return bool(encounters[index]["has_checkpoint"])

## 从 from 开始找下一个检查站（滚动预生成，永远不会返回 -1）。
func next_checkpoint_from(from: int) -> int:
	var i := maxi(0, from)
	ensure_ahead(i)
	while not bool(encounters[i]["has_checkpoint"]):
		i += 1
		ensure_ahead(i)
	return i

func body_anchors() -> Array:
	var out: Array = []
	for e in encounters:
		out.append(e["body"])
	return out

func body_anchors_in_chunk(c: Vector2i) -> Array:
	var out: Array = []
	for e in encounters:
		var b: Dictionary = e["body"]
		if b["chunk"] == c:
			out.append(b)
	return out
