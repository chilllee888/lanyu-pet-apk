extends Node3D

# 澜屿居 Phase 2 主控场景：
# 1. 支持一键在「室内海景家园（含植物墙/鱼缸/音乐角）」与「动森式紧凑 3D 小岛（家园+水族馆+钓鱼码头+秘境入口）」间无缝切换
# 2. 三只定版主力精灵（霜汐狐、星澜幼鲸、暖灯小浣熊）同屏 3D 陪伴与语音互动
# 3. 完整接入：植物养护、真实教做饭、海边钓鱼/水族馆、EarMaster 视唱练耳、自适应英语

const PlantPanelScript := preload("res://scripts/ui/plant_care_panel.gd")
const CookingPanelScript := preload("res://scripts/ui/cooking_panel.gd")
const FishAquaPanelScript := preload("res://scripts/ui/fishing_aquarium_panel.gd")
const EarPanelScript := preload("res://scripts/ui/ear_training_panel.gd")
const EngPanelScript := preload("res://scripts/ui/english_panel.gd")

var _camera_pivot: Node3D
var _camera: Camera3D
var _sun_light: DirectionalLight3D
var _env: Environment

var _home_root: Node3D
var _island_root: Node3D
var _fox_node: Node3D
var _whale_node: Node3D
var _raccoon_node: Node3D

var _fox_target := Vector3(-0.4, 0.0, 0.5)
var _wander_timer := 0.0
var _time_acc := 0.0

var _ui_layer: CanvasLayer
var _hud_container: Control
var _status_label: Label
var _speech_label: Label
var _scene_btn: Button
var _modal_holder: Control
var _active_panel: Control = null
var _is_dragging := false

func _ready() -> void:
	_setup_chinese_theme()
	_build_environment()
	_build_indoor_home()
	_build_compact_island()
	_build_three_pets()
	_build_ui()
	_apply_scene_mode()
	_refresh_hud()
	GameState.state_changed.connect(_refresh_hud)

func _setup_chinese_theme() -> void:
	var sys_font := SystemFont.new()
	sys_font.font_names = PackedStringArray([
		"Noto Sans CJK SC", "Noto Sans SC", "Droid Sans Fallback",
		"PingFang SC", "Microsoft YaHei", "sans-serif"
	])
	var theme := Theme.new()
	theme.default_font = sys_font
	theme.default_font_size = 26
	get_tree().root.theme = theme

func _build_environment() -> void:
	var world_env := WorldEnvironment.new()
	_env = Environment.new()
	_env.background_mode = Environment.BG_COLOR
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.ambient_light_energy = 0.62
	world_env.environment = _env
	add_child(world_env)

	_sun_light = DirectionalLight3D.new()
	_sun_light.rotation_degrees = Vector3(-40, 32, 0)
	_sun_light.shadow_enabled = true
	add_child(_sun_light)

	var lamp := OmniLight3D.new()
	lamp.position = Vector3(-1.8, 2.3, -1.0)
	lamp.light_color = Color(1.0, 0.85, 0.62)
	lamp.light_energy = 1.6
	lamp.omni_range = 8.0
	add_child(lamp)

	_camera_pivot = Node3D.new()
	_camera_pivot.position = Vector3(0.0, 1.0, 0.0)
	add_child(_camera_pivot)

	_camera = Camera3D.new()
	_camera.fov = 50.0
	_camera_pivot.add_child(_camera)

	_apply_atmosphere()

func _apply_atmosphere() -> void:
	var night: bool = GameState.data["settings"]["night_rain_mode"]
	if night:
		_env.background_color = Color(0.07, 0.12, 0.19)
		_env.ambient_light_color = Color(0.36, 0.46, 0.62)
		_sun_light.light_color = Color(0.58, 0.74, 0.96)
		_sun_light.light_energy = 0.8
	else:
		_env.background_color = Color(0.50, 0.78, 0.95)
		_env.ambient_light_color = Color(0.88, 0.93, 0.97)
		_sun_light.light_color = Color(1.0, 0.95, 0.84)
		_sun_light.light_energy = 1.45

