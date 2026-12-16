class_name GameUI
extends CanvasLayer

signal deploy
signal resume_run
signal restart
signal return_menu
signal pause_run
signal end_deployment_requested
signal build_requested
signal run_analysis_requested
signal dash
signal pull_memory
signal upgrade_selected(id: String)
signal corruption_requested
signal corruption_return
signal corruption_selected(id: String)
signal reroll_requested
signal lab_requested
signal research_requested(id: String)
signal kit_selected(id: String)
signal backup_requested
signal backup_export_requested
signal backup_preview_requested(code: String)
signal backup_recovery_requested
signal backup_restore_requested
signal setting_changed(key: String, value: Variant)
signal performance_report_requested
signal performance_copy_requested
const TOUCH_ACTION = preload("res://ui/touch_action_button.gd")
const CYAN := Color("78f8d4")
const MUTED := Color("8cabb9")
const CRITICAL_HULL_COLOR := Color("ff9274")
const CRITICAL_HULL_FRACTION: float = 0.25
var root: Control
var safe: MarginContainer
var column: VBoxContainer
var overlay: CenterContainer
var screen: PanelContainer
var hud: VBoxContainer
var health_bar: ProgressBar
var health_fill: StyleBoxFlat
var hull_critical: bool = false
var shield_bar: ProgressBar
var xp_bar: ProgressBar
var xp_label: Label
var upgrade_header: Label
var build_heading: Label
var analysis_heading: Label
var results_heading: Label
var analysis_back: Callable
var status_label: Label
var health_label: Label
var operative_title: String = "VANGUARD"
var weapons_label: Label
var perf_label: Label
var perf_toggle: CheckButton
var performance_report_field: TextEdit
var performance_report_summary: Label
var performance_copy_status: Label
var perf_next_sample_ms: int = 0
var hint_label: Label
var dash_gauge: ProgressBar
var defense_label: Label
var pull_button: TOUCH_ACTION
var pull_gauge: ProgressBar
var dash_button: TouchDashButton
var pause_button: TOUCH_ACTION
var world_camera: Camera3D
var input_router: InputRouter
var damage_texts: Array[Dictionary] = []
var joystick_canvas: Control
var last_safe_size := Vector2.ZERO
var hud_visible: bool = false
var settings_return: Callable
var notices: Label
var corruption_label: Label
var corruption_bar: ProgressBar
var adaptation_label: Label
var boss_bar: ProgressBar
var boss_cue_label: Label
var boss_label: Label
var surge_label: Label
var surge_gauge: ProgressBar
var surge_fill: StyleBoxFlat
var sentry_label: Label
var toast_title: Label
var toast_detail: Label
var toast_frame: PanelContainer
var toast_time: float = 0.0
var memory_backing := StyleBoxFlat.new()
var memory_packet: MeshInstance3D
var memory_origin := Vector3.ZERO
var memory_visible: bool = false
var memory_refresh: float = 0.0
var backdrop: Control

