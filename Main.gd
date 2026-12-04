extends Node2D

const Model = preload("res://ArenaModel.gd")
const FONT = preload("res://assets/NotoSansKR.ttf")
const BG := Color("101d30")
const PANEL := Color("1c3044")
const GOLD := Color("f8ca75")
const IVORY := Color("f5e9d1")
const TEAL := Color("7dd4cf")
const CORAL := Color("fa927e")
const SAVE := "user://bellkeeper.cfg"
const HUD_FONT_SIZE := 22
const HINT_FONT_SIZE := 21
const SMALL_FONT_SIZE := 20
var state := "title"
var level := 0
var target := 0
var health := 3
var elapsed := 0.0
var spawn_clock := 0.0
var invuln := 0.0
var plate := -1
var plate_life := 0.0
var shots:Array = []
var player := Vector2(235, 565)
var destination := Vector2.ZERO
var touch_direction := Vector2.ZERO
var touch_active := false
var best := 0
var unlocked := 0
var mute := false
var no_timer := false
var reduced_flash := false
var effects:Array = []
var sfx:Dictionary = {}
var audio:AudioStreamPlayer
var input_pulse := false
var last_touch := false

func _ready() -> void:
	load_save()
	build_audio()
	queue_redraw()

func load_save() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE) == OK:
		best = int(cfg.get_value("progress", "best", 0))
		unlocked = clampi(int(cfg.get_value("progress", "unlocked", 0)), 0, 2)
		mute = bool(cfg.get_value("settings", "mute", false))
		no_timer = bool(cfg.get_value("settings", "no_timer", false))
		reduced_flash = bool(cfg.get_value("settings", "reduced_flash", false))

func save_game() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("progress", "best", best)
	cfg.set_value("progress", "unlocked", unlocked)
	cfg.set_value("settings", "mute", mute)
	cfg.set_value("settings", "no_timer", no_timer)
	cfg.set_value("settings", "reduced_flash", reduced_flash)
	cfg.save(SAVE)

func build_audio() -> void:
	audio = AudioStreamPlayer.new()
	add_child(audio)
	for kind in ["bell", "place", "hurt", "fizzle", "win"]:
		var wav := AudioStreamWAV.new()
		wav.format = AudioStreamWAV.FORMAT_16_BITS
		wav.mix_rate = 22050
		wav.stereo = false
		var samples := PackedByteArray()
		var duration := 0.42 if kind == "bell" or kind == "win" else 0.14
		for i in range(int(22050*duration)):
			var t := float(i)/22050.0
			var freq := 660.0 if kind == "bell" else (880.0 if kind == "win" else (330.0 if kind == "place" else 145.0))
			var wave := sin(TAU * freq * t) + 0.33 * sin(TAU * freq * 2.01 * t)
			var decay := pow(1.0-t/duration, 2.2)
			var val := int(clampf(wave * decay * 9000.0, -32760.0, 32760.0))
			samples.append(val & 255)
			samples.append((val >> 8) & 255)
		wav.data = samples
		sfx[kind] = wav

func sound(kind:String) -> void:
	if not mute:
		audio.stream = sfx[kind]
		audio.play()

func begin_game() -> void:
	level = 0
	health = 3
	elapsed = 0.0
	start_level()

func start_level() -> void:
	state = "play"
	target = 0
	spawn_clock = 0.0
	invuln = 0.0
	plate = -1
	plate_life = 0.0
	shots.clear()
	effects.clear()
	player = Vector2(235, 565)
	destination = Vector2.ZERO
	queue_redraw()

func finish_level() -> void:
	shots.clear()
	plate = -1
	unlocked = maxi(unlocked, mini(level+1, 2))
	best = maxi(best, int(1000.0 - elapsed*5.0) + health*150)
	save_game()
	if level == 2:
		state = "win"
		sound("win")
	else:
		state = "interlude"
		sound("bell")

func lose() -> void:
	state = "fail"
	shots.clear()
	plate = -1
	sound("hurt")

func install_plate() -> void:
	if state != "play": return
	var available:Array = Model.slots(level)
	var nearest := -1
	var closest := 999.0
	for i in range(available.size()):
		var d:float = player.distance_to(available[i])
		if d < closest:
			closest = d
			nearest = i
	if closest <= Model.SLOT_RADIUS + 10.0:
		plate = nearest
		plate_life = Model.PLATE_LIFE
		effects.append({"pos":available[nearest], "age":0.0, "type":"place"})
		sound("place")
	else:
		effects.append({"pos":player, "age":0.0, "type":"hint"})

