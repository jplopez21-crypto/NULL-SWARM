extends SceneTree

var checks: int = 0
var failures: Array[String] = []

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures.append(message)
		push_error(message)

func settle() -> void:
	for i in range(4):
		await process_frame

func click(game: Node3D, label: String) -> void:
	for button in game.ui.root.find_children("*", "Button", true, false):
		if not button.is_visible_in_tree() or not button.text.contains(label):
			continue
		var point: Vector2 = button.get_global_rect().get_center()
		var motion := InputEventMouseMotion.new()
		motion.position = point
		root.push_input(motion, true)
		var press := InputEventMouseButton.new()
		press.position = point
		press.button_index = MOUSE_BUTTON_LEFT
		press.button_mask = MOUSE_BUTTON_MASK_LEFT
		press.pressed = true
		root.push_input(press, true)
		var release: InputEventMouseButton = press.duplicate()
		release.pressed = false
		release.button_mask = 0
		root.push_input(release, true)
		return
	check(false, "missing clickable GUI control: " + label)

func retained_until_frame_end(panel: PanelContainer) -> bool:
	return is_instance_valid(panel) and panel.is_inside_tree() and not panel.visible and panel.is_queued_for_deletion()

func run() -> void:
	root.size = Vector2i(1280, 720)
	var game: Node3D = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.set_physics_process(false)
	game.save.path = "user://qa_gui_dispatch.json"
	game.save.data = SaveStore.defaults()
	game.audio.shutdown()
	await settle()
	var old_panel: PanelContainer = game.ui.screen
	click(game, "DEPLOY")
	check(game.state == game.State.PLAYING, "real GUI click deploys the operative")
	check(retained_until_frame_end(old_panel), "deploy hides panel without detaching during GUI dispatch")
	await settle()
	check(not is_instance_valid(old_panel), "retired panel is freed at frame end")
	game.combat.streak = 3
	game.combat.streak_time = 2.0
	game.ui.update_hud(game.player, game.progress, game.combat)
	check(game.ui.surge_gauge.is_visible_in_tree() and game.ui.hint_label.is_visible_in_tree(), "active combat exposes a real chain gauge and onboarding hint")
	game.ui.toast("UPGRADE LINKED", "AMPLIFIED PULSE // RANK 1 // ACTIVE")
	game.ui._process(0)
	game.open_build()
	check(game.state == game.State.PLAYING and game.ui.screen == null, "build view cannot open during active combat")
	click(game, "PAUSE")
	check(game.state == game.State.PAUSED, "real GUI pause click pauses gameplay")
	check(not game.ui.surge_label.is_visible_in_tree() and not game.ui.hint_label.is_visible_in_tree() and not game.ui.dash_button.is_visible_in_tree(), "pause immediately removes combat readouts and touch controls behind the fading panel")
	var paused_notice: float = game.ui.toast_time
	game.ui._process(5)
	check(game.ui.toast_time == paused_notice and not game.ui.toast_frame.is_visible_in_tree(), "paused announcement preserves read time while hidden")
	await settle()
	var frozen_build_clock: float = game.combat.director.elapsed
	var frozen_build_rng: int = game.combat.rng.state
	var frozen_build_save: Dictionary = game.save.data.duplicate(true)
	var frozen_build_ranks: Dictionary = game.progress.ranks.duplicate(true)
	# Presentation fixture: ranked passives plus non-passive/unknown counters.
	game.progress.ranks = {"rate": 2, "shield": 1, "repair": 4, "unknown": 99}
	frozen_build_ranks = game.progress.ranks.duplicate(true)
	old_panel = game.ui.screen
	click(game, "BUILD // MUTATIONS")
	check(retained_until_frame_end(old_panel), "build transition safely retires pause panel during dispatch")
	await settle()
	var build_text: String = game.ui.visible_build_text()
	check(build_text.contains("PASSIVE UPLINKS // RAPID CYCLER 2/7   •   AEGIS CAPACITOR 1/5") and not build_text.contains("UNKNOWN") and not build_text.contains("REPAIR"), "GUI build guide reports current passive ranks/caps while ignoring repair and unknown counters")
	check(build_text.contains("WEAPONS 1/4") and build_text.contains("AMPLIFIED PULSE 0/3") and build_text.contains("ARCSTORM RIFLE") and build_text.contains("SOLAR HALO") and build_text.contains("SINGULARITY LANCE"), "actual GUI opens complete current-loadout and mutation guide")
	game._physics_process(10)
	check(game.state == game.State.PAUSED and game.combat.director.elapsed == frozen_build_clock and game.combat.rng.state == frozen_build_rng and game.save.data == frozen_build_save and game.progress.ranks == frozen_build_ranks, "opening guide advances no combat RNG progression or save state")
	old_panel = game.ui.screen
	click(game, "CORRUPTION //")
	check(retained_until_frame_end(old_panel), "corruption review safely retires the build panel during dispatch")
	await settle()
	var clean_review: String = game.ui.visible_build_text()
	check(clean_review.contains("ACTIVE CORRUPTION") and clean_review.contains("CLEAN SIGNAL") and clean_review.contains("NEXT OPTIONAL LINK // LEVEL 5") and not clean_review.contains("GAIN //"), "actual GUI shows an honest clean review and next link level")
	game._physics_process(10)
	check(game.state == game.State.PAUSED and game.combat.director.elapsed == frozen_build_clock and game.combat.rng.state == frozen_build_rng and game.save.data == frozen_build_save and game.progress.ranks == frozen_build_ranks and game.combat.corruption.accepted.is_empty() and game.combat.corruption.next_level == 5, "corruption inspection changes no gameplay progression protocol or save state")
	old_panel = game.ui.screen
	click(game, "BACK TO BUILD")
	check(retained_until_frame_end(old_panel), "review Back safely retires its panel during dispatch")
	await settle()
	check(game.ui.visible_build_text() == build_text and game.state == game.State.PAUSED, "review returns to the identical earned build without resuming")
	game.ui.set_hud(true)
	game.ui.update_hud(game.player, game.progress, game.combat)
	check(not game.ui.surge_gauge.is_visible_in_tree() and not game.ui.hint_label.is_visible_in_tree(), "HUD refresh cannot expose combat readouts through a nested build modal")
	game.progress.ranks.clear()
	old_panel = game.ui.screen
	click(game, "BACK TO PAUSE")
	check(game.state == game.State.PAUSED and retained_until_frame_end(old_panel), "build back returns to pause without resuming")
	await settle()
	check(game.ui.visible_build_text().is_empty(), "retired guide contributes no visible diagnostic text")
	old_panel = game.ui.screen
	click(game, "SETTINGS")
	check(retained_until_frame_end(old_panel), "settings transition preserves current dispatch target")
	await settle()
	check(game.ui.screen != null, "settings panel remains usable")
	check(not game.ui.column.is_visible_in_tree(), "nested settings preserve modal HUD suppression")
	var report_time: float = game.combat.director.elapsed
	var report_rng: int = game.combat.rng.state
	var report_save: Dictionary = game.save.data.duplicate(true)
	var old_observations: Array = game.performance_history.samples.duplicate(true)
	click(game, "PERFORMANCE REPORT")
	await settle()
	var report: Dictionary = JSON.parse_string(game.ui.visible_performance_report())
	check(report["status"] == "empty" and not game.ui.performance_report_field.editable and game.ui.performance_report_summary.text == "NO COMBAT OBSERVATIONS YET", "real GUI opens an honest read-only empty performance report")
	game._process(1)
	game._physics_process(1)
	check(game.state == game.State.PAUSED and game.combat.director.elapsed == report_time and game.combat.rng.state == report_rng and game.save.data == report_save and game.performance_history.samples == old_observations, "viewing a paused report cannot sample menu FPS or alter combat RNG or progression")
	if not DisplayServer.has_feature(DisplayServer.FEATURE_CLIPBOARD):
		game.copy_performance_report()
		check(game.ui.performance_copy_status.text.contains("not verified"), "unsupported clipboard never claims report-copy success")
	else:
		game.copy_performance_report()
		await settle()
		check(JSON.parse_string(DisplayServer.clipboard_get()) == report and game.ui.performance_copy_status.text == "Report copied.", "supported clipboard receives the actual report data")
	# Explicit fake OS backend: native clipboard execution remains Android coverage.
	var clipboard: Dictionary = {"pending": "", "reads": 0, "writes": 0}
	game.report_clipboard_available = func() -> bool: return true
	game.report_clipboard_write = func(text: String) -> void:
		clipboard["pending"] = text
		clipboard["writes"] += 1
	game.report_clipboard_read = func() -> String:
		clipboard["reads"] += 1
		return clipboard["pending"] if clipboard["reads"] >= 3 else "previous clipboard contents"
	game.copy_performance_report()
	game.copy_performance_report()
	check(game.ui.performance_copy_status.text == "Copying report..." and clipboard["writes"] == 1, "copy waits honestly for readback and coalesces duplicate taps")
	for i in range(6):
		await process_frame
	check(game.ui.performance_copy_status.text == "Report copied." and clipboard["reads"] == 3 and game.report_copy_pending.is_empty() and JSON.parse_string(clipboard["pending"]) == report and not clipboard["pending"].contains("\n"), "delayed clipboard readback preserves complete compact data without blocking or inventing success")
	game.report_clipboard_read = func() -> String: return "blocked clipboard"
	game.copy_performance_report()
	await create_timer(3.2).timeout
	check(game.ui.performance_copy_status.text.contains("not verified") and game.report_copy_pending.is_empty(), "supported but denied clipboard times out without claiming success")
	game.copy_performance_report()
	click(game, "BACK TO SETTINGS")
	await settle()
	check(game.ui.visible_performance_report().is_empty() and game.state == game.State.PAUSED and game.report_copy_pending.is_empty(), "report back cancels pending verification and restores Settings without resuming combat")
	click(game, "Performance stats")
	await settle()
	check(game.save.data["settings"]["performance_stats"] and game.ui.perf_label.visible and game.save._read(game.save.path)["settings"]["performance_stats"], "GUI diagnostic toggle applies and saves its boolean preference")
	var shortcut := InputEventKey.new()
	shortcut.keycode = KEY_F3
	shortcut.physical_keycode = KEY_F3
	shortcut.pressed = true
	root.push_input(shortcut, true)
	check(not game.save.data["settings"]["performance_stats"] and not game.ui.perf_toggle.button_pressed, "F3 updates saved preference and visible settings control")
	shortcut.echo = true
	root.push_input(shortcut, true)
	check(not game.save.data["settings"]["performance_stats"], "held F3 repeat cannot toggle diagnostics repeatedly")
	shortcut.echo = false
	root.push_input(shortcut, true)
	check(game.save.data["settings"]["performance_stats"] and game.ui.perf_toggle.button_pressed, "F3 can re-enable the same touch preference")
	old_panel = game.ui.screen
	click(game, "BACK")
	check(retained_until_frame_end(old_panel), "back transition safely retires settings panel")
	await settle()
	old_panel = game.ui.screen
	click(game, "RESUME")
	check(game.state == game.State.PLAYING and retained_until_frame_end(old_panel), "resume click safely returns to combat")
	await settle()
	game._process(0)
	check(game.ui.perf_label.is_visible_in_tree() and game.ui.perf_label.text.contains("ENEMIES") and game.ui.perf_label.text.contains("FPS"), "saved diagnostics are visible with real HUD data on resume")
	check(game.ui.surge_gauge.is_visible_in_tree() and game.ui.hint_label.is_visible_in_tree() and game.ui.dash_button.is_visible_in_tree(), "resume restores unchanged combat feedback and touch controls")
	check(game.ui.toast_frame.is_visible_in_tree() and game.ui.toast_time > 0 and game.ui.toast_title.text == "UPGRADE LINKED", "Resume restores the pending announcement after nested menus")
	# A real XP overflow must display and consume every pending choice once.
	game.progress.add_xp(100)
	game.show_upgrade()
	await settle()
	check(game.progress.pending == 3 and game.ui.upgrade_header.text.contains("3 UPGRADES READY"), "XP overflow shows all three pending choices")
	check(not game.ui.column.is_visible_in_tree(), "earned upgrade offers hide combat HUD without hiding the cards")
	var upgrade_notice: float = game.ui.toast_time
	game.ui._process(5)
	check(game.ui.toast_time == upgrade_notice and not game.ui.toast_frame.is_visible_in_tree(), "queued upgrade panel cannot consume hidden announcement read time")
	var frozen_clock: float = game.combat.director.elapsed
	game._physics_process(5.0)
	check(game.combat.director.elapsed == frozen_clock, "queued selection keeps combat paused")
	var rerolls_before: int = game.progress.rerolls
	var ranks_before: Dictionary = game.progress.ranks.duplicate()
	click(game, "REROLL")
	await settle()
	check(game.progress.pending == 3 and game.progress.rerolls == rerolls_before - 1 and game.progress.ranks == ranks_before and game.ui.upgrade_header.text.contains("3 UPGRADES READY"), "real reroll changes offers without spending a queued upgrade")
	old_panel = game.ui.screen
	click(game, "01\n")
	check(game.state == game.State.UPGRADING and game.progress.pending == 2 and game.ui.upgrade_header.text.contains("2 UPGRADES READY") and retained_until_frame_end(old_panel), "first queued GUI choice safely advances to two remaining")
	check(not game.ui.column.is_visible_in_tree(), "queued upgrade transition keeps combat HUD hidden")
	await settle()
	ranks_before = game.progress.ranks.duplicate()
	game.select_upgrade("not-offered")
	check(game.progress.pending == 2 and game.progress.ranks == ranks_before, "invalid selection cannot spend a queued choice")
	click(game, "01\n")
	await settle()
	check(game.state == game.State.UPGRADING and game.progress.pending == 1 and game.ui.upgrade_header.text.contains("1 UPGRADE READY"), "second queued GUI choice shows singular final upgrade")
	var last_choice: String = game.offered[0]
	click(game, "01\n")
	await settle()
	check(game.state == game.State.PLAYING and game.progress.pending == 0, "last queued GUI choice resumes combat")
	check(game.ui.column.is_visible_in_tree() and game.ui.dash_button.is_visible_in_tree(), "final upgrade selection restores playable HUD")
	check(game.ui.toast_frame.is_visible_in_tree() and game.ui.toast_title.text == "UPGRADE LINKED" and game.ui.toast_time > 0, "final earned upgrade resumes with a visible confirmation")
	game.ui.toast("SIGNAL LINKED", "Read-time and fade fixture")
	game.ui._process(2.9)
	check(game.ui.toast_frame.visible and game.ui.toast_frame.modulate.a > 0 and game.ui.toast_frame.modulate.a < 1, "announcement fades only near the end of active read time")
	game.ui._process(1)
	check(game.ui.toast_time == 0 and not game.ui.toast_frame.visible, "expired announcement releases its visible panel")
	ranks_before = game.progress.ranks.duplicate()
	game.select_upgrade(last_choice)
	check(game.progress.pending == 0 and game.progress.ranks == ranks_before, "repeated final selection cannot apply an extra upgrade")
	# A corruption link replaces exactly one of two staged legal level-five choices.
	game.progress.level = 5
	game.progress.pending = 2
	game.show_upgrade()
	await settle()
	var offer_before: Array = game.offered.duplicate()
	var rng_before: int = game.combat.rng.state
	click(game, "UNSTABLE LINK")
	await settle()
	check(game.corruption_panel and game.progress.pending == 2, "opening corruption preserves queued choices")
	click(game, "KEEP MY UPGRADE CHOICES")
	await settle()
	check(game.progress.pending == 2 and game.offered == offer_before and game.combat.rng.state == rng_before and game.ui.upgrade_header.text.contains("2 UPGRADES READY"), "declining corruption restores the same queued offer and count")
	var hull_before: float = game.player.health.maximum
	click(game, "UNSTABLE LINK")
	await settle()
	click(game, CorruptionProtocol.TITLES["redline"])
	await settle()
	check(game.state == game.State.UPGRADING and game.progress.pending == 1 and game.player.health.maximum == hull_before - CorruptionProtocol.HEALTH_COST and game.ui.upgrade_header.text.contains("1 UPGRADE READY"), "accepted corruption consumes exactly one queued choice and applies its cost")
	click(game, "01\n")
	await settle()
	check(game.state == game.State.PLAYING and game.progress.pending == 0, "ordinary choice after corruption completes the queue")
	click(game, "PAUSE")
	await settle()
	click(game, "BUILD // MUTATIONS")
	await settle()
	var linked_rng: int = game.combat.rng.state
	var linked_ranks: Dictionary = game.progress.ranks.duplicate(true)
	var linked_save: Dictionary = game.save.data.duplicate(true)
	var linked_hp: float = game.player.health.maximum
	click(game, "CORRUPTION //")
	await settle()
	var linked_text: String = game.ui.visible_build_text()
	check(linked_text.contains("1/3 UNSTABLE LINKS") and linked_text.contains("REDLINE SYNC") and linked_text.contains("GAIN // Weapon cycles +30%") and linked_text.contains("COST // Maximum HP -20") and not linked_text.contains("FRACTURED CHAMBER"), "accepted Redline GUI review exposes its actual benefit/cost without unowned links")
	game._physics_process(10)
	check(game.player.health.maximum == linked_hp and game.combat.corruption.accepted == ["redline"] and game.combat.corruption.next_level == 10 and game.combat.rng.state == linked_rng and game.progress.ranks == linked_ranks and game.save.data == linked_save, "reviewing an accepted link cannot reapply its cost or change protocol RNG ranks or save")
	click(game, "BACK TO BUILD")
	await settle()
	click(game, "BACK TO PAUSE")
	await settle()
	click(game, "RESUME")
	await settle()
	check(game.state == game.State.PLAYING and game.player.health.maximum == linked_hp and game.combat.corruption.accepted == ["redline"], "active corruption review navigation returns to combat with the same paid cost")
	# Mid-build fixtures verify both prerequisite cards without promising completion.
	for recipe in [{"ranks": {"damage": 2, "arc": 1}, "offers": ["damage", "arc", "speed"], "text": "Pulse 2/3 + Arc 1/3"}, {"ranks": {"orbit": 1, "thermal": 2}, "offers": ["orbit", "thermal", "speed"], "text": "Orbitals 1/3 + Thermal 2/3"}, {"ranks": {"rail": 2, "magnet": 1}, "offers": ["rail", "magnet", "speed"], "text": "Rail 2/3 + Tether 1/3"}]:
		game.start_run()
		game.progress.ranks = recipe["ranks"].duplicate()
		game.progress.level = 5
		game.progress.pending = 1
		game.offered.assign(recipe["offers"])
		game.state = game.State.UPGRADING
		var recipe_rng: int = game.combat.rng.state
		var recipe_save: Dictionary = game.save.data.duplicate(true)
		game._render_upgrades()
		await settle()
		var matching_cards: int = 0
		var false_finisher: bool = false
		for button in game.ui.screen.find_children("*", "Button", true, false):
			if button.text.contains(recipe["text"]):
				matching_cards += 1
			false_finisher = false_finisher or button.text.contains("MUTATES:")
		check(matching_cards == 2, "both prerequisite cards show the same current recipe progress")
		check(not false_finisher and game.combat.mutations.is_empty(), "partial recipe counters cannot promise or activate a mutation")
		game._physics_process(2.0)
		check(game.progress.ranks == recipe["ranks"] and game.progress.pending == 1 and game.progress.rerolls == 2 and game.combat.rng.state == recipe_rng and game.save.data == recipe_save and game.combat.director.elapsed == 0, "rendering recipe counters changes no offers ranks choices RNG time or save")
	# A synthetic legal near-mutation build exercises actual card GUI dispatch.
	game.start_run()
	game.progress.ranks = {"damage": 2, "arc": 3}
	game.combat.weapon.damage += 12.0
	game.combat.update_build(game.progress.ranks)
	game.progress.level = 7
	game.progress.pending = 1
	game.offered.assign(["damage", "speed", "shield"])
	game.state = game.State.UPGRADING
	var preview_rng: int = game.combat.rng.state
	var preview_ranks: Dictionary = game.progress.ranks.duplicate(true)
	var preview_clock: float = game.combat.director.elapsed
	game._render_upgrades()
	await settle()
	var predicted: Button
	for button in game.ui.screen.find_children("*", "Button", true, false):
		if button.text.begins_with("01\n"):
			predicted = button
	check(predicted != null and predicted.text.contains("MUTATES: ARCSTORM RIFLE") and predicted.get_theme_stylebox("normal").border_color == Color("ffe39b") and predicted.get_theme_color("font_focus_color") == Color("ffe39b"), "real finisher card names and highlights the evolved weapon while focused")
	check(predicted.text.contains("Pulse 2/3 + Arc 3/3"), "finisher shows current counters alongside the forecasted mutation badge")
	game._physics_process(2.0)
	check(game.progress.ranks == preview_ranks and game.progress.pending == 1 and game.combat.mutations.is_empty() and game.combat.rng.state == preview_rng and game.combat.director.elapsed == preview_clock, "rendering mutation forecasts cannot spend choices, mutate weapons, advance combat or consume RNG")
	click(game, "AMPLIFIED PULSE")
	await settle()
	check(game.state == game.State.PLAYING and game.progress.pending == 0 and game.progress.ranks["damage"] == 3 and game.combat.mutations.has("arcstorm") and game.ui.toast_title.text == "WEAPON MUTATION", "actual forecast pick activates exactly its advertised mutation through normal selection")
	game.progress.pending = 1
	game.state = game.State.UPGRADING
	game.offered.assign(["damage", "speed", "shield"])
	game._render_upgrades()
	await settle()
	var repeated_badge := false
	for button in game.ui.screen.find_children("*", "Button", true, false):
		repeated_badge = repeated_badge or button.text.contains("MUTATES:")
	check(not repeated_badge, "active recipes do not leave a stale mutation badge on future offers")
	var state_before_analysis: int = game.state
	game.open_run_analysis()
	check(game.state == state_before_analysis and game.state != game.State.RESULTS and game.ui.visible_run_analysis().is_empty(), "analysis cannot open before run results")
	game.combat.damage_by_weapon = {"pulse": 50.5, "arcstorm": 25.0, "drone": 24.5}
	game.finish_run(false)
	await settle()
	var analysis_save: Dictionary = game.save.data.duplicate(true)
	var analysis_time: float = game.combat.director.elapsed
	var analysis_rng: int = game.combat.rng.state
	var analysis_ranks: Dictionary = game.progress.ranks.duplicate(true)
	for visit in range(2):
		old_panel = game.ui.screen
		click(game, "RUN ANALYSIS")
		check(retained_until_frame_end(old_panel), "analysis transition preserves the clicked results control during GUI dispatch")
		await settle()
		var analysis_text: String = game.ui.visible_run_analysis()
		check(analysis_text.contains("ARCSTORM RIFLE") and analysis_text.contains("PULSE SHOTS") and analysis_text.contains("ARCSTORM CHAINS") and analysis_text.contains("DRONE SYSTEMS") and analysis_text.contains("50.5%") and analysis_text.contains("25.0%") and analysis_text.contains("24.5%"), "actual analysis control shows build context and every accurately attributed damage share")
		check(analysis_text.contains("Hive and field sentry") and analysis_text.contains("Support, slows and shields"), "analysis explains combined sentry damage and unmeasured utility")
		game._process(5.0)
		game._physics_process(5.0)
		if visit == 0:
			var cancel := InputEventJoypadButton.new()
			cancel.button_index = JOY_BUTTON_B
			cancel.pressed = true
			root.push_input(cancel, true)
		else:
			click(game, "BACK TO RESULTS")
		await settle()
		check(game.ui.visible_run_analysis().is_empty() and game.state == game.State.RESULTS, "analysis back returns to the same completed run")
		check(game.combat.director.elapsed == analysis_time and game.combat.rng.state == analysis_rng and game.save.data == analysis_save and game.progress.ranks == analysis_ranks, "repeated analysis visits advance no time RNG ranks saves or reward ledger")
	game.go_menu()
	await settle()
	click(game, "PROGRESS BACKUP")
	await settle()
	check(game.ui.screen.find_children("*", "TextEdit", true, false).size() == 1, "backup screen opens through real GUI dispatch")
	var entry: TextEdit = game.ui.screen.find_children("*", "TextEdit", true, false)[0]
	entry.text = game.save.backup_code()
	click(game, "PREVIEW RESTORE")
	await settle()
	check(not game.pending_backup_code.is_empty(), "valid backup opens confirmation through touchable preview control")
	click(game, "CANCEL")
	await settle()
	check(game.pending_backup_code.is_empty(), "cancel discards pending restore without applying")
	entry = game.ui.screen.find_children("*", "TextEdit", true, false)[0]
	entry.text = game.save.backup_code()
	click(game, "PREVIEW RESTORE")
	await settle()
	game.change_setting("performance_stats", false)
	click(game, "RESTORE THIS BACKUP")
	await settle()
	check(game.pending_backup_code.is_empty() and FileAccess.file_exists(game.save.path + ".pre-import"), "confirmed GUI restore keeps recovery copy")
	check(game.save.data["settings"]["performance_stats"] and game.ui.perf_label.visible and not game.ui.perf_label.is_visible_in_tree(), "backup restore reapplies saved diagnostics without leaking HUD into menus")
	game.end_deployment()
	check(game.state == game.State.MENU, "end deployment cannot complete a menu without a run")
	game.start_run()
	game.end_deployment()
	check(game.state == game.State.PLAYING and not game.result_aborted, "end deployment requires the deliberate paused action")
	click(game, "PAUSE")
	await settle()
	var end_time: float = game.combat.director.elapsed
	var end_rng: int = game.combat.rng.state
	var end_health: float = game.player.health.current
	var end_runs: int = game.save.data["runs"]
	click(game, "END DEPLOYMENT")
	await settle()
	check(game.state == game.State.RESULTS and game.result_aborted and not game.result_won and game.ui.results_heading.text == "DEPLOYMENT ENDED", "actual paused End Deployment opens honest non-victory results")
	check(game.save.data["runs"] == end_runs + 1 and game.combat.director.elapsed == end_time and game.combat.rng.state == end_rng and game.player.health.current == end_health, "ending records exactly one run without combat time RNG or damage")
	var ended_save: Dictionary = game.save.data.duplicate(true)
	game.end_deployment()
	game.finish_run(false)
	check(game.save.data == ended_save, "repeated end and depletion cannot award or record a completed deployment twice")
	click(game, "RUN ANALYSIS")
	await settle()
	check(not game.ui.visible_run_analysis().is_empty(), "manually ended deployments expose the real analysis control")
	click(game, "BACK TO RESULTS")
	await settle()
	check(game.ui.results_heading.text == "DEPLOYMENT ENDED" and game.save.data == ended_save, "analysis Back preserves voluntary-end wording and ledger")
	click(game, "REDEPLOY")
	await settle()
	check(game.state == game.State.PLAYING and not game.result_aborted, "redeploy clears voluntary-end reason")
	game.finish_run(false)
	await settle()
	check(game.ui.results_heading.text == "SIGNAL LOST", "subsequent actual defeat keeps its death wording")
	game.start_run()
	game.finish_run(true)
	await settle()
	check(game.ui.results_heading.text == "EXTRACTION COMPLETE" and game.result_won and not game.result_aborted, "subsequent victory keeps its extraction wording")
	await test_upgrade_shortcuts(game)
	await test_hull_alert(game)
	await test_reroll_input(game)
	game.audio.shutdown()
	await create_timer(0.2).timeout
	game.queue_free()
	await process_frame
	QAReport.write("res://builds/qa/gui-input-tests.json", {"checks": checks, "failures": failures})
	print("GUI_INPUT_RESULT checks=", checks, " failures=", failures.size())
	quit(0 if failures.is_empty() else 1)