func _ready() -> void:
	memory_backing.bg_color = Color(0.02, 0.07, 0.10, 0.85)
	memory_backing.set_corner_radius_all(3)
	root = Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var theme := Theme.new()
	theme.default_font_size = 19
	for kind in ["normal", "hover", "pressed", "focus"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color("16323e") if kind == "normal" else Color("245261")
		style.border_color = CYAN if kind != "normal" else Color("355563")
		style.set_border_width_all(2 if kind == "focus" else 1)
		style.set_corner_radius_all(5)
		style.content_margin_left = 20
		style.content_margin_right = 20
		style.content_margin_top = 15
		style.content_margin_bottom = 15
		theme.set_stylebox(kind, "Button", style)
	theme.set_color("font_color", "Label", Color("e0f0f2"))
	theme.set_color("font_color", "Button", Color("e0f0f2"))
	root.theme = theme
	backdrop = Control.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(backdrop)
	root.move_child(backdrop, 0)
	backdrop.draw.connect(_draw_brand)
	safe = MarginContainer.new()
	safe.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	safe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(safe)
	column = VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	safe.add_child(column)
	_build_hud()
	overlay = CenterContainer.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(overlay)
	joystick_canvas = Control.new()
	joystick_canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	joystick_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(joystick_canvas)
	joystick_canvas.draw.connect(_draw_feedback)
	_safe_area()
	root.resized.connect(_safe_area)

func label_at(parent: Node, text: String, font_size: int = 19, color: Color = Color("e0f0f2")) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label

func button_at(parent: Node, text: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size.y = 56
	parent.add_child(button)
	button.pressed.connect(callback)
	button.mouse_entered.connect(func(): button.modulate = Color("baffee"))
	button.mouse_exited.connect(func(): button.modulate = Color.WHITE)
	return button

func _safe_area() -> void:
	var margin_x: int = 26
	var margin_y: int = 18
	if OS.has_feature("android"):
		var area := DisplayServer.get_display_safe_area()
		var window := DisplayServer.window_get_size()
		if area.size.x > 0 and window.x > 0:
			var ratio: float = root.size.x / float(window.x)
			margin_x = maxi(26, int(maxi(area.position.x, window.x - area.end.x) * ratio) + 8)
			margin_y = maxi(18, int(maxi(area.position.y, window.y - area.end.y) * ratio) + 8)
	for side in ["left", "right"]:
		safe.add_theme_constant_override("margin_" + side, margin_x)
	for side in ["top", "bottom"]:
		safe.add_theme_constant_override("margin_" + side, margin_y)
	last_safe_size = root.size

func _bar(parent: Node, color: Color, height: int) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.custom_minimum_size.y = height
	bar.show_percentage = false
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color("152c36")
	var fill := StyleBoxFlat.new()
	fill.bg_color = color
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fill)
	parent.add_child(bar)
	return bar

func _build_hud() -> void:
	hud = VBoxContainer.new()
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(hud)
	var top := HBoxContainer.new()
	hud.add_child(top)
	var vital := VBoxContainer.new()
	vital.custom_minimum_size.x = 260
	top.add_child(vital)
	health_label = label_at(vital, "VANGUARD  /  100 HP", 18, CYAN)
	health_bar = _bar(vital, CYAN, 13)
	health_fill = health_bar.get_theme_stylebox("fill") as StyleBoxFlat
	shield_bar = _bar(vital, Color("5cbbf6"), 6)
	defense_label = label_at(vital, "SHIELD ONLINE", 13, MUTED)
	status_label = label_at(top, "", 23)
	status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pause_button = TOUCH_ACTION.new()
	pause_button.text = "II  PAUSE"
	pause_button.custom_minimum_size.y = 56
	pause_button.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
	top.add_child(pause_button)
	pause_button.pressed.connect(func():
		if pause_button.input_enabled:
			pause_run.emit())
	xp_bar = _bar(hud, Color("5e9fff"), 22)
	xp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	xp_label = label_at(xp_bar, "", 15)
	xp_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	xp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	xp_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	xp_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	xp_label.add_theme_color_override("font_outline_color", Color("081722"))
	xp_label.add_theme_constant_override("outline_size", 4)
	weapons_label = label_at(hud, "PULSE RIFLE  /  AUTOMATIC", 15, MUTED)
	adaptation_label = label_at(hud, "SWARM // OBSERVING", 14, Color("ffcf85"))
	corruption_label = label_at(hud, "CORRUPTION 0/3 // CLEAN SIGNAL", 14, Color("efa6ff"))
	corruption_bar = _bar(hud, Color("cf7aff"), 3)
	var movement_hint := "DRAG LEFT SIDE TO MOVE     TAP DASH TO EVADE" if OS.has_feature("mobile") else "MOVE: WASD / LEFT STICK     DASH: SPACE / A"
	hint_label = label_at(hud, movement_hint, 15, MUTED)
	perf_label = label_at(hud, "", 14, MUTED)
	perf_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	perf_label.visible = false
	notices = label_at(hud, "", 16, Color("ffbd78"))
	boss_label = label_at(hud, "", 18, Color("ff9274"))
	boss_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_bar = _bar(hud, Color("ff7652"), 7)
	boss_label.visible = false
	boss_bar.visible = false
	boss_cue_label = label_at(hud, "", 16, Color("ffcf85"))
	boss_cue_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_cue_label.visible = false
	surge_label = label_at(hud, "", 18, Color("b9f66b"))
	surge_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	surge_label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	surge_label.custom_minimum_size.y = 32
	surge_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	surge_gauge = _bar(surge_label, CYAN, 4)
	surge_gauge.visible = false
	surge_gauge.step = 0.01
	surge_gauge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	surge_gauge.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	surge_gauge.anchor_left = 0.25
	surge_gauge.anchor_right = 0.75
	surge_gauge.offset_left = 0
	surge_gauge.offset_right = 0
	surge_gauge.offset_top = -5
	surge_gauge.offset_bottom = -1
	surge_fill = surge_gauge.get_theme_stylebox("fill") as StyleBoxFlat
	sentry_label = label_at(hud, "", 14, Arsenal.color("drone"))
	sentry_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sentry_label.visible = false
	for notice in [boss_label, boss_cue_label, surge_label]:
		notice.add_theme_color_override("font_outline_color", Color("081722"))
		notice.add_theme_constant_override("outline_size", 4)
	var spacer := Control.new()
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(spacer)
	# Announcements sit above the touch row, away from the operative and aim area.
	var announcements := CenterContainer.new()
	announcements.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(announcements)
	toast_frame = PanelContainer.new()
	toast_frame.custom_minimum_size.x = 700
	toast_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast_frame.visible = false
	var toast_style := StyleBoxFlat.new()
	toast_style.bg_color = Color(0.025, 0.06, 0.085, 0.92)
	toast_style.border_color = Color("355966")
	toast_style.set_border_width_all(1)
	toast_style.set_corner_radius_all(5)
	toast_style.content_margin_left = 14
	toast_style.content_margin_right = 14
	toast_style.content_margin_top = 8
	toast_style.content_margin_bottom = 8
	toast_frame.add_theme_stylebox_override("panel", toast_style)
	announcements.add_child(toast_frame)
	var toast_box := VBoxContainer.new()
	toast_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast_frame.add_child(toast_box)
	toast_title = label_at(toast_box, "", 26, CYAN)
	toast_detail = label_at(toast_box, "", 16, MUTED)
	for notice in [toast_title, toast_detail]:
		notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		notice.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bottom := HBoxContainer.new()
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(bottom)
	var left := Control.new()
	left.custom_minimum_size.x = 240
	left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bottom.add_child(left)
	pull_button = TOUCH_ACTION.new()
	pull_button.custom_minimum_size = Vector2(164, 95)
	pull_button.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
	pull_button.focus_mode = Control.FOCUS_NONE
	pull_button.add_theme_font_size_override("font_size", 17)
	pull_button.add_theme_color_override("font_color", Color("9bd7ff"))
	pull_button.pressed.connect(func():
		if pull_button.input_enabled:
			pull_memory.emit())
	bottom.add_child(pull_button)
	pull_gauge = _bar(pull_button, Color("64b7ff"), 4)
	pull_gauge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pull_gauge.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	pull_gauge.offset_left = 16
	pull_gauge.offset_right = -16
	pull_gauge.offset_top = -12
	pull_gauge.offset_bottom = -8
	bottom.add_theme_constant_override("separation", 14)
	dash_button = TouchDashButton.new()
	dash_button.text = "DASH  /  READY"
	dash_button.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
	bottom.add_child(dash_button)
	dash_button.pressed.connect(func():
		if dash_button.input_enabled:
			dash.emit())
	dash_button.custom_minimum_size = Vector2(180, 95)
	dash_gauge = _bar(dash_button, CYAN, 4)
	dash_gauge.step = 0.01
	dash_gauge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dash_gauge.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	dash_gauge.offset_left = 16
	dash_gauge.offset_right = -16
	dash_gauge.offset_top = -12
	dash_gauge.offset_bottom = -8

func _panel() -> VBoxContainer:
	analysis_back = Callable()
	# Keep combat readouts and touch controls out of modal content, including
	# during its fade-in. Preserve their state for the eventual return to play.
	column.hide()
	pull_button.input_enabled = false
	dash_button.input_enabled = false
	pause_button.input_enabled = false
	if screen != null:
		# Keep the current GUI dispatch target in-tree until the frame ends.
		screen.hide()
		screen.queue_free()
	screen = PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.025, 0.06, 0.085, 0.94)
	style.border_color = Color("355966")
	style.set_border_width_all(1)
	style.border_width_top = 3
	style.set_corner_radius_all(8)
	style.content_margin_left = 28
	style.content_margin_right = 28
	style.content_margin_top = 22
	style.content_margin_bottom = 22
	screen.add_theme_stylebox_override("panel", style)
	overlay.add_child(screen)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	screen.add_child(box)
	screen.modulate.a = 0.0
	create_tween().tween_property(screen, "modulate:a", 1.0, 0.16)
	return box