func _physics_process(dt:float) -> void:
	if state != "play":
		queue_redraw()
		return
	elapsed += dt
	if not no_timer and elapsed >= 90.0:
		lose()
		return
	invuln = maxf(0.0, invuln-dt)
	plate_life -= dt
	if plate_life <= 0.0: plate = -1
	var dir := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if Input.is_key_pressed(KEY_A): dir.x -= 1
	if Input.is_key_pressed(KEY_D): dir.x += 1
	if Input.is_key_pressed(KEY_W): dir.y -= 1
	if Input.is_key_pressed(KEY_S): dir.y += 1
	if touch_active: dir = touch_direction
	if dir.length() > 0.05:
		destination = Vector2.ZERO
		player += dir.normalized()*225.0*dt
	elif destination != Vector2.ZERO:
		var delta:Vector2 = destination-player
		if delta.length() > 4.0: player += delta.normalized()*225.0*dt
		else: destination = Vector2.ZERO
	player.x = clampf(player.x, 30.0, 450.0)
	player.y = clampf(player.y, 260.0, 594.0)
	if input_pulse or Input.is_key_pressed(KEY_SPACE) and not last_touch:
		install_plate()
		last_touch = true
	if not Input.is_key_pressed(KEY_SPACE): last_touch = false
	input_pulse = false
	spawn_clock += dt
	if spawn_clock >= 0.9 and shots.size() < 2:
		spawn_clock = 0.0
		var lane:Vector2 = Model.slots(level)[target]
		shots.append({"pos":Vector2(32, lane.y), "vel":Vector2.RIGHT*Model.SPEED, "reflected":false, "age":0.0})
	for j in range(shots.size()-1, -1, -1):
		var shot:Dictionary = shots[j]
		var old:Vector2 = shot.pos
		var next:Vector2 = old+shot.vel*dt
		shot.age += dt
		var gone := false
		# Fixed precedence: plate, bell, arena bounds, then player.
		if not shot.reflected and plate >= 0 and Model.segment_hit(old, next, Model.slots(level)[plate], 11.0):
			shot.vel = Model.reflect(shot.vel, Vector2(1, 1).normalized())
			shot.reflected = true
			next = Model.slots(level)[plate] + shot.vel*dt
			plate = -1
			effects.append({"pos":next, "age":0.0, "type":"bounce"})
			sound("place")
		for b in range(3):
			if Model.segment_hit(old if not shot.reflected else shot.pos, next, Model.bells(level)[b], 18.0):
				gone = true
				if b == target:
					target = Model.bell_result(target, b)
					effects.append({"pos":Model.bells(level)[b], "age":0.0, "type":"bell"})
					sound("bell")
				else:
					effects.append({"pos":Model.bells(level)[b], "age":0.0, "type":"hint"})
					sound("fizzle")
				break
		if next.x < 10 or next.x > 470 or next.y < 105 or next.y > 610 or shot.age > 5.0:
			gone = true
		if not gone and invuln <= 0.0 and Model.segment_hit(old, next, player, 17.0):
			health = Model.damage(health, invuln)
			invuln = Model.INVULN
			effects.append({"pos":player, "age":0.0, "type":"hurt"})
			sound("hurt")
			gone = true
		if gone: shots.remove_at(j)
		else: shot.pos = next
	for j in range(effects.size()-1, -1, -1):
		effects[j].age += dt
		if effects[j].age > 0.5: effects.remove_at(j)
	if health <= 0: lose()
	elif target >= 3: finish_level()
	queue_redraw()

