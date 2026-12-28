extends PanelContainer

signal closed

const INTERVALS := [
	{"id": "m2", "name": "小二度", "semi": 1, "min_tier": 2},
	{"id": "M2", "name": "大二度", "semi": 2, "min_tier": 1},
	{"id": "m3", "name": "小三度", "semi": 3, "min_tier": 1},
	{"id": "M3", "name": "大三度", "semi": 4, "min_tier": 1},
	{"id": "P4", "name": "纯四度", "semi": 5, "min_tier": 1},
	{"id": "TT", "name": "增四/减五", "semi": 6, "min_tier": 3},
	{"id": "P5", "name": "纯五度", "semi": 7, "min_tier": 1},
	{"id": "m6", "name": "小六度", "semi": 8, "min_tier": 3},
	{"id": "M6", "name": "大六度", "semi": 9, "min_tier": 2},
	{"id": "m7", "name": "小七度", "semi": 10, "min_tier": 4},
	{"id": "M7", "name": "大七度", "semi": 11, "min_tier": 4},
	{"id": "P8", "name": "纯八度", "semi": 12, "min_tier": 1}
]

const CHORDS := [
	{"id": "maj", "name": "大三和弦", "offs": [0, 4, 7], "min_tier": 1},
	{"id": "min", "name": "小三和弦", "offs": [0, 3, 7], "min_tier": 1},
	{"id": "dim", "name": "减三和弦", "offs": [0, 3, 6], "min_tier": 2},
	{"id": "aug", "name": "增三和弦", "offs": [0, 4, 8], "min_tier": 2},
	{"id": "dom7", "name": "属七和弦", "offs": [0, 4, 7, 10], "min_tier": 3},
	{"id": "maj7", "name": "大七和弦", "offs": [0, 4, 7, 11], "min_tier": 3},
	{"id": "min7", "name": "小七和弦", "offs": [0, 3, 7, 10], "min_tier": 3}
]

const SCALES := [
	{"id": "major", "name": "自然大调", "offs": [0, 2, 4, 5, 7, 9, 11, 12], "min_tier": 1},
	{"id": "nat_minor", "name": "自然小调", "offs": [0, 2, 3, 5, 7, 8, 10, 12], "min_tier": 1},
	{"id": "harm_minor", "name": "和声小调", "offs": [0, 2, 3, 5, 7, 8, 11, 12], "min_tier": 2},
	{"id": "dorian", "name": "多利亚调式", "offs": [0, 2, 3, 5, 7, 9, 10, 12], "min_tier": 2}
]

const MODES := ["interval", "chord", "scale"]
const MODE_NAMES := {"interval": "音程辨识", "chord": "和弦性质", "scale": "音阶调式"}

var _mode_idx := 0
var _current_q: Dictionary = {}
var _current_root := 60
var _q_start_ms := 0
var _answered := false

var _stats_label: Label
var _prompt_label: Label
var _feedback_label: Label
var _options_grid: GridContainer
var _mode_btn: Button

func _ready() -> void:
	_build_ui()
	_next_question()

func _build_ui() -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.11, 0.17, 0.94)
	style.set_corner_radius_all(24)
	style.set_content_margin_all(28)
	add_theme_stylebox_override("panel", style)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 16)
	add_child(vbox)

	var header := HBoxContainer.new()
	vbox.add_child(header)

	var title := Label.new()
	title.text = "音乐房 · 视唱练耳 (EarMaster 自适应)"
	title.add_theme_font_size_override("font_size", 32)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)

	var close_btn := Button.new()
	close_btn.text = "返回"
	close_btn.custom_minimum_size = Vector2(140, 64)
	close_btn.pressed.connect(func(): AudioSynth.stop_all(); closed.emit())
	header.add_child(close_btn)

	_stats_label = Label.new()
	_stats_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_stats_label.add_theme_font_size_override("font_size", 24)
	_stats_label.add_theme_color_override("font_color", Color(0.62, 0.86, 0.98))
	vbox.add_child(_stats_label)

	var ctrl_row := HBoxContainer.new()
	ctrl_row.add_theme_constant_override("separation", 12)
	vbox.add_child(ctrl_row)

	_mode_btn = Button.new()
	_mode_btn.text = "模块：音程辨识 (点此切换)"
	_mode_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_mode_btn.custom_minimum_size = Vector2(0, 72)
	_mode_btn.pressed.connect(_cycle_mode)
	ctrl_row.add_child(_mode_btn)

	var replay_btn := Button.new()
	replay_btn.text = "重听钢琴音"
	replay_btn.custom_minimum_size = Vector2(220, 72)
	replay_btn.pressed.connect(_play_current_audio)
	ctrl_row.add_child(replay_btn)

	_prompt_label = Label.new()
	_prompt_label.add_theme_font_size_override("font_size", 28)
	vbox.add_child(_prompt_label)

	_options_grid = GridContainer.new()
	_options_grid.columns = 2
	_options_grid.add_theme_constant_override("h_separation", 14)
	_options_grid.add_theme_constant_override("v_separation", 14)
	vbox.add_child(_options_grid)

	# 迷你参考钢琴键盘（可点击试音对照）
	var kb_row := HBoxContainer.new()
	kb_row.add_theme_constant_override("separation", 4)
	vbox.add_child(kb_row)
	var white_notes := [
		{"n": "C", "m": 60}, {"n": "D", "m": 62}, {"n": "E", "m": 64}, {"n": "F", "m": 65},
		{"n": "G", "m": 67}, {"n": "A", "m": 69}, {"n": "B", "m": 71}, {"n": "C5", "m": 72}
	]
	for wn in white_notes:
		var kbtn := Button.new()
		kbtn.text = wn["n"]
		kbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		kbtn.custom_minimum_size = Vector2(0, 68)
		kbtn.pressed.connect(func(): AudioSynth.play_note(int(wn["m"]), 0.5))
		kb_row.add_child(kbtn)

	_feedback_label = Label.new()
	_feedback_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_feedback_label.add_theme_font_size_override("font_size", 25)
	vbox.add_child(_feedback_label)

	var next_btn := Button.new()
	next_btn.text = "下一题"
	next_btn.custom_minimum_size = Vector2(0, 74)
	next_btn.pressed.connect(_next_question)
	vbox.add_child(next_btn)