func send_upgrade_key(code: Key, pressed: bool = true, repeat: bool = false, modifier: String = "") -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = pressed
	event.echo = repeat
	if code in [KEY_1, KEY_2, KEY_3]:
		event.unicode = int(code)
	if not modifier.is_empty():
		event.set(modifier, true)
	root.push_input(event, true)

func shortcut_offer(game: Node3D, ids: Array[String], xp: int = 18) -> void:
	# Explicit engine integration fixtures, not earned-on-Android telemetry.
	game.start_run()
	game.set_physics_process(false)
	game.progress.add_xp(xp)
	game.show_upgrade()
	game.offered.assign(ids)
	game._render_upgrades()

func test_upgrade_shortcuts(game: Node3D) -> void:
	game.save.data = SaveStore.defaults()
	var ids: Array[String] = ["damage", "rate", "magnet"]
	for pair in [[KEY_1, 0], [KEY_2, 1], [KEY_3, 2], [KEY_KP_1, 0], [KEY_KP_2, 1], [KEY_KP_3, 2]]:
		shortcut_offer(game, ids)
		await settle()
		var before_rng: int = game.combat.rng.state
		var before_time: float = game.combat.director.elapsed
		var before_save: Dictionary = game.save.data.duplicate(true)
		var panel: PanelContainer = game.ui.screen
		send_upgrade_key(pair[0])
		check(game.progress.ranks == {ids[pair[1]]: 1} and game.progress.pending == 0 and game.state == game.State.PLAYING, "number/numpad selects exactly the matching visible card through real input dispatch")
		check(retained_until_frame_end(panel), "keyboard selection safely retires the upgrade panel during input dispatch")
		check(game.combat.director.elapsed == before_time and game.combat.rng.state == before_rng and game.save.data == before_save and not game.input_router.dash_requested, "single-choice shortcut adds no combat time RNG save grants or dash")
		send_upgrade_key(pair[0], false)
		await settle()
	shortcut_offer(game, ids, 46)
	await settle()
	send_upgrade_key(KEY_1)
	check(game.progress.pending == 1 and game.state == game.State.UPGRADING and game.progress.ranks.get("damage") == 1, "first key consumes only one earned choice while another offer is queued")
	var held_ranks: Dictionary = game.progress.ranks.duplicate()
	var held_rng: int = game.combat.rng.state
	send_upgrade_key(KEY_1, true, true)
	send_upgrade_key(KEY_1, false)
	for modifier in ["ctrl_pressed", "alt_pressed", "shift_pressed", "meta_pressed"]:
		send_upgrade_key(KEY_2, true, false, modifier)
	for code in [KEY_0, KEY_4, KEY_KP_0]:
		send_upgrade_key(code)
	check(game.progress.pending == 1 and game.progress.ranks == held_ranks and game.combat.rng.state == held_rng, "key repeat release modifiers and unrelated numbers cannot consume queued choices")
	var selected: String = game.offered[1]
	send_upgrade_key(KEY_2)
	check(game.progress.pending == 0 and game.state == game.State.PLAYING and int(game.progress.ranks.get(selected, 0)) == int(held_ranks.get(selected, 0)) + 1, "a fresh second key applies its newly displayed card")
	send_upgrade_key(KEY_2, false)
	await settle()
	shortcut_offer(game, ["damage"])
	await settle()
	var hint: Label = game.ui.screen.find_child("UpgradeChoiceHint", true, false)
	check(hint != null and hint.text.contains("KEYS 1 TO SELECT") and not hint.text.contains("1/2"), "desktop hint lists only the available shortcut for a one-card offer")
	for code in [KEY_2, KEY_3, KEY_KP_2, KEY_KP_3]:
		send_upgrade_key(code)
	check(game.progress.pending == 1 and game.progress.ranks.is_empty() and game.state == game.State.UPGRADING, "unavailable card indices cannot apply a hidden choice")
	send_upgrade_key(KEY_KP_1)
	check(game.progress.pending == 0 and game.progress.ranks == {"damage": 1}, "numpad one selects a valid single-card offer")
	send_upgrade_key(KEY_KP_1, false)
	shortcut_offer(game, ids)
	game.progress.ranks = {"damage": 2, "arc": 3}
	game.combat.update_build(game.progress.ranks)
	game._render_upgrades()
	await settle()
	check(not game.combat.mutations.has("arcstorm"), "keyboard completion fixture starts below the real recipe threshold")
	send_upgrade_key(KEY_1)
	check(game.progress.ranks.get("damage") == 3 and game.combat.mutations.has("arcstorm") and game.progress.pending == 0 and game.state == game.State.PLAYING, "number key completes the ordinary mutation-selection path exactly once")
	send_upgrade_key(KEY_1, false)
	shortcut_offer(game, ids)
	game.progress.pending = 0
	send_upgrade_key(KEY_1)
	check(game.progress.ranks.is_empty() and game.progress.pending == 0, "stale upgrade state without an earned choice cannot grant a rank")
	shortcut_offer(game, ids)
	game.progress.ranks["damage"] = RunProgression.CAPS["damage"]
	send_upgrade_key(KEY_1)
	check(game.progress.ranks["damage"] == RunProgression.CAPS["damage"] and game.progress.pending == 1, "stale ineligible card cannot bypass its upgrade cap through a shortcut")
	game.start_run()
	game.set_physics_process(false)
	send_upgrade_key(KEY_1)
	check(game.state == game.State.PLAYING and game.progress.ranks.is_empty(), "number keys cannot apply upgrades during combat")
	game.pause_run()
	game.open_build()
	await settle()
	var build_panel: PanelContainer = game.ui.screen
	send_upgrade_key(KEY_3)
	check(game.state == game.State.PAUSED and game.ui.screen == build_panel and game.progress.ranks.is_empty(), "number keys cannot apply upgrades through a paused build guide")
	game.go_menu()
	game.open_backup()
	await settle()
	var entry: TextEdit = game.ui.screen.find_children("*", "TextEdit", true, false)[0]
	entry.text = ""
	entry.grab_focus()
	send_upgrade_key(KEY_1)
	send_upgrade_key(KEY_1, false)
	await settle()
	check(game.state == game.State.MENU and entry.text == "1", "number shortcut does not steal text entry in the backup menu")
	game.go_menu()
	game.start_run()
	game.set_physics_process(false)
	game.progress.add_xp(132)
	game.show_upgrade()
	game.show_corruption()
	await settle()
	var corruption_panel: PanelContainer = game.ui.screen
	var pending: int = game.progress.pending
	var corruption_rng: int = game.combat.rng.state
	send_upgrade_key(KEY_1)
	send_upgrade_key(KEY_KP_3)
	check(game.corruption_panel and game.ui.screen == corruption_panel and game.progress.pending == pending and game.progress.ranks.is_empty() and game.combat.corruption.accepted.is_empty() and game.combat.rng.state == corruption_rng, "number keys cannot buy corruption or select hidden upgrade cards behind its panel")
	game.start_run()
	game.set_physics_process(false)
	for id in RunProgression.CAPS:
		if not Arsenal.DATA.has(id) or id in ["arc", "rail", "drone"]:
			game.progress.ranks[id] = RunProgression.CAPS[id]
	game.progress.add_xp(18)
	game.player.health.current = 50.0
	game.show_upgrade()
	await settle()
	check(game.offered == ["repair"] and game.progress.equipped() == 4, "maxed legal slots and passives produce the real repair-only offer")
	send_upgrade_key(KEY_1)
	check(game.state == game.State.PLAYING and game.progress.pending == 0 and game.progress.ranks.get("repair") == 1 and game.player.health.current == 85.0, "repair shortcut uses the normal one-choice healing path")
	send_upgrade_key(KEY_1, false)
	game.finish_run(false)
	await settle()
	var result_save: Dictionary = game.save.data.duplicate(true)
	var result_ranks: Dictionary = game.progress.ranks.duplicate()
	send_upgrade_key(KEY_2)
	check(game.state == game.State.RESULTS and game.progress.ranks == result_ranks and game.save.data == result_save, "number keys cannot redeploy or award upgrades from results")