func _input(event:InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_SPACE or event.keycode == KEY_ENTER:
			if state == "play": input_pulse = true
			elif state == "title": state = "tutorial"
			elif state == "tutorial" or state == "fail" or state == "win": begin_game()
			elif state == "interlude": level += 1; start_level()
		if event.keycode == KEY_R and state in ["play", "fail", "win", "interlude"]: begin_game()
	if event is InputEventScreenTouch:
		if event.pressed:
			pointer_down(event.position)
		else:
			touch_active = false
	if event is InputEventScreenDrag and touch_active:
		touch_direction = (event.position-Vector2(105, 704)).limit_length(45)/45.0
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		pointer_down(event.position)
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		touch_active = false
	queue_redraw()

func pointer_down(p:Vector2) -> void:
	if state == "title":
		if p.y > 470 and p.y < 610: state = "tutorial"
		elif p.y > 620: mute = not mute; save_game()
	elif state == "tutorial":
		if p.y > 620: begin_game()
	elif state == "interlude":
		if p.y > 610: level += 1; start_level()
	elif state == "fail" or state == "win":
		if p.y > 585: begin_game()
	elif state == "play":
		if p.y > 625:
			if p.x > 310: input_pulse = true
			else:
				touch_active = true
				touch_direction = (p-Vector2(105, 704)).limit_length(45)/45.0
		elif p.y < 78:
			if p.x > 350: state = "settings"
		else:
			destination = p
	elif state == "settings":
		if p.y < 240: mute = not mute
		elif p.y < 340: reduced_flash = not reduced_flash
		elif p.y < 440: no_timer = not no_timer
		else: state = "play"
		save_game()

func text(s:String, at:Vector2, size:int=20, color:Color=IVORY, centered:bool=true) -> void:
	var x := at.x
	if centered: x -= FONT.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x*0.5
	draw_string(FONT, Vector2(x, at.y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)

func box(r:Rect2, color:Color=PANEL, border:Color=TEAL) -> void:
	draw_rect(r, color, true)
	draw_rect(r, border, false, 2.0)

func button(label:String, r:Rect2, fill:Color=GOLD) -> void:
	box(r, fill, IVORY)
	text(label, r.get_center()+Vector2(0, 8), 22, BG)

func _draw() -> void:
	draw_rect(Rect2(0, 0, 480, 800), BG)
	for i in range(9):
		var y := float(i)*93.0
		draw_arc(Vector2(240, y), 215, 0, PI, 48, Color("29465a", 0.24), 1.0)
	for i in range(16):
		var x := float(i*71 % 470)+5.0
		var y := float(i*113 % 590)+12.0
		draw_circle(Vector2(x,y), 1.3, Color("e5d7b2",0.43))
	if state == "title": draw_title()
	elif state == "tutorial": draw_tutorial()
	elif state == "play" or state == "settings":
		draw_play()
		if state == "settings": draw_settings()
	elif state == "interlude": draw_end(false, false)
	elif state == "fail": draw_end(false, true)
	elif state == "win": draw_end(true, false)

func draw_logo(at:Vector2) -> void:
	for i in range(3):
		draw_arc(at, 49+i*18, PI*0.15, PI*0.85, 32, Color(GOLD, 0.55-i*0.13), 3.0)
	draw_colored_polygon(PackedVector2Array([at+Vector2(-36,4),at+Vector2(36,4),at+Vector2(25,38),at+Vector2(-25,38)]), GOLD)
	draw_circle(at+Vector2(0,40), 7, CORAL)

func draw_title() -> void:
	text("MIDNIGHT / CHIMEKEEPER", Vector2(240,91), SMALL_FONT_SIZE, TEAL)
	draw_logo(Vector2(240,207))
	text("반사 종지기", Vector2(240,349), 48, IVORY)
	text("빛을 꺾어, 세 번의 종을 깨워라", Vector2(240,397), HINT_FONT_SIZE, TEAL)
	text("세 회랑 · 순서대로 울리는 종 · 하나의 판", Vector2(240,442), SMALL_FONT_SIZE, IVORY)
	button("시작하기  ›", Rect2(75,493,330,73))
	text("최고 기록  %d" % best, Vector2(240,617), SMALL_FONT_SIZE, GOLD)
	text("소리  %s   ·   눌러서 전환" % ("끔" if mute else "켬"), Vector2(240,680), SMALL_FONT_SIZE, TEAL)
	text("WASD / 방향키 · Space / 터치", Vector2(240,755), SMALL_FONT_SIZE)

func draw_tutorial() -> void:
	text("HOW TO PLAY  /  조작 안내", Vector2(240,91), 22, TEAL)
	box(Rect2(29,127,422,455))
	text("01   움직여 슬롯에 다가가세요", Vector2(240,196), 22)
	text("WASD · 방향키 · 터치 / 방향 패드", Vector2(240,225), SMALL_FONT_SIZE, TEAL)
	for i in range(3):
		draw_circle(Vector2(145+i*95,299), 25, GOLD if i == 0 else PANEL)
		text(str(i+1), Vector2(145+i*95,308), 23, BG if i == 0 else IVORY)
	text("02   숫자 순서대로 종을 울려요", Vector2(240,369), 22)
	text("공이 오기 전에 판을 설치하세요", Vector2(240,402), SMALL_FONT_SIZE, TEAL)
	text("Space / Enter 또는 하단 설치 버튼", Vector2(240,438), SMALL_FONT_SIZE)
	text("판은 한 번 반사하거나 5초 후 사라져요", Vector2(240,489), SMALL_FONT_SIZE, GOLD)
	text("체력 3 · 제한 90초 (설정에서 해제)", Vector2(240,543), SMALL_FONT_SIZE)
	button("회랑으로  ›", Rect2(50,628,380,76))

func draw_play() -> void:
	var slots:Array = Model.slots(level)
	var bells:Array = Model.bells(level)
	text("%02d  /  %s" % [level+1, Model.LEVELS[level].name], Vector2(25,35), HUD_FONT_SIZE, TEAL, false)
	text("설정", Vector2(429,35), HUD_FONT_SIZE, IVORY)
	text("♥ %d" % health, Vector2(27,73), HUD_FONT_SIZE, CORAL, false)
	text("종  %d / 3" % target, Vector2(240,73), HUD_FONT_SIZE, GOLD)
	text("∞" if no_timer else "%02d" % maxi(0, 90-int(elapsed)), Vector2(439,73), HUD_FONT_SIZE, TEAL)
	box(Rect2(15,95,450,519), Color("14283c"), Color("4d7881"))
	for i in range(3):
		var lane:Vector2 = slots[i]
		var bell:Vector2 = bells[i]
		draw_line(Vector2(36,lane.y), Vector2(446,lane.y), Color("476476",0.46), 2.0)
		draw_dashed_line(Vector2(32,lane.y), lane, Color(GOLD, 0.4), 2.0, 9)
		draw_dashed_line(lane, bell, Color(TEAL,0.37), 2.0, 9)
		var color := TEAL if i < target else (GOLD if i == target else Color("82929a"))
		if i == target:
			draw_arc(bell, 34+3*sin(elapsed*4), 0, TAU, 42, Color(GOLD,0.65), 2.0)
		draw_circle(bell, 22, color)
		draw_arc(bell, 22, 0, TAU, 35, IVORY, 2)
		text(str(i+1), bell+Vector2(0,8), 23, BG)
	for i in range(slots.size()):
		var p:Vector2 = slots[i]
		draw_circle(p, 25, Color("354e5f"))
		draw_arc(p, 24, 0, TAU, 24, GOLD if i == target else Color("6b8b94"), 2)
		draw_line(p+Vector2(-12,12), p+Vector2(12,-12), CORAL if i == plate else Color("a1b7bd"), 6 if i == plate else 3)
		if i == plate:
			draw_arc(p, 30, -PI/2, -PI/2 + TAU*(plate_life/5.0), 24, CORAL, 3)
	for shot in shots:
		var pos:Vector2 = shot.pos
		draw_circle(pos, 13, Color(GOLD,0.20))
		draw_circle(pos, 7, GOLD)
		draw_circle(pos+Vector2(-2,-2), 2, IVORY)
	for fx in effects:
		var age:float = fx.age
		var fc := TEAL if fx.type == "bell" else (CORAL if fx.type == "hurt" else GOLD)
		draw_arc(fx.pos, 10+age*80, 0, TAU, 32, Color(fc, 0.8-age), 3.0)
	if invuln <= 0 or int(elapsed*12)%2 == 0 or reduced_flash:
		draw_circle(player, 17, Color("304d61"))
		draw_colored_polygon(PackedVector2Array([player+Vector2(0,-20),player+Vector2(16,12),player+Vector2(0,19),player+Vector2(-16,12)]), TEAL)
		draw_circle(player+Vector2(0,-7), 8, IVORY)
		draw_circle(player+Vector2(3,-8), 2, BG)
	if invuln > 0: draw_arc(player,24,0,TAU,32,CORAL,2)
	text("%d번 종 줄로 이동 · 판 설치" % (target+1), Vector2(240,633), HINT_FONT_SIZE, IVORY)
	box(Rect2(16,637,186,142), PANEL, Color("587985"))
	draw_circle(Vector2(105,705), 46, Color("2d4c5b"))
	for offset in [Vector2(0,-31),Vector2(31,0),Vector2(0,31),Vector2(-31,0)]:
		draw_circle(Vector2(105,705)+offset, 12, TEAL)
	button("판 설치", Rect2(300,645,164,115), CORAL)

func draw_settings() -> void:
	draw_rect(Rect2(0,0,480,800), Color(0,0,0,0.76))
	box(Rect2(28,119,424,512))
	text("설정  /  SETTINGS", Vector2(240,173), 27, GOLD)
	text("소리: %s" % ("끔" if mute else "켬"), Vector2(240,216), 22)
	text("점멸 줄이기: %s" % ("켬" if reduced_flash else "끔"), Vector2(240,312), 22)
	text("90초 제한: %s" % ("해제" if no_timer else "사용"), Vector2(240,411), 22)
	button("돌아가기", Rect2(65,506,350,75))

func draw_end(won:bool, failed:bool) -> void:
	draw_logo(Vector2(240,191))
	var title := "모든 종이 깨어났어요" if won else ("등불이 꺼졌어요" if failed else "회랑을 통과했어요")
	text(title, Vector2(240,346), 33, GOLD)
	text("회랑 %d / 3    ·    울린 종 %d / 3" % [level+1,target], Vector2(240,408), 20)
	text("남은 체력 %d    ·    %d초" % [health,int(elapsed)], Vector2(240,454), SMALL_FONT_SIZE, TEAL)
	if won: text("최고 기록   %d" % best, Vector2(240,504), 21, GOLD)
	if failed: text("가까이서 판을 놓고 공을 피하세요", Vector2(240,510), SMALL_FONT_SIZE, CORAL)
	button("처음부터" if failed or won else "다음 회랑  ›", Rect2(45,619,390,78))
	text("R로 즉시 다시 시작", Vector2(240,742), SMALL_FONT_SIZE, TEAL)