func show_menu(data: Dictionary) -> void:
	set_hud(false)
	var box := _panel()
	box.custom_minimum_size.x = 570
	label_at(box, "N // S     •     COMBAT SYSTEMS ONLINE", 16, CYAN)
	label_at(box, "NULL//SWARM", 64)
	label_at(box, "THE NETWORK IS LOST. YOU ARE STILL ONLINE.", 16, MUTED)
	label_at(box, "REACTOR ZERO  /  SURVIVAL", 23)
	label_at(box, "Ten minutes. Four weapon slots. The swarm learns.\nWeapons auto-fire. Large gold packets hold more XP.", 19, MUTED)
	label_at(box, "WARDEN 03:00     //     ARCHITECT 09:00", 16, Color("ffb35c"))
	var play := button_at(box, "DEPLOY %s     →" % Research.KITS[data["selected_kit"]]["title"], func(): deploy.emit())
	button_at(box, "FOUNDRY  /  %d SALVAGE" % int(data["salvage"]), func(): lab_requested.emit())
	var actions := HBoxContainer.new()
	box.add_child(actions)
	button_at(actions, "SETTINGS", func(): show_settings(data["settings"], func(): show_menu(data)))
	button_at(actions, "PROGRESS BACKUP", func(): backup_requested.emit())
	label_at(box, "BEST  %s     /     DEPLOYMENTS  %d     /     VICTORIES  %d" % [clock(float(data["best_time"])), data["runs"], data["wins"]], 15, CYAN)
	label_at(box, "BUILD 0.6.2  •  SWARM ANALYSIS STARTS AT 02:00", 13, MUTED)
	play.grab_focus()

func set_hud(value: bool) -> void:
	if not value:
		pull_button.input_enabled = false
		dash_button.input_enabled = false
		pause_button.input_enabled = false
	hud_visible = value
	backdrop.queue_redraw()
	memory_packet = null
	memory_visible = false
	memory_refresh = 0.0
	column.visible = value and screen == null
	joystick_canvas.queue_redraw()

func hide_panel() -> void:
	pull_button.input_enabled = true
	dash_button.input_enabled = true
	pause_button.input_enabled = true
	if screen != null:
		# Keep the current GUI dispatch target in-tree until the frame ends.
		screen.hide()
		screen.queue_free()
		screen = null
	column.visible = hud_visible

func show_pause(settings: Dictionary) -> void:
	var box := _panel()
	box.custom_minimum_size.x = 430
	label_at(box, "SIGNAL HELD", 38, CYAN)
	label_at(box, "Deployment paused", 20, MUTED)
	var resume_button := button_at(box, "RESUME", func(): resume_run.emit())
	button_at(box, "BUILD // MUTATIONS", func(): build_requested.emit())
	button_at(box, "SETTINGS", func(): show_settings(settings, func(): show_pause(settings)))
	button_at(box, "END DEPLOYMENT", func(): end_deployment_requested.emit())
	resume_button.grab_focus()

func _build_card(parent: Node, color: Color) -> VBoxContainer:
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color("102632")
	style.border_color = color.darkened(0.35)
	style.border_width_left = 3
	style.set_corner_radius_all(4)
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	panel.add_theme_stylebox_override("panel", style)
	parent.add_child(panel)
	var box := VBoxContainer.new()
	panel.add_child(box)
	return box

func show_build(progress: RunProgression, active: Array[String], back: Callable, engineer: bool = false, protocol: CorruptionProtocol = null) -> void:
	var box := _panel()
	box.custom_minimum_size.x = 1000
	build_heading = label_at(box, "DEPLOYMENT BUILD", 30, CYAN)
	label_at(box, "Combat paused. Mutations activate automatically when both ranks are reached.", 16, MUTED)
	if engineer:
		label_at(box, "ENGINEER // DASH UPLINK: one 3s sentry at takeoff. Drone Hive ranks boost its damage.", 16, Arsenal.color("drone"))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	box.add_child(row)
	var weapons := VBoxContainer.new()
	weapons.custom_minimum_size.x = 300
	row.add_child(weapons)
	label_at(weapons, "WEAPONS %d/%d" % [progress.equipped(), Arsenal.MAX_SLOTS], 18, CYAN)
	var equipped: Array[String] = ["pulse"]
	for id in Arsenal.DATA:
		if int(progress.ranks.get(id, 0)) > 0:
			equipped.append(id)
	for slot in range(Arsenal.MAX_SLOTS):
		var id: String = equipped[slot] if slot < equipped.size() else ""
		var card := _build_card(weapons, Arsenal.color(id) if not id.is_empty() else MUTED.darkened(0.4))
		label_at(card, "%02d // %s" % [slot + 1, Arsenal.equipped_title(id, active) if not id.is_empty() else "EMPTY SLOT"], 17, Arsenal.color(id) if not id.is_empty() else MUTED)
		var detail := "New weapons fill empty slots."
		if id == "pulse":
			detail = "AMPLIFIED PULSE RANK %d" % int(progress.ranks.get("damage", 0))
		elif not id.is_empty():
			detail = "RANK %d / %d" % [int(progress.ranks[id]), int(RunProgression.CAPS[id])]
		label_at(card, detail, 14, MUTED)
	var recipes := VBoxContainer.new()
	recipes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(recipes)
	label_at(recipes, "MUTATION PATHS", 18, Color("ffe39b"))
	for recipe in Arsenal.mutation_progress(progress.ranks, active, progress.equipped()):
		var color := CYAN if recipe["status"] == "ACTIVE" else Color("ffcf85")
		var card := _build_card(recipes, color)
		label_at(card, "%s // %s" % [recipe["title"], recipe["status"]], 17, color)
		label_at(card, recipe["requirements"], 14)
		label_at(card, recipe["effect"], 14, MUTED)
		if recipe["status"] == "SLOTS BLOCKED":
			label_at(card, "%d weapon slots needed / %d free. Slots cannot be replaced this run." % [recipe["missing_weapons"], recipe["free_slots"]], 13, Color("ffcf85"))
	var passives: Array[String] = []
	for id in RunProgression.IDS:
		if Arsenal.PASSIVE_TITLES.has(id) and int(progress.ranks.get(id, 0)) > 0:
			passives.append("%s %d/%d" % [Arsenal.PASSIVE_TITLES[id], int(progress.ranks[id]), int(RunProgression.CAPS[id])])
	var passive_summary := label_at(box, "PASSIVE UPLINKS // " + ("   •   ".join(passives) if not passives.is_empty() else "NONE YET // COLLECT MEMORY TO UPGRADE"), 14, CYAN)
	passive_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label_at(box, "Weapon mutations keep their slot. Run upgrades reset on redeployment.", 15, MUTED)
	var actions := HBoxContainer.new()
	box.add_child(actions)
	if protocol != null:
		var review := button_at(actions, "CORRUPTION // %d/%d" % [protocol.accepted.size(), CorruptionProtocol.MAX_LINKS], func(): show_corruption_review(protocol, progress.level, func(): show_build(progress, active, back, engineer, protocol)))
		review.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		review.add_theme_color_override("font_color", Color("efa6ff"))
	var back_button := button_at(actions, "BACK TO PAUSE", back)
	back_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	back_button.grab_focus()