func test_hull_alert(game: Node3D) -> void:
	game.save.data = SaveStore.defaults()
	game.save.data["settings"]["flashes"] = false
	game.start_run()
	game.set_physics_process(false)
	# Settings normally propagate on the first physics tick, which this suite freezes.
	game._physics_process(0)
	game._process(0)
	check(not game.ui.hull_critical and game.ui.health_label.text.begins_with("VANGUARD /") and game.ui.health_fill.bg_color == GameUI.CYAN, "healthy deployment shows the operative and normal hull color")
	var fill: StyleBoxFlat = game.ui.health_fill
	check(game.player.health.take_damage(105.0), "real damage drains shield and leaves the fixture at 25 hull")
	game._process(0)
	check(game.player.health.current == 25 and game.player.health.shield == 0 and game.ui.health_label.text == "HULL CRITICAL / 25 HP + 0 SHIELD", "real hull damage triggers an explicit warning at exactly one quarter health")
	check(game.ui.health_fill.bg_color == GameUI.CRITICAL_HULL_COLOR and game.ui.health_label.get_theme_color("font_color") == GameUI.CRITICAL_HULL_COLOR and not game.player.flash_feedback, "critical text and bar remain readable with impact flashes disabled")
	check(game.ui.defense_label.text == "SHIELD DOWN / RECHARGE IN 5.0s" and game.ui.shield_bar.get_theme_stylebox("fill").bg_color == Color("5cbbf6"), "hull alert preserves shield status and the distinct shield color")
	game.player.health.shield = game.player.health.max_shield
	game._process(0)
	check(game.ui.hull_critical and game.ui.health_label.text.ends_with("30 SHIELD") and game.ui.defense_label.text == "SHIELD ONLINE", "full shields do not hide critical hull damage")
	var before_health := Vector4(game.player.health.current, game.player.health.maximum, game.player.health.shield, game.player.health.recharge_delay)
	var before_rng: int = game.combat.rng.state
	var before_save: Dictionary = game.save.data.duplicate(true)
	for i in range(20):
		game.ui.update_hud(game.player, game.progress, game.combat)
	check(game.ui.health_fill == fill and fill.bg_color == GameUI.CRITICAL_HULL_COLOR and game.ui.health_label.modulate == Color.WHITE, "repeated warning updates reuse the fill and keep a steady unflashing label")
	check(before_health == Vector4(game.player.health.current, game.player.health.maximum, game.player.health.shield, game.player.health.recharge_delay) and game.combat.rng.state == before_rng and game.save.data == before_save, "reading critical HUD cannot change health shields RNG or saved progress")
	for fixture in [[100.0, 25.001, false], [160.0, 40.0, true], [160.0, 40.001, false], [85.0, 21.25, true], [85.0, 21.251, false]]:
		game.player.health.maximum = fixture[0]
		game.player.health.current = fixture[1]
		game._process(0)
		check(game.ui.hull_critical == fixture[2] and game.ui.health_label.text.begins_with("HULL CRITICAL" if fixture[2] else "VANGUARD"), "alert uses actual fractional health and current maximum after chassis or corruption changes")
		check(game.ui.health_fill.bg_color == (GameUI.CRITICAL_HULL_COLOR if fixture[2] else GameUI.CYAN), "hull fill restores on either threshold crossing")
	game.player.health.maximum = 100.0
	game.player.health.current = 25.0
	game._process(0)
	game.pause_run()
	await settle()
	check(not game.ui.health_label.is_visible_in_tree() and game.ui.hull_critical, "pause hides the combat warning without changing its health state")
	game.resume_run()
	game._process(0)
	check(game.ui.health_label.is_visible_in_tree() and game.ui.hull_critical, "resume restores the still-relevant hull warning")
	game.progress.add_xp(18)
	game.show_upgrade()
	game.offered.assign(["health"])
	game._render_upgrades()
	await settle()
	click(game, "REINFORCED CHASSIS")
	game._process(0)
	check(game.player.health.maximum == 120 and game.player.health.current == 50 and not game.ui.hull_critical and game.ui.health_label.text.begins_with("VANGUARD /"), "real healing upgrade clears critical warning against its new maximum")
	check(game.ui.health_label.get_theme_color("font_color") == GameUI.CYAN and game.ui.health_fill == fill and fill.bg_color == GameUI.CYAN, "healing restores the ordinary text and shared original fill instance")
	game.player.health.current = 1.0
	game._process(0)
	game.finish_run(false)
	await settle()
	check(not game.ui.health_label.is_visible_in_tree(), "results hide the combat hull warning")
	game.save.data["selected_kit"] = "engineer"
	game.start_run()
	game.set_physics_process(false)
	game._process(0)
	check(not game.ui.hull_critical and game.ui.health_label.text.begins_with("ENGINEER /") and game.ui.health_fill.bg_color == GameUI.CYAN, "redeployment clears stale critical color and restores the new operative title")

