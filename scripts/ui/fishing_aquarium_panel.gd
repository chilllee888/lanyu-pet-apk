extends PanelContainer

signal closed

const OCEAN_POOL := [
	{"name": "眼斑小丑鱼", "en": "Ocellaris Clownfish", "min_cm": 7.0, "max_cm": 11.0, "rarity": "常见"},
	{"name": "蓝倒吊", "en": "Regal Blue Tang", "min_cm": 14.0, "max_cm": 22.0, "rarity": "稀有"},
	{"name": "黄高鳍刺尾鱼", "en": "Yellow Tang", "min_cm": 12.0, "max_cm": 18.0, "rarity": "常见"},
	{"name": "线纹海马", "en": "Lined Seahorse", "min_cm": 10.0, "max_cm": 15.0, "rarity": "稀有"},
	{"name": "蓝点魔鬼鱼", "en": "Bluespotted Ribbontail Ray", "min_cm": 30.0, "max_cm": 48.0, "rarity": "珍稀"},
	{"name": "黑鳍礁鲨（幼体）", "en": "Blacktip Reef Shark", "min_cm": 65.0, "max_cm": 95.0, "rarity": "史诗"}
]

var _fishing_active := false
var _cursor := 0.0
var _dir := 1.0
var _bar: ProgressBar
var _fish_btn: Button
var _result_label: Label
var _aqua_list: VBoxContainer
var _water_label: Label

func _ready() -> void:
	_build_ui()
	_refresh_aquarium()

func _build_ui() -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.12, 0.19, 0.94)
	style.set_corner_radius_all(24)
	style.set_content_margin_all(28)
	add_theme_stylebox_override("panel", style)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 16)
	add_child(vbox)

	var header := HBoxContainer.new()
	vbox.add_child(header)

	var title := Label.new()
	title.text = "海边钓鱼码头 & 真实海洋水族馆"
	title.add_theme_font_size_override("font_size", 32)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)

	var close_btn := Button.new()
	close_btn.text = "返回"
	close_btn.custom_minimum_size = Vector2(140, 64)
	close_btn.pressed.connect(func(): closed.emit())
	header.add_child(close_btn)

	# 钓鱼小游戏区
	var fish_hint := Label.new()
	fish_hint.text = "海边抛竿：进度条游到 40~75 黄金区时点“立即收竿”！"
	fish_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	fish_hint.add_theme_font_size_override("font_size", 24)
	vbox.add_child(fish_hint)

	_bar = ProgressBar.new()
	_bar.min_value = 0
	_bar.max_value = 100
	_bar.custom_minimum_size = Vector2(0, 42)
	vbox.add_child(_bar)

	_fish_btn = Button.new()
	_fish_btn.text = "抛竿钓鱼"
	_fish_btn.custom_minimum_size = Vector2(0, 76)
	_fish_btn.pressed.connect(_on_fish_btn)
	vbox.add_child(_fish_btn)

	_result_label = Label.new()
	_result_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_result_label.add_theme_font_size_override("font_size", 25)
	_result_label.add_theme_color_override("font_color", Color(0.62, 0.90, 0.98))
	_result_label.text = "钓到的真实海洋生物会自动送入右侧玻璃海洋馆。"
	vbox.add_child(_result_label)

	# 水族馆状态与清单
	var aq_bar := HBoxContainer.new()
	aq_bar.add_theme_constant_override("separation", 12)
	vbox.add_child(aq_bar)

	_water_label = Label.new()
	_water_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_water_label.add_theme_font_size_override("font_size", 24)
	aq_bar.add_child(_water_label)

	var clean_btn := Button.new()
	clean_btn.text = "换水 / 喂食"
	clean_btn.custom_minimum_size = Vector2(210, 62)
	clean_btn.pressed.connect(func():
		GameState.data["aquarium"]["water_quality"] = 100
		GameState.reward_activity(10, 1, 6)
		_result_label.text = "水族馆水质清澈度恢复 100%，鱼群开心游过来了！"
		_refresh_aquarium()
	)
	aq_bar.add_child(clean_btn)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 340)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(scroll)

	_aqua_list = VBoxContainer.new()
	_aqua_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_aqua_list.add_theme_constant_override("separation", 10)
	scroll.add_child(_aqua_list)

func _on_fish_btn() -> void:
	if not _fishing_active:
		_fishing_active = true
		_cursor = 10.0
		_dir = 1.0
		_fish_btn.text = "鱼咬钩了！立即收竿！"
		_result_label.text = "看准 40~75 区间迅速点击收竿！"
	else:
		_fishing_active = false
		_fish_btn.text = "再次抛竿钓鱼"
		if _cursor >= 40.0 and _cursor <= 75.0:
			var sp: Dictionary = OCEAN_POOL[randi() % OCEAN_POOL.size()]
			var sz: float = snappedf(randf_range(float(sp["min_cm"]), float(sp["max_cm"])), 0.1)
			var entry := {
				"name": sp["name"],
				"en": sp["en"],
				"size_cm": sz,
				"rarity": sp["rarity"],
				"fed": true
			}
			GameState.add_caught_fish(entry)
			_result_label.text = "上鱼成功！【%s】(%s · %.1f cm · %s) 已放入水族馆！" % [
				entry["name"], entry["en"], sz, entry["rarity"]
			]
			GameState.speak_tts(str(entry["en"]), "en")
			_refresh_aquarium()
		else:
			_result_label.text = "差一点点，鱼儿游走啦，再试一次吧！"

func _refresh_aquarium() -> void:
	var fishes: Array = GameState.data["aquarium"]["fish"]
	_water_label.text = "海洋馆收容：%d 条真实海洋生物 | 水质 %d%%" % [
		fishes.size(), int(GameState.data["aquarium"]["water_quality"])
	]
	for c in _aqua_list.get_children():
		c.queue_free()
	for idx in range(fishes.size() - 1, -1, -1):
		var f: Dictionary = fishes[idx]
		var btn := Button.new()
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.custom_minimum_size = Vector2(0, 66)
		btn.text = " [%s] %s (%s) · %.1f cm" % [f["rarity"], f["name"], f["en"], float(f["size_cm"])]
		btn.pressed.connect(func(): GameState.speak_tts(str(f["en"]), "en"))
		_aqua_list.add_child(btn)

func _process(delta: float) -> void:
	if _fishing_active:
		_cursor += _dir * delta * 115.0
		if _cursor >= 100.0:
			_cursor = 100.0
			_dir = -1.0
		elif _cursor <= 0.0:
			_cursor = 0.0
			_dir = 1.0
		_bar.value = _cursor
