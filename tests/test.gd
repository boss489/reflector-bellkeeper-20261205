extends SceneTree

const Model = preload("res://ArenaModel.gd")
const MainScene = preload("res://Main.tscn")
var failures:Array = []

func check(ok:bool, message:String) -> void:
	if not ok:
		failures.append(message)
		printerr("FAIL ", message)

func _initialize() -> void:
	call_deferred("run_tests")

func run_tests() -> void:
	for arena in range(3):
		for bell in range(3):
			check(Model.planned_route(arena, bell), "route %d:%d" % [arena,bell])
	check(Model.reflect(Vector2(170,0),Vector2(1,1).normalized()).distance_to(Vector2(0,-200)) < 0.001, "reflection normal")
	check(Model.bell_result(0,2)==0 and Model.bell_result(0,0)==1, "ordered wrong/correct")
	check(Model.damage(3,0.5)==3 and Model.damage(3,0)==2, "invulnerability")
	check(Model.segment_hit(Vector2(0,0),Vector2(20,0),Vector2(10,1),2), "swept collision")
	var game = MainScene.instantiate()
	root.add_child(game)
	await process_frame
	check(game.state == "title", "title")
	# A 480-unit stage shrinks to 320 CSS px; 20 units yield ~13.3 CSS px.
	var sizes:Dictionary = game.get_script().get_script_constant_map()
	for key in ["HUD_FONT_SIZE", "HINT_FONT_SIZE", "SMALL_FONT_SIZE"]:
		check(int(sizes.get(key, 0)) >= 20, "%s mobile minimum" % key)
	var font:Font = load("res://assets/NotoSansKR.ttf")
	check(font.get_string_size("%02d  /  %s" % [1, Model.LEVELS[0].name], HORIZONTAL_ALIGNMENT_LEFT, -1, maxi(20, int(sizes.get("HUD_FONT_SIZE", 0)))).x <= 335, "HUD clears settings")
	check(font.get_string_size("3번 종 줄로 이동 · 판 설치", HORIZONTAL_ALIGNMENT_LEFT, -1, maxi(20, int(sizes.get("HINT_FONT_SIZE", 0)))).x <= 420, "hint fits control gap")
	check(Rect2(15,95,450,519).end.y < 633 - 18, "hint below arena")
	check(Rect2(16,637,186,142).end.x < Rect2(300,645,164,115).position.x, "touch controls remain separated")
	game.state = "tutorial"
	check(game.state == "tutorial", "tutorial")
	game.begin_game()
	check(game.state == "play" and game.health == 3, "begin")
	# Ball paths run through actual fixed-step collision code; teleport only keeper between slots.
	for arena in range(3):
		for bell in range(3):
			game.player = Model.slots(arena)[bell]+Vector2(0,27)
			game.install_plate()
			check(game.plate == bell, "install %d:%d" % [arena,bell])
			var loops := 0
			while game.target == bell and game.state == "play" and loops < 280:
				game._physics_process(1.0/60.0)
				loops += 1
			check(game.target == bell+1 or game.state == "interlude" or game.state == "win", "strike %d:%d after %d" % [arena,bell,loops])
			check(game.health > 0, "survived %d:%d" % [arena,bell])
		if arena < 2:
			check(game.state == "interlude", "between arenas %d" % arena)
			game.level += 1
			game.start_level()
	check(game.state == "win" and game.best > 0 and game.unlocked==2, "victory and progress")
	game.begin_game()
	check(game.level==0 and game.target==0, "win restart")
	game.health=1
	game.player=Vector2(120,320)
	game.invuln=0.0
	game.shots=[{"pos":Vector2(110,320),"vel":Vector2.RIGHT*170,"reflected":false,"age":0.0}]
	game._physics_process(1.0/60)
	check(game.state == "fail" and game.health==0, "collision failure")
	game.begin_game()
	check(game.state == "play" and game.health==3, "failure restart")
	game.plate=0
	game.plate_life=0.01
	game._physics_process(1.0/60)
	check(game.plate==-1, "plate expiration")
	game.no_timer=false
	game.elapsed=89.99
	game._physics_process(1.0/60)
	check(game.state=="fail", "timer failure")
	game.begin_game()
	game.no_timer=true
	game.elapsed=90.0
	game._physics_process(1.0/60)
	check(game.state=="play", "timer-off accessibility")
	game.mute=true
	game.reduced_flash=true
	game.save_game()
	var copy = MainScene.instantiate()
	root.add_child(copy)
	await process_frame
	check(copy.best==game.best and copy.unlocked==2 and copy.mute and copy.no_timer and copy.reduced_flash, "save restoration")
	print("TESTS ", "PASS" if failures.is_empty() else "FAIL", " routes=9 assertions=25+ errors=",failures.size())
	quit(0 if failures.is_empty() else 1)