func show_corruption_review(protocol: CorruptionProtocol, level: int, back: Callable) -> void:
	var box := _panel()
	box.custom_minimum_size.x = 800
	# This is part of the build guide, so its text uses the existing QA query.
	build_heading = label_at(box, "ACTIVE CORRUPTION", 32, Color("efa6ff"))
	label_at(box, "%d/%d UNSTABLE LINKS" % [protocol.accepted.size(), CorruptionProtocol.MAX_LINKS], 18, MUTED)
	var links: Array[Dictionary] = protocol.active_links()
	if links.is_empty():
		label_at(box, "CLEAN SIGNAL // NO ACTIVE LINKS", 23, CYAN)
		label_at(box, "An optional link can replace one level-up choice.\nEach link grants power with a lasting cost for this deployment.", 17, MUTED)
	for link in links:
		var card := _build_card(box, Color("cf7aff"))
		label_at(card, link["title"], 20, Color("efa6ff"))
		label_at(card, "GAIN // " + link["gain"], 17, CYAN)
		label_at(card, "COST // " + link["cost"], 17, Color("ffcf85"))
	var next: String = "LINK CAP REACHED" if protocol.accepted.size() >= CorruptionProtocol.MAX_LINKS else ("AVAILABLE WITH AN UPGRADE CHOICE" if protocol.available(level) else "LEVEL %d" % protocol.next_level)
	label_at(box, "NEXT OPTIONAL LINK // " + next, 16, Color("efa6ff"))
	label_at(box, "Links reset after this deployment. Dash speed, bosses and warning times stay unchanged.", 14, MUTED)
	button_at(box, "BACK TO BUILD", back).grab_focus()

func visible_build_text() -> String:
	if not is_instance_valid(build_heading) or not build_heading.is_visible_in_tree() or screen == null:
		return ""
	var lines: Array[String] = []
	for label in screen.find_children("*", "Label", true, false):
		if label.is_visible_in_tree():
			lines.append(label.text)
	return "\n".join(lines)

func show_results(won: bool, elapsed: float, kills: int, level: int, total_xp: int, salvage: int = 0, wallet: int = 0, breakdown: Dictionary = {}, unlocks: Array[String] = [], aborted: bool = false, parries: int = 0) -> void:
	set_hud(false)
	var box := _panel()
	box.custom_minimum_size.x = 530
	var title := "DEPLOYMENT ENDED" if aborted else ("EXTRACTION COMPLETE" if won else "SIGNAL LOST")
	var subtitle := "Deployment closed. Your telemetry survived." if aborted else ("The sector holds. Your telemetry survived." if won else "Operative offline. Your telemetry survived.")
	results_heading = label_at(box, title, 39, CYAN if won or aborted else Color("ff8e7b"))
	if parries > 0:
		subtitle = "PROJECTILES PARRIED  /  %d     •     %.0fs DASH TIME RECOVERED" % [parries, parries * SwarmPlayer.PARRY_REFUND]
	label_at(box, subtitle, 18, MUTED)
	label_at(box, "%s   /   %d DESTROYED   /   LEVEL %d" % [clock(elapsed), kills, level], 22)
	label_at(box, "%d memory recovered   //   +%d SALVAGE BANKED" % [total_xp, salvage], 18, CYAN)
	var rows := Arsenal.damage_breakdown(breakdown)
	var summary: Array[String] = []
	for item in rows.slice(0, 3):
		summary.append("%s %.0f" % [item["title"], item["damage"]])
	label_at(box, "DAMAGE  /  " + "   /   ".join(summary), 14, MUTED)
	for id in unlocks:
		label_at(box, "UNLOCKED // " + Research.KITS[id]["title"], 17, Color("ffe39b"))
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 12)
	box.add_child(actions)
	button_at(actions, "FOUNDRY / %d SALVAGE" % wallet, func(): lab_requested.emit()).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button_at(actions, "RUN ANALYSIS", func(): run_analysis_requested.emit()).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var again := button_at(box, "REDEPLOY     →", func(): restart.emit())
	button_at(box, "COMMAND MENU", func(): return_menu.emit())
	again.grab_focus()

func show_run_analysis(damage: Dictionary, loadout: Array[String], corruption: String, back: Callable) -> void:
	set_hud(false)
	var box := _panel()
	box.custom_minimum_size.x = 960
	analysis_heading = label_at(box, "DEPLOYMENT ANALYSIS", 30, CYAN)
	label_at(box, "RECORDED DAMAGE // Support, slows and shields are not measured here.", 16, MUTED)
	var equipment := label_at(box, "LOADOUT // " + "  /  ".join(loadout), 15)
	equipment.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label_at(box, corruption, 15, Color("b4a1ff")).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var scroll := ScrollContainer.new()
	scroll.name = "DamageScroll"
	scroll.custom_minimum_size.y = 264
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	var table := VBoxContainer.new()
	table.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	table.add_theme_constant_override("separation", 8)
	scroll.add_child(table)
	var rows := Arsenal.damage_breakdown(damage)
	if rows.is_empty():
		label_at(table, "NO DAMAGE RECORDED", 20, MUTED)
	for item in rows:
		var row := HBoxContainer.new()
		row.custom_minimum_size.y = 36
		row.add_theme_constant_override("separation", 16)
		table.add_child(row)
		var name_label := label_at(row, item["title"], 17, Arsenal.damage_color(item["id"]))
		name_label.custom_minimum_size.x = 270
		name_label.clip_text = true
		name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var bar := _bar(row, Arsenal.damage_color(item["id"]), 12)
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bar.value = item["share"]
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var amount := label_at(row, "%.0f  /  %.1f%%" % [item["damage"], item["share"]], 17)
		amount.custom_minimum_size.x = 195
		amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		amount.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label_at(box, "Drone Systems combines Hive and field sentry fire. Pulse shots exclude Arcstorm chains.", 15, MUTED)
	label_at(box, "Swipe / wheel / D-pad: scroll. B / Esc: back to results.", 14, MUTED)
	var back_button := button_at(box, "BACK TO RESULTS", back)
	var scrollbar := scroll.get_v_scroll_bar()
	scrollbar.focus_mode = Control.FOCUS_ALL
	back_button.focus_neighbor_top = back_button.get_path_to(scrollbar)
	scrollbar.focus_neighbor_bottom = scrollbar.get_path_to(back_button)
	analysis_back = back
	back_button.grab_focus()

func _input(event: InputEvent) -> void:
	if not analysis_back.is_valid() or not is_instance_valid(analysis_heading) or not analysis_heading.is_visible_in_tree():
		return
	# Godot's default ui_cancel has no joypad B; keep this binding report-local.
	var joy_cancel: bool = event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_B
	if event.is_action_pressed("ui_cancel") or joy_cancel:
		get_viewport().set_input_as_handled()
		analysis_back.call()
		return
	# Scrollbars handle keyboard ranges but joypad arrows otherwise move focus.
	var focused := get_viewport().gui_get_focus_owner()
	if focused is VScrollBar and event is InputEventJoypadButton and event.pressed:
		var direction: float = 1.0 if event.is_action_pressed("ui_down") else (-1.0 if event.is_action_pressed("ui_up") else 0.0)
		if direction != 0.0:
			focused.value += direction * maxf(1.0, focused.page * 0.35)
			get_viewport().set_input_as_handled()