func _cycle_mode() -> void:
	_mode_idx = (_mode_idx + 1) % MODES.size()
	var m: String = MODES[_mode_idx]
	_mode_btn.text = "模块：%s (点此切换)" % MODE_NAMES[m]
	_next_question()

func _get_active_pool() -> Array:
	var tier := int(AdaptiveEngine.profile["ear_training"]["tier"])
	var m: String = MODES[_mode_idx]
	var src: Array = INTERVALS if m == "interval" else (CHORDS if m == "chord" else SCALES)
	var pool: Array = []
	for item in src:
		if int(item["min_tier"]) <= max(2, tier):
			pool.append(item)
	return pool

func _next_question() -> void:
	_answered = false
	var pet := GameState.get_active_pet()
	_feedback_label.text = "%s 正竖起耳朵在钢琴旁陪你一起听..." % pet["name"]
	_feedback_label.add_theme_color_override("font_color", Color(0.86, 0.89, 0.94))

	var pool := _get_active_pool()
	_current_q = AdaptiveEngine.pick_weighted_item("ear_training", pool)
	_current_root = randi_range(55, 67)
	_q_start_ms = Time.get_ticks_msec()

	var m: String = MODES[_mode_idx]
	_prompt_label.text = "听辨以下%s：" % MODE_NAMES[m]

	var choices: Array = [_current_q]
	var shuffled := pool.duplicate()
	shuffled.shuffle()
	for item in shuffled:
		if choices.size() >= 4:
			break
		if item["id"] != _current_q["id"]:
			choices.append(item)
	choices.shuffle()

	for child in _options_grid.get_children():
		child.queue_free()

	for ch in choices:
		var btn := Button.new()
		btn.text = ch["name"]
		btn.custom_minimum_size = Vector2(0, 82)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.add_theme_font_size_override("font_size", 28)
		btn.pressed.connect(_on_answer.bind(ch))
		_options_grid.add_child(btn)

	_refresh_stats()
	_play_current_audio()

func _play_current_audio() -> void:
	if _current_q.is_empty():
		return
	var m: String = MODES[_mode_idx]
	if m == "interval":
		var harmonic := int(AdaptiveEngine.profile["ear_training"]["tier"]) >= 3
		AudioSynth.play_interval(_current_root, int(_current_q["semi"]), harmonic)
	elif m == "chord":
		AudioSynth.play_chord(_current_root, _current_q["offs"], true)
	else:
		AudioSynth.play_scale(_current_root, _current_q["offs"])

func _on_answer(chosen: Dictionary) -> void:
	if _answered:
		return
	_answered = true
	var elapsed := Time.get_ticks_msec() - _q_start_ms
	var ok: bool = chosen["id"] == _current_q["id"]
	AdaptiveEngine.record_attempt("ear_training", _current_q["id"], ok, elapsed, chosen["id"])

	if ok:
		var res := GameState.reward_activity(18, 2, 10)
		var extra := " 宠物升级啦！" if res["leveled_up"] else ""
		_feedback_label.text = "答对了！正是【%s】(+18 经验, +10 贝壳)%s" % [_current_q["name"], extra]
		_feedback_label.add_theme_color_override("font_color", Color(0.45, 0.92, 0.62))
	else:
		_feedback_label.text = "正确答案是【%s】（已提高权重，后续专项巩固）" % _current_q["name"]
		_feedback_label.add_theme_color_override("font_color", Color(0.98, 0.55, 0.50))
	_refresh_stats()

func _refresh_stats() -> void:
	var labels := {}
	for arr in [INTERVALS, CHORDS, SCALES]:
		for it in arr:
			labels[it["id"]] = it["name"]
	_stats_label.text = AdaptiveEngine.get_weakness_summary("ear_training", labels)
