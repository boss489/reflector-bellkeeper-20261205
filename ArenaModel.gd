extends RefCounted
class_name ArenaModel

const SPEED := 170.0
const REFLECTED_SPEED := 200.0
const SLOT_RADIUS := 24.0
const PLATE_LIFE := 5.0
const INVULN := 0.8
const LEVELS := [
	{"name":"초승달 회랑", "x":[170.0,245.0,320.0], "lanes":[320.0,405.0,490.0]},
	{"name":"쌍고리 전당", "x":[215.0,310.0,175.0], "lanes":[300.0,390.0,480.0]},
	{"name":"자정의 탑", "x":[310.0,175.0,260.0], "lanes":[340.0,420.0,500.0]}
]

static func slots(level:int) -> Array:
	var data:Dictionary = LEVELS[level]
	var out:Array = []
	for i in range(3):
		out.append(Vector2(data.x[i], data.lanes[i]))
	out.append(Vector2(365, 555))
	return out

static func bells(level:int) -> Array:
	var out:Array = []
	for pos in slots(level).slice(0, 3):
		out.append(pos + Vector2(0, -136))
	return out

static func reflect(v:Vector2, n:Vector2) -> Vector2:
	return (v - 2.0 * v.dot(n) * n).normalized() * REFLECTED_SPEED

static func segment_hit(a:Vector2, b:Vector2, center:Vector2, radius:float) -> bool:
	var d := b-a
	var t:float = clampf((center-a).dot(d) / maxf(d.length_squared(), 0.00001), 0.0, 1.0)
	return (a+d*t).distance_to(center) <= radius

static func bell_result(expected:int, struck:int) -> int:
	return expected + 1 if struck == expected else expected

static func damage(health:int, invuln:float) -> int:
	return health - 1 if invuln <= 0.0 else health

static func planned_route(level:int, index:int) -> bool:
	var slot:Vector2 = slots(level)[index]
	var bell:Vector2 = bells(level)[index]
	var origin := Vector2(32, slot.y)
	var bounced := reflect(Vector2.RIGHT * SPEED, Vector2(1, 1).normalized())
	return segment_hit(origin, slot, slot, 10.0) and segment_hit(slot, slot+bounced*1.0, bell, 17.0)