func visible_run_analysis() -> String:
	if not is_instance_valid(analysis_heading) or not analysis_heading.is_visible_in_tree() or screen == null:
		return ""
	var lines: Array[String] = []
	for node in screen.find_children("*", "Label", true, false):
		if node.is_visible_in_tree():
			lines.append(node.text)
	return "\n".join(lines)

func show_upgrades(ids: Array[String], descriptions: Callable, level: int, rerolls: int = 0, unstable_available: bool = false, pending: int = 1, mutation_hints: Dictionary = {}, reroll_available: bool = true) -> void:
	var box := _panel()
	var ready := "%d %s READY" % [maxi(0, pending), "UPGRADE" if pending == 1 else "UPGRADES"]
	upgrade_header = label_at(box, "MEMORY RECONSTRUCTED  /  LEVEL %02d  /  %s" % [level, ready], 18, CYAN)
	label_at(box, "CHOOSE YOUR ADVANTAGE", 32)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)
	var first: Button
	for i in range(ids.size()):
		var id: String = ids[i]
		var text: String = descriptions.call(id)
		var predictions: Array = mutation_hints.get(id, [])
		var badge: String = ""
		for mutation in predictions:
			badge += ("\n" if not badge.is_empty() else "") + "MUTATES: " + str(Arsenal.MUTATIONS[mutation]["title"])
		# Reuse the existing blank line; do not move the card or touch target.
		var button := button_at(row, "0%d\n%s\n%s" % [i + 1, badge, text], func(): upgrade_selected.emit(id))
		button.custom_minimum_size = Vector2(292, 255)
		button.add_theme_font_size_override("font_size", 17)
		var card_color: Color = Color("ffe39b") if not predictions.is_empty() else Arsenal.color(id)
		button.add_theme_color_override("font_color", card_color)
		if not predictions.is_empty():
			for state_color in ["font_focus_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
				button.add_theme_color_override(state_color, card_color)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var card_style: StyleBoxFlat = button.get_theme_stylebox("normal").duplicate()
		card_style.border_width_left = 4
		card_style.border_color = card_color
		button.add_theme_stylebox_override("normal", card_style)
		if first == null:
			first = button
	var footer := HBoxContainer.new()
	box.add_child(footer)
	var caption_text := "4 WEAPON SLOTS // CHOOSE A DIRECTION"
	if not OS.has_feature("mobile"):
		var keys: Array[String] = []
		for index in range(ids.size()):
			keys.append(str(index + 1))
		caption_text = "4 SLOTS // KEYS %s TO SELECT" % "/".join(keys)
	if not reroll_available and rerolls > 0:
		caption_text = "ALL OPTIONS SHOWN // REROLLS KEPT"
	var caption := label_at(footer, caption_text, 14, MUTED)
	caption.name = "UpgradeChoiceHint"
	caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var reroll := button_at(footer, "REROLL  /  %d" % rerolls, func(): reroll_requested.emit())
	reroll.disabled = rerolls <= 0 or not reroll_available
	if unstable_available:
		var unstable := button_at(box, "UNSTABLE LINK // OPTIONAL POWER + COST FOR THIS RUN", func(): corruption_requested.emit())
		unstable.add_theme_color_override("font_color", Color("efa6ff"))
	first.grab_focus()

func show_corruption(protocol: CorruptionProtocol, player: SwarmPlayer, combat: CombatWorld, ranks: Dictionary, level: int) -> void:
	var box := _panel()
	label_at(box, "UNSTABLE TECHNOLOGY // OPTIONAL", 18, Color("efa6ff"))
	label_at(box, "POWER HAS A PRICE", 30)
	label_at(box, "Uses this level-up. Each link once. Costs last this run. Next link after 5 more levels.", 16, MUTED)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)
	for id in CorruptionProtocol.IDS:
		var button := button_at(row, protocol.description(id, player, combat, ranks), func(): corruption_selected.emit(id))
		button.custom_minimum_size = Vector2(300, 285)
		button.add_theme_font_size_override("font_size", 16)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.disabled = not protocol.eligible(id, level, ranks)
		button.add_theme_color_override("font_color", Color("efa6ff"))
	var back := button_at(box, "KEEP MY UPGRADE CHOICES // BACK", func(): corruption_return.emit())
	back.grab_focus()

func show_settings(settings: Dictionary, back: Callable) -> void:
	settings_return = back
	var box := _panel()
	box.custom_minimum_size.x = 540
	label_at(box, "SYSTEM SETTINGS", 30, CYAN)
	for key in ["master", "music", "sfx", "ui"]:
		var row := HBoxContainer.new()
		box.add_child(row)
		var label := label_at(row, key.to_upper(), 17, MUTED)
		label.custom_minimum_size.x = 130
		var slider := HSlider.new()
		slider.min_value = 0.0
		slider.max_value = 1.0
		slider.step = 0.05
		slider.value = float(settings[key])
		slider.custom_minimum_size = Vector2(300, 36)
		row.add_child(slider)
		slider.value_changed.connect(func(value: float): setting_changed.emit(key, value))
	var toggles := GridContainer.new()
	toggles.columns = 2
	toggles.add_theme_constant_override("h_separation", 14)
	box.add_child(toggles)
	for pair in [["shake", "Camera shake"], ["flashes", "Impact flashes"], ["performance_stats", "Performance stats"]]:
		var check := CheckButton.new()
		check.text = pair[1]
		check.custom_minimum_size.y = 56
		check.button_pressed = settings[pair[0]]
		toggles.add_child(check)
		if pair[0] == "performance_stats":
			perf_toggle = check
		check.toggled.connect(func(value: bool): setting_changed.emit(pair[0], value))
	var row := HBoxContainer.new()
	box.add_child(row)
	label_at(row, "3D + EFFECT QUALITY" if OS.has_feature("android") else "EFFECT QUALITY", 17, MUTED)
	var options := OptionButton.new()
	for name in ["LOW", "MEDIUM", "HIGH"]:
		options.add_item(name)
	options.selected = int(settings["quality"])
	row.add_child(options)
	options.item_selected.connect(func(index: int): setting_changed.emit("quality", index))
	var actions := HBoxContainer.new()
	box.add_child(actions)
	button_at(actions, "PERFORMANCE REPORT", func(): performance_report_requested.emit())
	var back_button := button_at(actions, "BACK", back)
	back_button.grab_focus()