func test_reroll_input(game: Node3D) -> void:
	game.save.data = SaveStore.defaults()
	game.start_run()
	game.set_physics_process(false)
	game.combat.rng.seed = 161
	game.progress.add_xp(46)
	game.show_upgrade()
	await settle()
	var previous: Array[String] = game.offered.duplicate()
	check(previous == ["rail", "arc", "drone"], "real repeated-offer reproduction seed starts with its original three cards")
	var before_ranks: Dictionary = game.progress.ranks.duplicate()
	var before_save: Dictionary = game.save.data.duplicate(true)
	var before_time: float = game.combat.director.elapsed
	var panel: PanelContainer = game.ui.screen
	click(game, "REROLL")
	check(game.offered.any(func(id): return not previous.has(id)) and game.progress.rerolls == 1 and game.progress.pending == 2 and game.state == game.State.UPGRADING, "real reroll click replaces a previously identical draw with a new option and spends only one reroll")
	check(retained_until_frame_end(panel) and game.progress.ranks == before_ranks and game.save.data == before_save and game.combat.director.elapsed == before_time, "reroll safely retires its panel while queued choices time ranks and saves remain frozen")
	await settle()
	var id: String = game.offered[0]
	send_upgrade_key(KEY_1)
	check(game.progress.ranks.get(id) == 1 and game.progress.pending == 1 and game.progress.rerolls == 1, "fresh rerolled offer remains selectable through the normal upgrade and queue path")
	send_upgrade_key(KEY_1, false)
	game.start_run()
	game.set_physics_process(false)
	for key in RunProgression.CAPS:
		if not Arsenal.DATA.has(key) or key in ["arc", "rail", "drone"]:
			game.progress.ranks[key] = RunProgression.CAPS[key]
	game.progress.add_xp(18)
	game.show_upgrade()
	await settle()
	var reroll: Button
	for button in game.ui.screen.find_children("*", "Button", true, false):
		if button.text.begins_with("REROLL"):
			reroll = button
	var hint: Label = game.ui.screen.find_child("UpgradeChoiceHint", true, false)
	check(game.offered == ["repair"] and reroll != null and reroll.disabled and hint.text == "ALL OPTIONS SHOWN // REROLLS KEPT", "repair-only offer explains disabled reroll and preserves visible credits")
	var before_rng: int = game.combat.rng.state
	panel = game.ui.screen
	game.reroll_upgrades()
	check(game.ui.screen == panel and game.offered == ["repair"] and game.progress.rerolls == 2 and game.progress.pending == 1 and game.combat.rng.state == before_rng, "even a direct stale reroll request cannot spend credit or RNG on an exhausted pool")
	var bot := PlaytestBot.new()
	bot.tick(game, 1.0 / 60.0)
	check(game.state == game.State.PLAYING and game.progress.rerolls == 2 and bot.choices.size() == 1 and bot.choices[0]["id"] == "repair", "bot accepts the last legal option instead of retrying a disabled reroll")
	game.progress.pending = 1
	game.show_upgrade()
	panel = game.ui.screen
	before_rng = game.combat.rng.state
	game.progress.pending = 0
	game.progress.ranks.clear()
	game.reroll_upgrades()
	check(game.progress.rerolls == 2 and game.combat.rng.state == before_rng and game.ui.screen == panel, "stale upgrading state without a pending choice cannot reroll")