func _add_box(parent: Node3D, size: Vector3, pos: Vector3, color: Color, roughness: float = 0.72) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi

func _add_sphere(parent: Node3D, radius: float, pos: Vector3, color: Color, emissive: bool = false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mi.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.55
	if emissive:
		mat.emission_enabled = true
		mat.emission = color * 0.75
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi

func _build_indoor_home() -> void:
	_home_root = Node3D.new()
	add_child(_home_root)

	# 温润原木地板 & 窗外海景
	_add_box(_home_root, Vector3(7.4, 0.16, 6.2), Vector3(0, -0.08, 0), Color(0.57, 0.41, 0.28), 0.65)
	_add_box(_home_root, Vector3(18.0, 0.1, 10.0), Vector3(0, -0.25, -8.5), Color(0.11, 0.40, 0.58), 0.18)
	# 左右实木墙体（右侧挂上板鹿角蕨，左侧嵌入海洋水族箱）
	_add_box(_home_root, Vector3(0.2, 3.2, 5.8), Vector3(3.6, 1.6, 0), Color(0.50, 0.35, 0.23), 0.8)
	# 上板鹿角蕨木板与绿叶占位
	for y_pos in [1.4, 2.2]:
		_add_box(_home_root, Vector3(0.08, 0.48, 0.36), Vector3(3.46, y_pos, -0.6), Color(0.36, 0.23, 0.15), 0.85)
		_add_sphere(_home_root, 0.22, Vector3(3.32, y_pos, -0.6), Color(0.24, 0.56, 0.28))
	# 龟背竹盆栽 + 蝴蝶兰花架
	_add_box(_home_root, Vector3(0.45, 0.42, 0.45), Vector3(-2.3, 0.21, -1.6), Color(0.70, 0.58, 0.48), 0.8)
	_add_sphere(_home_root, 0.48, Vector3(-2.3, 0.82, -1.6), Color(0.18, 0.50, 0.26))
	_add_box(_home_root, Vector3(1.1, 0.58, 0.42), Vector3(2.2, 0.29, -1.7), Color(0.45, 0.31, 0.20), 0.75)
	_add_sphere(_home_root, 0.18, Vector3(2.0, 0.85, -1.7), Color(0.97, 0.80, 0.88))
	_add_sphere(_home_root, 0.18, Vector3(2.4, 0.90, -1.7), Color(0.98, 0.96, 0.92))
	# 音乐角：立式钢琴
	_add_box(_home_root, Vector3(1.45, 1.05, 0.55), Vector3(0.2, 0.52, -2.0), Color(0.28, 0.18, 0.13), 0.4)
	_add_box(_home_root, Vector3(1.30, 0.08, 0.24), Vector3(0.2, 0.74, -1.68), Color(0.96, 0.96, 0.94), 0.2)
	# 嵌入式海水珊瑚缸
	_add_box(_home_root, Vector3(1.4, 0.85, 0.55), Vector3(-2.4, 1.35, 0.3), Color(0.16, 0.68, 0.86), 0.15)
	_add_box(_home_root, Vector3(1.45, 0.9, 0.6), Vector3(-2.4, 0.45, 0.3), Color(0.38, 0.27, 0.19), 0.75)

func _build_compact_island() -> void:
	# 动森式紧凑 3D 海滨小岛：把家园、水族馆、钓鱼码头、秘境石门连在一张岛上
	_island_root = Node3D.new()
	add_child(_island_root)

	# 碧蓝海面
	_add_box(_island_root, Vector3(36.0, 0.12, 36.0), Vector3(0, -0.35, 0), Color(0.12, 0.54, 0.68), 0.18)
	# 沙滩与草地主岛
	_add_box(_island_root, Vector3(11.5, 0.4, 9.5), Vector3(0, -0.1, 0), Color(0.90, 0.83, 0.64), 0.85)
	_add_box(_island_root, Vector3(9.8, 0.55, 7.8), Vector3(-0.2, 0.18, -0.3), Color(0.36, 0.62, 0.32), 0.88)

	# 1. 左上山坡：现代木质海景家园
	_add_box(_island_root, Vector3(3.0, 1.8, 2.4), Vector3(-2.4, 1.35, -2.0), Color(0.76, 0.58, 0.40), 0.7)
	_add_box(_island_root, Vector3(3.3, 0.28, 2.7), Vector3(-2.4, 2.35, -2.0), Color(0.36, 0.26, 0.20), 0.75)

	# 2. 右侧海岸：玻璃海洋水族馆
	_add_box(_island_root, Vector3(2.8, 1.4, 2.2), Vector3(2.8, 1.1, -1.0), Color(0.18, 0.66, 0.84), 0.18)
	_add_box(_island_root, Vector3(2.9, 0.18, 2.3), Vector3(2.8, 1.88, -1.0), Color(0.24, 0.30, 0.36), 0.4)

	# 3. 右下浅海：阳光木栈道钓鱼码头
	_add_box(_island_root, Vector3(3.2, 0.16, 1.2), Vector3(3.4, 0.12, 3.0), Color(0.58, 0.40, 0.25), 0.8)

	# 4. 左侧礁石湾：发光的退潮秘境入口（HD-2D 副本预留）
	_add_box(_island_root, Vector3(1.8, 0.14, 0.9), Vector3(-4.0, 0.14, 2.4), Color(0.52, 0.37, 0.24), 0.8)
	_add_sphere(_island_root, 0.68, Vector3(-5.2, 1.0, 2.4), Color(0.42, 0.92, 0.95), true)

func _build_three_pets() -> void:
	# 1. 霜汐狐（雪白 + 冰蓝围巾）
	_fox_node = Node3D.new()
	_fox_node.position = Vector3(-0.4, 0.0, 0.5)
	_home_root.add_child(_fox_node)
	_add_sphere(_fox_node, 0.32, Vector3(0, 0.34, 0), Color(0.95, 0.97, 1.0))
	_add_sphere(_fox_node, 0.24, Vector3(0, 0.72, 0.08), Color(0.96, 0.98, 1.0))
	_add_sphere(_fox_node, 0.14, Vector3(0, 0.56, 0.12), Color(0.42, 0.82, 0.96), true)

	# 2. 星澜幼鲸（悬浮星河半透明蓝）
	_whale_node = Node3D.new()
	_whale_node.position = Vector3(1.1, 1.65, 0.2)
	_home_root.add_child(_whale_node)
	var wb := _add_sphere(_whale_node, 0.30, Vector3.ZERO, Color(0.28, 0.58, 0.96), true)
	wb.scale = Vector3(1.35, 0.85, 0.95)

	# 3. 暖灯小浣熊（暮紫 + 暖金灯笼）
	_raccoon_node = Node3D.new()
	_raccoon_node.position = Vector3(1.35, 0.0, 0.75)
	_home_root.add_child(_raccoon_node)
	_add_sphere(_raccoon_node, 0.30, Vector3(0, 0.32, 0), Color(0.38, 0.30, 0.48))
	_add_sphere(_raccoon_node, 0.23, Vector3(0, 0.68, 0.06), Color(0.44, 0.35, 0.54))
	_add_sphere(_raccoon_node, 0.13, Vector3(0.32, 0.55, -0.18), Color(1.0, 0.80, 0.32), true)

func _apply_scene_mode() -> void:
	var is_island: bool = GameState.data["player"]["scene_mode"] == "island"
	_home_root.visible = not is_island
	_island_root.visible = is_island
	if is_island:
		_camera.position = Vector3(0.0, 9.2, 11.8)
		_camera.look_at(Vector3(0.0, 0.4, 0.2), Vector3.UP)
		if _scene_btn:
			_scene_btn.text = "回室内家园"
	else:
		_camera.position = Vector3(0.0, 1.55, 4.7)
		_camera.look_at(Vector3(0.0, 0.75, -0.5), Vector3.UP)
		if _scene_btn:
			_scene_btn.text = "逛澜屿小岛"

func _build_ui() -> void:
	_ui_layer = CanvasLayer.new()
	add_child(_ui_layer)

	_hud_container = Control.new()
	_hud_container.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui_layer.add_child(_hud_container)

	# 顶部状态卡
	var top_card := PanelContainer.new()
	top_card.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_card.offset_left = 24
	top_card.offset_right = -24
	top_card.offset_top = 44
	top_card.offset_bottom = 190
	var card_style := StyleBoxFlat.new()
	card_style.bg_color = Color(0.07, 0.11, 0.17, 0.72)
	card_style.set_corner_radius_all(20)
	card_style.set_content_margin_all(18)
	top_card.add_theme_stylebox_override("panel", card_style)
	_hud_container.add_child(top_card)

	var top_vbox := VBoxContainer.new()
	top_vbox.add_theme_constant_override("separation", 8)
	top_card.add_child(top_vbox)

	var row1 := HBoxContainer.new()
	top_vbox.add_child(row1)

	_status_label = Label.new()
	_status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status_label.add_theme_font_size_override("font_size", 25)
	row1.add_child(_status_label)

	var atm_btn := Button.new()
	atm_btn.text = "晴/雨夜"
	atm_btn.custom_minimum_size = Vector2(130, 56)
	atm_btn.pressed.connect(func():
		GameState.data["settings"]["night_rain_mode"] = not GameState.data["settings"]["night_rain_mode"]
		GameState.save_game()
		_apply_atmosphere()
	)
	row1.add_child(atm_btn)

	# 三只定版宠物快捷切换栏
	var pet_row := HBoxContainer.new()
	pet_row.add_theme_constant_override("separation", 10)
	top_vbox.add_child(pet_row)
	for entry in [["frost_fox", "霜汐狐"], ["celestial_whale", "星澜幼鲸"], ["lantern_raccoon", "暖灯小浣熊"]]:
		var pb := Button.new()
		pb.text = entry[1]
		pb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pb.custom_minimum_size = Vector2(0, 50)
		pb.pressed.connect(func():
			GameState.switch_active_pet(entry[0])
			_speech_label.text = GameState.pet_interact()
		)
		pet_row.add_child(pb)

	# 宠物语音气泡
	_speech_label = Label.new()
	_speech_label.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_speech_label.offset_left = 32
	_speech_label.offset_right = -32
	_speech_label.offset_top = -390
	_speech_label.offset_bottom = -310
	_speech_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_speech_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_speech_label.add_theme_font_size_override("font_size", 26)
	_speech_label.text = "欢迎回到澜屿居！滑动屏幕可环视 3D 家园或整座小岛。"
	_hud_container.add_child(_speech_label)

	# 底部九宫格导航（覆盖全部核心系统）
	var nav := GridContainer.new()
	nav.columns = 3
	nav.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	nav.offset_left = 24
	nav.offset_right = -24
	nav.offset_top = -295
	nav.offset_bottom = -30
	nav.add_theme_constant_override("h_separation", 12)
	nav.add_theme_constant_override("v_separation", 12)
	_hud_container.add_child(nav)

	_add_nav_btn(nav, "植物花房", func(): _open_modal(PlantPanelScript))
	_add_nav_btn(nav, "海景厨房", func(): _open_modal(CookingPanelScript))
	_add_nav_btn(nav, "钓鱼/海洋馆", func(): _open_modal(FishAquaPanelScript))
	_add_nav_btn(nav, "视唱练耳", func(): _open_modal(EarPanelScript))
	_add_nav_btn(nav, "英语学习", func(): _open_modal(EngPanelScript))
	_add_nav_btn(nav, "摸摸/语音", func(): _speech_label.text = GameState.pet_interact())
	_scene_btn = _add_nav_btn(nav, "逛澜屿小岛", _toggle_scene)
	_add_nav_btn(nav, "秘境副本(P3)", func():
		_speech_label.text = "【Phase 3 预留】从小岛左侧石门进入 HD-2D 像素秘境与宝可梦式 3D 战斗！"
	)
	_add_nav_btn(nav, "极简托管", _toggle_idle_mode)

	var restore_btn := Button.new()
	restore_btn.name = "RestoreIdleBtn"
	restore_btn.text = "显示界面"
	restore_btn.visible = false
	restore_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	restore_btn.offset_left = -190
	restore_btn.offset_top = -96
	restore_btn.offset_right = -24
	restore_btn.offset_bottom = -28
	restore_btn.pressed.connect(_toggle_idle_mode)
	_ui_layer.add_child(restore_btn)

	_modal_holder = Control.new()
	_modal_holder.set_anchors_preset(Control.PRESET_FULL_RECT)
	_modal_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui_layer.add_child(_modal_holder)

func _add_nav_btn(parent: Node, txt: String, cb: Callable) -> Button:
	var btn := Button.new()
	btn.text = txt
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.size_flags_vertical = Control.SIZE_EXPAND_FILL
	btn.add_theme_font_size_override("font_size", 25)
	btn.pressed.connect(cb)
	parent.add_child(btn)
	return btn

func _toggle_scene() -> void:
	var cur: String = GameState.data["player"]["scene_mode"]
	GameState.data["player"]["scene_mode"] = "home" if cur == "island" else "island"
	GameState.save_game()
	_apply_scene_mode()

func _open_modal(script_res: GDScript) -> void:
	if _active_panel != null:
		_active_panel.queue_free()
	var panel: Control = script_res.new()
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.offset_left = 22
	panel.offset_right = -22
	panel.offset_top = 95
	panel.offset_bottom = -60
	panel.closed.connect(func():
		if _active_panel != null:
			_active_panel.queue_free()
			_active_panel = null
	)
	_modal_holder.add_child(panel)
	_active_panel = panel

func _toggle_idle_mode() -> void:
	var hidden := _hud_container.visible
	_hud_container.visible = not hidden
	_ui_layer.get_node("RestoreIdleBtn").visible = hidden

func _refresh_hud() -> void:
	var p := GameState.get_active_pet()
	var stage_names := ["幼年期", "成长期", "完全体"]
	var s_name: String = stage_names[clamp(int(p["stage"]) - 1, 0, 2)]
	_status_label.text = "%s (%s·Lv.%d) | 好感 %d | 经验 %d/%d | 贝壳 %d" % [
		p["name"], s_name, int(p["level"]),
		int(p["intimacy"]), int(p["xp"]), int(p["xp_to_next"]),
		int(GameState.data["player"]["shells"])
	]

func _unhandled_input(event: InputEvent) -> void:
	if _active_panel != null:
		return
	if event is InputEventScreenTouch:
		_is_dragging = event.pressed
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_is_dragging = event.pressed
	elif (event is InputEventScreenDrag or (event is InputEventMouseMotion and _is_dragging)):
		_camera_pivot.rotate_y(-event.relative.x * 0.004)

func _process(delta: float) -> void:
	_time_acc += delta
	_wander_timer += delta
	if _fox_node:
		_fox_node.scale.y = 1.0 + sin(_time_acc * 2.8) * 0.03
		if _wander_timer > 5.0:
			_wander_timer = 0.0
			var spots := [Vector3(-1.0, 0, -0.3), Vector3(0.8, 0, -0.4), Vector3(-0.3, 0, 0.7), Vector3(0.5, 0, 0.6)]
			_fox_target = spots[randi() % spots.size()]
		_fox_node.position = _fox_node.position.lerp(_fox_target, delta * 0.8)
	if _whale_node:
		_whale_node.position.y = 1.65 + sin(_time_acc * 1.8) * 0.16
		_whale_node.rotation.y = sin(_time_acc * 0.6) * 0.35
	if _raccoon_node:
		_raccoon_node.scale.y = 1.0 + sin(_time_acc * 2.4 + 1.2) * 0.03