func show_performance_report(report: Dictionary, back: Callable, clipboard_available: bool) -> void:
	var box := _panel()
	box.custom_minimum_size.x = 560
	label_at(box, "PERFORMANCE REPORT", 25, CYAN)
	var hint := label_at(box, "Enable Performance stats, play, then pause to review.\nOnly active combat is sampled. Nothing is sent online.", 16, MUTED)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var summary: Dictionary = report["summary"]
	var count: int = int(summary["observations"])
	var summary_text := "NO COMBAT OBSERVATIONS YET"
	if count > 0:
		summary_text = "%d COMBAT OBSERVATION%s\nENGINE FPS / MIN %.1f / MEDIAN %.1f / MAX %.1f" % [count, "" if count == 1 else "S", summary["minimum_reported_fps"], summary["median_reported_fps"], summary["maximum_reported_fps"]]
	performance_report_summary = label_at(box, summary_text, 16, CYAN)
	performance_report_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	performance_report_field = TextEdit.new()
	performance_report_field.editable = false
	performance_report_field.text = JSON.stringify(report, "  ", false)
	performance_report_field.add_theme_color_override("font_readonly_color", Color("c6dbe2"))
	performance_report_field.add_theme_font_size_override("font_size", 16)
	performance_report_field.custom_minimum_size = Vector2(0, 230)
	box.add_child(performance_report_field)
	performance_copy_status = label_at(box, "", 16, MUTED)
	var actions := HBoxContainer.new()
	box.add_child(actions)
	var copy := button_at(actions, "COPY REPORT", func(): performance_copy_requested.emit())
	copy.disabled = not clipboard_available
	if copy.disabled:
		performance_copy_status.text = "Clipboard unavailable on this platform."
	button_at(actions, "BACK TO SETTINGS", back).grab_focus()

func visible_performance_report() -> String:
	return performance_report_field.text if is_instance_valid(performance_report_field) and performance_report_field.is_visible_in_tree() else ""

func set_performance_copy_status(copied: bool) -> void:
	if is_instance_valid(performance_copy_status) and performance_copy_status.is_visible_in_tree():
		performance_copy_status.text = "Report copied." if copied else "Copy not verified. Please try again."

func set_performance_copy_pending() -> void:
	if is_instance_valid(performance_copy_status) and performance_copy_status.is_visible_in_tree():
		performance_copy_status.text = "Copying report..."

# Orthographic camera points along -Z. Keep the boss bearing in the existing
# title row, away from both attack telegraphs and the cyan memory pointer.
static func boss_bearing(offset: Vector3) -> String:
	var flat := Vector2(offset.x, offset.z)
	if flat.length_squared() < 1.0:
		return "CONTACT"
	var sector := posmod(roundi(flat.angle() / (PI / 4.0)), 8)
	return "%s %dm" % [["→", "↘", "↓", "↙", "←", "↖", "↑", "↗"][sector], ceili(flat.length())]

func update_pull(pickups: PickupSystem) -> void:
	var left := pickups.pull_remaining
	var detail := "16 m" if OS.has_feature("mobile") else "R / Y   16 m"
	if left > 0.0:
		detail = "%ds" % ceili(left)
	elif pickups.pull_empty_hint > 0.0:
		detail = "NO TARGET"
	pull_button.text = "XP PULL\n" + detail
	pull_gauge.value = 100.0 * (1.0 - left / PickupSystem.PULL_COOLDOWN)

func update_hud(player: SwarmPlayer, progress: RunProgression, combat: CombatWorld) -> void:
	var critical: bool = player.health.current <= player.health.maximum * CRITICAL_HULL_FRACTION
	health_label.text = "%s / %d HP + %d SHIELD" % ["HULL CRITICAL" if critical else operative_title, ceili(player.health.current), ceili(player.health.shield)]
	if critical != hull_critical:
		hull_critical = critical
		var hull_color: Color = CRITICAL_HULL_COLOR if critical else CYAN
		health_fill.bg_color = hull_color
		health_label.add_theme_color_override("font_color", hull_color)
	health_bar.value = 100.0 * player.health.current / player.health.maximum
	shield_bar.value = 100.0 * player.health.shield / maxf(1.0, player.health.max_shield)
	xp_bar.value = 100.0 * progress.xp / progress.threshold()
	xp_label.text = "MEMORY %d / %d  //  NEXT LEVEL %02d" % [progress.xp, progress.threshold(), progress.level + 1]
	status_label.text = "%s / 10:00     LV %02d     %d KILLS" % [clock(combat.director.elapsed), progress.level, combat.kills]
	var names: Array[String] = [Arsenal.equipped_title("pulse", combat.mutations)]
	for id in Arsenal.DATA:
		if progress.ranks.has(id):
			names.append(Arsenal.equipped_title(id, combat.mutations) + " %d" % progress.ranks[id])
	weapons_label.text = "   /   ".join(names) + "    [%d/4]" % progress.equipped()
	var boss: SwarmEnemy = combat.encounters.boss if combat.encounters.boss != null and combat.encounters.boss.active else combat.encounters.mini
	var boss_active := boss != null and boss.active
	# Give attack warnings priority over persistent loadout details.
	weapons_label.visible = not boss_active
	adaptation_label.visible = not boss_active
	corruption_label.visible = not boss_active
	corruption_bar.visible = not boss_active
	boss_bar.visible = boss_active
	boss_label.visible = boss_active
	boss_cue_label.visible = boss_active
	if boss_active:
		boss_cue_label.text = combat.encounters.cue(boss)
		boss_label.text = boss.definition.title + "  //  PHASE %d" % combat.encounters.phase
		boss_label.text += "   //   " + boss_bearing(boss.position - player.position)
		if boss.exposed_time > 0.0:
			boss_label.text += " // EXPOSED %.1fs" % maxf(0.1, boss.exposed_time)
		boss_bar.value = 100.0 * boss.hp / boss.max_hp
	_update_overclock(combat)
	sentry_label.visible = combat.sentry.enabled
	sentry_label.text = (("FIELD SENTRY %.1fs // NEXT DASH REPOSITIONS IT" % maxf(0.1, combat.sentry.remaining)) if combat.sentry.remaining > 0.0 else "ENGINEER // DASH TO DEPLOY A 3s SENTRY") if combat.sentry.enabled else ""
	var dash_ready: bool = player.dash_cooldown <= 0.0
	dash_gauge.value = 100.0 if dash_ready else clampf(100.0 * (1.0 - player.dash_cooldown / SwarmPlayer.DASH_COOLDOWN), 0.0, 99.99)
	if player.health.shield >= player.health.max_shield:
		defense_label.text = "SHIELD ONLINE"
	elif player.health.recharge_delay > 0.0:
		defense_label.text = ("SHIELD DOWN / RECHARGE IN %.1fs" if player.health.shield <= 0.0 else "RECHARGE IN %.1fs") % maxf(0.1, player.health.recharge_delay)
	else:
		defense_label.text = "SHIELD RECHARGING"
	dash_button.text = "DASH / READY" if dash_ready else "DASH / %.1fs" % maxf(0.1, player.dash_cooldown)
	if player.parry_feedback > 0.0 and not dash_ready:
		dash_button.text = "PARRY  -%.0fs\nDASH / %.1fs" % [SwarmPlayer.PARRY_REFUND, maxf(0.1, player.dash_cooldown)]
	adaptation_label.text = combat.adaptation.status()
	corruption_label.text = combat.corruption.status()
	corruption_bar.value = 100.0 * combat.corruption.accepted.size() / CorruptionProtocol.MAX_LINKS
	var time := combat.director.elapsed
	hint_label.visible = time < 22.0 and not boss_active
	if time < 10.0:
		hint_label.text = "DRAG LEFT SIDE TO MOVE     TAP DASH TO EVADE" if OS.has_feature("mobile") else "MOVE: WASD / LEFT STICK     DASH: SPACE / A"
	else:
		hint_label.text = "COLLECT MEMORY CRYSTALS TO UPGRADE // XP PULL DRAWS THEM IN FROM 16 m"
	notices.text = "STRIKER SIGNALS DETECTED • ORANGE LANES WARN OF CHARGES" if time > 22.0 and time < 29.0 else ("SENTRY SIGNALS DETECTED • AVOID VIOLET FIRING LANES" if time > 62.0 and time < 70.0 else "")
	if time >= 70.0 and time < 78.0 and not boss_active:
		notices.text = "DASH THROUGH A SHOT TO PARRY  //  DASH RECHARGES 1s SOONER"
	if time >= SpawnDirector.DURATION and combat.encounters.boss != null and combat.encounters.boss.active:
		notices.text = "EXTRACTION LOCKED  //  DESTROY THE ARCHITECT"
	elif combat.encounters.boss_defeated and time < SpawnDirector.DURATION:
		notices.text = "CORE SECURED  //  SURVIVE UNTIL 10:00"
	notices.visible = not notices.text.is_empty()
	if perf_label.visible and Time.get_ticks_msec() >= perf_next_sample_ms:
		perf_next_sample_ms = Time.get_ticks_msec() + 250
		var fps := Engine.get_frames_per_second()
		var timing := "%d FPS / %.1fms AVG FRAME" % [fps, 1000.0 / fps] if fps > 0 else "FPS WARMING UP"
		perf_label.text = "%s  •  ENEMIES %d  •  SHOTS %d  •  DRAWS %d  •  ENGINE %.1fMB" % [timing, combat.active_enemies, combat.active_projectiles, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0]

func set_performance_stats(enabled: bool) -> void:
	perf_label.visible = enabled
	perf_next_sample_ms = 0
	if is_instance_valid(perf_toggle):
		perf_toggle.set_pressed_no_signal(enabled)

func _update_overclock(combat: CombatWorld) -> void:
	var powered: bool = combat.overclock > 0.0
	var chaining: bool = combat.streak > 0 and combat.streak_time > 0.0
	surge_label.visible = powered or chaining
	surge_gauge.visible = powered or chaining
	if not surge_gauge.visible:
		surge_label.text = ""
		surge_gauge.value = 0
		return
	var next_at: int = (combat.streak / CombatWorld.CHAIN_KILLS + 1) * CombatWorld.CHAIN_KILLS
	if powered:
		surge_label.text = "OVERCLOCK %.1fs // FIRE RATE +%d%%" % [maxf(0.1, combat.overclock), roundi((CombatWorld.OVERCLOCK_RATE - 1.0) * 100)]
		if chaining:
			surge_label.text += " // CHAIN %d (NEXT %d)" % [combat.streak, next_at]
		surge_gauge.value = clampf(100.0 * combat.overclock / CombatWorld.OVERCLOCK_DURATION, 0, 100)
		surge_fill.bg_color = Color("b9f66b")
	else:
		var needed: int = next_at - combat.streak
		surge_label.text = "CHAIN %d // %d %s TO OVERCLOCK // BREAKS IN %.1fs" % [combat.streak, needed, "KILL" if needed == 1 else "KILLS", maxf(0.1, combat.streak_time)]
		surge_gauge.value = 100.0 * (combat.streak % CombatWorld.CHAIN_KILLS) / CombatWorld.CHAIN_KILLS
		surge_fill.bg_color = CYAN

static func clock(seconds: float) -> String:
	return "%02d:%02d" % [int(seconds) / 60, int(seconds) % 60]

func add_damage(at: Vector3, amount: float, critical: bool, enabled: bool) -> void:
	if not enabled or damage_texts.size() >= 36:
		return
	damage_texts.append({"at": at, "text": str(int(amount)), "life": 0.6, "critical": critical})

func _process(delta: float) -> void:
	# The combat HUD is hidden behind in-run menus; keep its read time intact.
	if screen == null or not hud_visible:
		toast_time = maxf(0.0, toast_time - delta)
	toast_frame.visible = toast_time > 0.0
	toast_frame.modulate.a = clampf(toast_time / 0.25, 0.0, 1.0)
	toast_title.visible = toast_time > 0.0
	toast_detail.visible = toast_time > 0.0
	if not hud_visible:
		backdrop.queue_redraw()
	for i in range(damage_texts.size() - 1, -1, -1):
		damage_texts[i]["life"] -= delta
		if damage_texts[i]["life"] <= 0.0:
			damage_texts.remove_at(i)
	joystick_canvas.queue_redraw()

func update_memory(delta: float, pickups: PickupSystem, player: SwarmPlayer, playing: bool) -> void:
	memory_visible = playing
	memory_origin = player.position
	if not playing:
		return
	memory_refresh -= delta
	if memory_refresh <= 0.0:
		memory_refresh = 0.25
		var previous: MeshInstance3D = memory_packet if is_instance_valid(memory_packet) else null
		memory_packet = pickups.memory_target(player.position, player.magnet + 0.6, previous)
	if is_instance_valid(memory_packet):
		var offset := memory_packet.position - player.position
		offset.y = 0.0
		memory_visible = memory_packet.visible and offset.length() > player.magnet + 0.6
	else:
		memory_visible = false

func _draw_memory() -> void:
	if not memory_visible or not is_instance_valid(memory_packet):
		return
	if world_camera.is_position_behind(memory_origin) or world_camera.is_position_behind(memory_packet.position):
		return
	var center := world_camera.unproject_position(memory_origin)
	var target := world_camera.unproject_position(memory_packet.position)
	var direction := (target - center).normalized()
	if direction.length_squared() < 0.5:
		return
	var tip := center + direction * 70.0
	var side := direction.orthogonal() * 6.0
	joystick_canvas.draw_line(center + direction * 49.0, tip, CYAN, 2.0, true)
	joystick_canvas.draw_polyline(PackedVector2Array([tip - direction * 9.0 + side, tip, tip - direction * 9.0 - side]), CYAN, 2.0, true)
	var offset := memory_packet.position - memory_origin
	offset.y = 0.0
	var text := "MEMORY %dm" % ceili(offset.length())
	var text_size := ThemeDB.fallback_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15)
	# Fixed below-player label stays away from top HUD and bottom touch controls.
	var label_point := center + Vector2(-text_size.x * 0.5, 99)
	joystick_canvas.draw_style_box(memory_backing, Rect2(label_point - Vector2(5, 16), text_size + Vector2(10, 6)))
	joystick_canvas.draw_string(ThemeDB.fallback_font, label_point, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, CYAN)

func _draw_feedback() -> void:
	if not hud_visible or screen != null:
		return
	if input_router != null:
		var center := input_router.origin if input_router.touch_id >= 0 else Vector2(120, root.size.y - 110)
		joystick_canvas.draw_circle(center, 70, Color(0.3, 0.8, 0.8, 0.08))
		joystick_canvas.draw_arc(center, 70, 0, TAU, 40, Color(0.4, 0.9, 0.8, 0.4), 2.0)
		joystick_canvas.draw_circle(center + input_router.stick * 60, 23, Color(0.4, 0.9, 0.8, 0.4))
	if world_camera == null:
		return
	_draw_memory()
	for item in damage_texts:
		var at: Vector3 = item["at"] + Vector3(0, 1.5 + (0.6 - item["life"]) * 2.0, 0)
		if not world_camera.is_position_behind(at):
			var point := world_camera.unproject_position(at)
			joystick_canvas.draw_string(ThemeDB.fallback_font, point, item["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, 24 if item["critical"] else 17, Color("ffe990") if item["critical"] else Color("d6ffed"))

func toast(title: String, detail: String, color: Color = CYAN) -> void:
	toast_title.text = title
	toast_title.add_theme_color_override("font_color", color)
	toast_detail.text = detail
	toast_time = 3.0
	toast_frame.modulate.a = 1.0
	toast_frame.show()
	toast_title.show()
	toast_detail.show()

func _draw_brand() -> void:
	if hud_visible:
		return
	var size := root.size
	backdrop.draw_rect(Rect2(Vector2.ZERO, size), Color(0.01, 0.025, 0.045, 0.6))
	var origin := Vector2(size.x * 0.82, size.y * 0.5)
	var angle := Time.get_ticks_msec() * 0.0001
	for i in range(3):
		var radius: float = 150.0 + i * 55
		backdrop.draw_arc(origin, radius, angle + i, angle + i + PI * 1.65, 80, Color(0.23, 0.63, 0.62, 0.18), 2.0)
	for i in range(12):
		var y: float = i * 70.0
		backdrop.draw_line(Vector2(0, y), Vector2(size.x, y), Color(0.2, 0.4, 0.5, 0.06), 1)

func show_lab(data: Dictionary, back: Callable, message: String = "") -> void:
	set_hud(false)
	var box := _panel()
	label_at(box, "THE FOUNDRY  //  %d SALVAGE" % int(data["salvage"]), 32, CYAN)
	label_at(box, message if not message.is_empty() else "Banked every 30s, at boss recovery and on exit. Defeat keeps earned salvage.", 16, MUTED)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)
	for id in Research.UPGRADES:
		var definition: Dictionary = Research.UPGRADES[id]
		var card := VBoxContainer.new()
		card.custom_minimum_size.x = 280
		row.add_child(card)
		label_at(card, definition["title"], 18, CYAN)
		label_at(card, definition["description"], 15, MUTED)
		var rank: int = int(data["research"].get(id, 0))
		var cost := Research.cost(data, id)
		label_at(card, "RANK %d / %d" % [rank, definition["costs"].size()], 15)
		var purchase := button_at(card, "MAXED" if cost < 0 else "RESEARCH // %d" % cost, func(): research_requested.emit(id))
		purchase.disabled = cost < 0 or cost > int(data["salvage"])
	label_at(box, "STARTING KITS // EACH HAS A TRADEOFF", 19, Color("ffe39b"))
	var unlocked := Research.unlocked(data)
	var kits := GridContainer.new()
	kits.columns = 2
	kits.add_theme_constant_override("h_separation", 12)
	box.add_child(kits)
	for id in Research.KITS:
		var kit: Dictionary = Research.KITS[id]
		var requirement := ""
		if not unlocked.has(id):
			requirement = "  LOCKED: %d/150 lifetime kills" % mini(150, int(data["salvaged_kills"])) if id == "conductor" else ("  LOCKED: defeat the Architect" if id == "engineer" else "  LOCKED: defeat the Warden")
		# A dedicated line keeps requirements legible in the two-column layout.
		requirement = "\n" + requirement.strip_edges() if not requirement.is_empty() else ""
		var text: String = kit["title"] + ("  [SELECTED]" if data["selected_kit"] == id else "") + requirement + "\n" + kit["description"]
		var select := button_at(kits, text, func(): kit_selected.emit(id))
		select.add_theme_font_size_override("font_size", 16)
		select.disabled = not unlocked.has(id) or data["selected_kit"] == id
	var back_button := button_at(box, "BACK", back)
	back_button.grab_focus()

func show_backup(code: String = "", message: String = "") -> void:
	var box := _panel()
	box.custom_minimum_size.x = 560
	label_at(box, "PROGRESS BACKUP", 30, CYAN)
	label_at(box, "Transfer salvage, research, unlocks and settings.\nCurrent deployment equipment is not included.", 17, MUTED)
	var field := TextEdit.new()
	field.text = code
	field.custom_minimum_size = Vector2(560, 100)
	field.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	field.placeholder_text = "Paste a NULL//SWARM backup code here"
	box.add_child(field)
	var row := HBoxContainer.new()
	box.add_child(row)
	button_at(row, "EXPORT MY PROGRESS", func(): backup_export_requested.emit())
	button_at(row, "PASTE CODE", func(): field.text = DisplayServer.clipboard_get())
	button_at(box, "PREVIEW RESTORE", func(): backup_preview_requested.emit(field.text))
	button_at(box, "PREVIEW PREVIOUS SAVE", func(): backup_recovery_requested.emit())
	label_at(box, message, 16, CYAN)
	button_at(box, "COMMAND MENU", func(): return_menu.emit())

func show_backup_confirmation(current: Dictionary, imported: Dictionary) -> void:
	var box := _panel()
	box.custom_minimum_size.x = 560
	label_at(box, "RESTORE THIS PROGRESS?", 29, CYAN)
	label_at(box, "Current: %d salvage / %d deployments\nBackup: %d salvage / %d deployments" % [current["salvage"], current["runs"], imported["salvage"], imported["runs"]], 20)
	label_at(box, "Replaces progression and settings. Values are not added.\nA local recovery copy is kept before applying the backup.", 17, MUTED)
	button_at(box, "RESTORE THIS BACKUP", func(): backup_restore_requested.emit())
	button_at(box, "CANCEL", func(): backup_requested.emit())
