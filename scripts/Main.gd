extends Control

const EngineScript = preload("res://scripts/GameEngine.gd")
const PersianText = preload("res://scripts/PersianText.gd")
const LanguageManager = preload("res://scripts/LanguageManager.gd")
const AudioManagerScript = preload("res://scripts/AudioManager.gd")
const MainUITheme = preload("res://scripts/MainUITheme.gd")
const HelpPageBuilder = preload("res://scripts/HelpPageBuilder.gd")
const AudioSettingsPage = preload("res://scripts/AudioSettingsPage.gd")
const CitizensPage = preload("res://scripts/CitizensPage.gd")
const CityReportPage = preload("res://scripts/CityReportPage.gd")
const BankPage = preload("res://scripts/BankPage.gd")
const MunicipalityPage = preload("res://scripts/MunicipalityPage.gd")
const PrivateEconomyPage = preload("res://scripts/PrivateEconomyPage.gd")
const SocietyPage = preload("res://scripts/SocietyPage.gd")
const CommercePage = preload("res://scripts/CommercePage.gd")
const TransportPage = preload("res://scripts/TransportPage.gd")
const HomePage = preload("res://scripts/HomePage.gd")
const MapPage = preload("res://scripts/MapPage.gd")
const BuildingsPage = preload("res://scripts/BuildingsPage.gd")
const StoragePage = preload("res://scripts/StoragePage.gd")
const RankingPage = preload("res://scripts/RankingPage.gd")
const ProgressPage = preload("res://scripts/ProgressPage.gd")
const MissionsPage = preload("res://scripts/MissionsPage.gd")
const AchievementsPage = preload("res://scripts/AchievementsPage.gd")
const CityDashboardBuilder = preload("res://scripts/CityDashboardBuilder.gd")
const OfflineProgressController = preload("res://scripts/OfflineProgressController.gd")
const MainAudioSettingsController = preload("res://scripts/MainAudioSettingsController.gd")
var game = null
var ui_language = "fa"
var audio_manager = null
var last_audio_night_mode = false
var audio_warning_cooldown = 0.0
var satisfaction_warning_control = null
var satisfaction_dialog_layer = null
var satisfaction_warning_blink_timer = 0.0
var current_page = "home"
var report_filter_category = "all"
var selected_map_district_id = ""
var selected_map_building_data = {}
var road_placement_mode = false
var selected_building_placement_id = ""
var message_label = null
var content = null
var header_label = null
var brand_label = null
var city_name_overlay = null
var city_name_input = null
var city_name_center_container = null
var city_name_keyboard_height = -1
var city_name_setup_first_time = false
var ui_font = null
var level_status_bar = null
var xp_progress_bar = null
var level_status_label = null
var xp_progress_label = null
var selected_building_category = ""
var selected_building_group = ""
var home_city_details_expanded = false
var clock_cycle_seconds = 0.0
var ambient_background = null
var ambient_background_color = Color("#172536")
var day_night_hud = null
var day_night_icon_label = null
var day_night_timer_label = null
var day_night_day_label = null
var clock_save_accumulator = 0.0
var clock_displayed_second = -1
var construction_check_accumulator = 0.0
var construction_hud_refresh_accumulator = 0.0
var construction_capacity_button = null
var construction_details_layer = null
var construction_time_labels = []
var game_paused = false
var application_resume_pending = false
var application_resume_in_progress = false
var application_resume_previous_paused = false
var menu_panel = null
var menu_overlay = null
var game_scroll_container = null
var touch_scroll_active = false
var touch_scroll_start = Vector2()
var touch_scroll_last_y = 0.0
var touch_scroll_last_position = Vector2()
var touch_scroll_dragging = false
var touch_scroll_axis = ""
var horizontal_scroll_velocity = 0.0
var restart_confirm_panel = null
var municipality_section_expanded = {"land":false,"tax":false,"requests":false,"properties":false,"projects":false}
var citizen_status_expanded = {}
var commerce_section_expanded = {"domestic":false,"export":false,"import":false,"shipments":false,"contracts":false}
var storage_production_expanded = false
var current_district_expanded = {}
var active_section_container = null
var mission_navigation_button = null
var mission_navigation_title = ""
var mission_badge_refresh_timer = 0.0
var mission_badge_panel: PanelContainer = null
var mission_target_building_id = ""
var mission_target_building_button = null
var last_activity_ticks = 0
var offline_summary_popup = null
var main_layout = null
var main_navigation_grid = null
var navigation_buttons = []
var menu_card = null
var exit_overlay = null
var last_layout_viewport_size = Vector2.ZERO
var safe_area_insets = Vector4.ZERO
var last_device_back_ticks = 0
var device_back_window_start_ticks = 0
var device_back_press_count = 0
var page_navigation_history = []
var suppress_page_history = false
var help_overlay = null
var help_body = null
var daily_reward_layer = null
var daily_reward_button = null
var menu_button = null
var help_button = null
var ranking_button: Button = null
var report_button: Button = null
var help_previous_page = "home"
var help_mode = "quick"
var help_scroll_original_index = 5
var startup_loading_layer = null
var startup_entry_layer = null
var startup_loading_bar = null
var startup_loading_label = null
var startup_loading_percent = null
var startup_tip_label = null
var startup_tip_timer = null
var startup_tip_index = -1
var startup_progress_tween: Tween = null
var currency_hud = null
var money_balance_label = null
var zeka_coin_balance_label = null
var currency_refresh_accumulator = 0.0
var bottom_navigation_bar = null
var bottom_navigation_buttons = {}

func _on_ui_node_added(node):
	# Enforce consistent, readable text layout for every dynamically-created button.
	if node is Button:
		node.alignment = HORIZONTAL_ALIGNMENT_CENTER
		node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		node.text_direction = Control.TEXT_DIRECTION_RTL if LanguageManager.is_rtl(ui_language) else Control.TEXT_DIRECTION_LTR

func _center_existing_button_texts(node):
	if node is Button:
		node.alignment = HORIZONTAL_ALIGNMENT_CENTER
		node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		node.text_direction = Control.TEXT_DIRECTION_RTL if LanguageManager.is_rtl(ui_language) else Control.TEXT_DIRECTION_LTR
	for child in node.get_children():
		_center_existing_button_texts(child)

static func _get_horizontal_swipe_target(page, swipe_delta):
	if absf(float(swipe_delta)) <= 90.0:
		return ""
	if float(swipe_delta) > 90.0:
		match str(page):
			"home": return "map"
			"society": return "home"
			_: return ""
	match str(page):
		"map": return "home"
		"home": return "society"
		_: return ""


func _input(event):
	if game != null:
		var meaningful_input = false
		if event is InputEventScreenTouch and event.pressed:
			meaningful_input = true
		elif event is InputEventMouseButton and event.pressed:
			meaningful_input = true
		elif event is InputEventKey and event.pressed and not event.echo:
			meaningful_input = true
		if meaningful_input:
			last_activity_ticks = Time.get_ticks_msec()
			# Any ordinary touch/click/key breaks a consecutive Back sequence.
			if not (event is InputEventKey and event.keycode in [KEY_ESCAPE, KEY_BACK]):
				device_back_press_count = 0
				device_back_window_start_ticks = Time.get_ticks_msec()
	if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_ESCAPE, KEY_BACK]:
		_handle_device_back()
		get_viewport().set_input_as_handled()
		return
	if game_scroll_container == null or not is_instance_valid(game_scroll_container):
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			touch_scroll_active = game_scroll_container.get_global_rect().has_point(event.position)
			touch_scroll_start = event.position
			touch_scroll_last_y = event.position.y
			touch_scroll_last_position = event.position
			touch_scroll_axis = ""
			touch_scroll_dragging = false
		else:
			if touch_scroll_active and touch_scroll_dragging and touch_scroll_axis == "horizontal":
				var swipe_delta = event.position.x - touch_scroll_start.x
				var swipe_target = _get_horizontal_swipe_target(current_page, swipe_delta)
				if swipe_target != "":
					show_page(swipe_target)
			touch_scroll_active = false
			touch_scroll_dragging = false
			touch_scroll_axis = ""
	elif event is InputEventScreenDrag and touch_scroll_active:
		var moved = event.position - touch_scroll_start
		if not touch_scroll_dragging and moved.length() > 9.0:
			touch_scroll_dragging = true
			if abs(moved.x) > abs(moved.y) * 1.15:
				touch_scroll_axis = "horizontal"
			else:
				touch_scroll_axis = "vertical"
		if touch_scroll_dragging:
			var delta_position = event.position - touch_scroll_last_position
			if touch_scroll_axis == "horizontal":
				# Horizontal swipes navigate to/from the city map; do not scroll the page sideways.
				horizontal_scroll_velocity = 0.0
			elif touch_scroll_axis == "vertical":
				var delta_y = event.position.y - touch_scroll_last_y
				var bar = game_scroll_container.get_v_scroll_bar()
				var max_scroll = max(0.0, bar.max_value - bar.page)
				game_scroll_container.scroll_vertical = int(clamp(float(game_scroll_container.scroll_vertical) - delta_y * 1.35, 0.0, max_scroll))
		touch_scroll_last_y = event.position.y
		touch_scroll_last_position = event.position

func _process(delta):
	_update_ambient_background(delta)
	_update_city_name_keyboard_position()
	if satisfaction_warning_control != null and is_instance_valid(satisfaction_warning_control) and game != null:
		var warning_active = int(game.state.get("satisfaction", 50)) < 30
		satisfaction_warning_control.visible = warning_active
		if warning_active:
			satisfaction_warning_blink_timer += delta
			var pulse = 0.58 + 0.42 * absf(sin(satisfaction_warning_blink_timer * 5.0))
			satisfaction_warning_control.modulate.a = pulse
	if not touch_scroll_dragging and abs(horizontal_scroll_velocity) > 8.0 and game_scroll_container != null and is_instance_valid(game_scroll_container):
		var horizontal_bar = game_scroll_container.get_h_scroll_bar()
		var max_horizontal = max(0.0, horizontal_bar.max_value - horizontal_bar.page)
		game_scroll_container.scroll_horizontal = int(clamp(float(game_scroll_container.scroll_horizontal) + horizontal_scroll_velocity * delta, 0.0, max_horizontal))
		horizontal_scroll_velocity = lerp(horizontal_scroll_velocity, 0.0, min(1.0, delta * 7.5))
	else:
		horizontal_scroll_velocity = 0.0
	if game != null:
		currency_refresh_accumulator += delta
		if currency_refresh_accumulator >= 0.5:
			currency_refresh_accumulator = 0.0
			_refresh_currency_hud()
	if game == null or game_paused:
		return
	if last_activity_ticks > 0 and Time.get_ticks_msec() - last_activity_ticks <= 90000:
		game.record_active_play_seconds(delta)
	var new_recruitment_count = game.process_citizen_recruitment_interval(delta)
	if new_recruitment_count > 0 and current_page == "home":
		show_page("home")
	clock_cycle_seconds += delta
	var audio_night_mode = clock_cycle_seconds >= 420.0
	if audio_manager != null and audio_night_mode != last_audio_night_mode:
		last_audio_night_mode = audio_night_mode
		audio_manager.set_night_mode(audio_night_mode)
	audio_warning_cooldown = max(0.0, audio_warning_cooldown - delta)
	_check_city_audio_warnings()
	mission_badge_refresh_timer += delta
	if mission_badge_refresh_timer >= 1.0:
		mission_badge_refresh_timer = 0.0
		_update_mission_reward_badge()
	clock_save_accumulator += delta
	construction_check_accumulator += delta
	construction_hud_refresh_accumulator += delta
	if construction_hud_refresh_accumulator >= 1.0:
		construction_hud_refresh_accumulator = 0.0
		_update_construction_capacity_button()
	if construction_check_accumulator >= 1.0:
		construction_check_accumulator = 0.0
		_update_construction_time_labels()
		if game.process_constructions():
			audio_manager.play_sfx("construction_done")
			show_page(current_page)
			_show_message(str(game.state.get("last_report", "ساخت‌وساز تکمیل شد.")))
	if clock_cycle_seconds >= 600.0:
		clock_cycle_seconds -= 600.0
		var daily_audio_report = str(game.end_day())
		if daily_audio_report.find("رویداد") >= 0 or daily_audio_report.find("تصمیم") >= 0:
			audio_manager.play_sfx("event")
		game.state["clock_last_unix"] = Time.get_unix_time_from_system()
		game.state["clock_cycle_seconds"] = int(clock_cycle_seconds)
		game.save_game()
		if current_page == "home":
			show_page("home")
			_show_message("یک روز جدید در شهر آغاز شد.")
	# Refresh the independent day/night HUD once per in-game second.
	var displayed_second = int(floor(clock_cycle_seconds))
	if displayed_second != clock_displayed_second:
		clock_displayed_second = displayed_second
		_update_day_night_hud()
	if clock_save_accumulator >= 15.0:
		clock_save_accumulator = 0.0
		var citizen_reports_changed = game.check_citizen_reports(false)
		if citizen_reports_changed and current_page == "report":
			show_page("report")
		game.state["clock_last_unix"] = Time.get_unix_time_from_system()
		game.state["clock_cycle_seconds"] = int(clock_cycle_seconds)
		game.save_game()

func _check_city_audio_warnings():
	if audio_manager == null or audio_warning_cooldown > 0.0 or not audio_manager.is_effects_enabled():
		return
	var money = int(game.state.get("money", 0))
	var needs = game.state.get("needs", {})
	var critical_need = false
	for need_id in ["food", "water", "power", "safety"]:
		if int(needs.get(need_id, 60)) <= 18:
			critical_need = true
			break
	if money <= 800 or critical_need:
		var safety_need = int(needs.get("safety", 60))
		if safety_need <= 12:
			audio_manager.play_sfx("siren")
		else:
			audio_manager.play_sfx("warning")
		audio_warning_cooldown = 90.0

func _format_time_display(minutes, seconds):
	# Keep the numeric timer in left-to-right order; PersianText.reshaper reverses digit groups.
	return "\u200E%02d:%02d\u200E" % [int(minutes), int(seconds)]

func _update_construction_time_labels():
	if construction_time_labels.size() == 0 or game == null:
		return
	var active = game.get_construction_status()
	var count = min(active.size(), construction_time_labels.size())
	for i in range(count):
		var project = active[i]
		var seconds_left = int(project.remaining)
		var label = construction_time_labels[i].get("label", null)
		if label != null and is_instance_valid(label):
			label.text = PersianText.reshaper("%s | زمان باقی‌مانده: " % str(project.name)) + _format_time_display(int(seconds_left / 60), seconds_left % 60)

func _apply_offline_progress():
	return await OfflineProgressController._apply_offline_progress(self)


func _show_offline_summary():
	return OfflineProgressController._show_offline_summary(self)


func _close_offline_summary():
	return OfflineProgressController._close_offline_summary(self)


func _claim_offline_income():
	return OfflineProgressController._claim_offline_income(self)


func _save_runtime_state():
	if game == null:
		return false
	game.state["clock_last_unix"] = Time.get_unix_time_from_system()
	game.state["clock_cycle_seconds"] = int(clock_cycle_seconds)
	return game.save_game()


func _resume_from_background():
	if game == null or application_resume_in_progress:
		return
	application_resume_in_progress = true
	application_resume_previous_paused = game_paused
	game_paused = true
	# Apply elapsed real time since Android suspended the app. Do not touch the
	# startup loading indicator while resuming an already-running game.
	await OfflineProgressController._apply_offline_progress(self, false)
	if bool(game.state.get("pending_offline_summary_ready", false)):
		_show_offline_summary()
	_update_day_night_hud()
	game_paused = application_resume_previous_paused
	application_resume_in_progress = false


func _notification(what):
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and game != null:
		_handle_device_back()
		return
	if what == NOTIFICATION_APPLICATION_PAUSED and game != null:
		application_resume_pending = true
		_save_runtime_state()
		return
	if what == NOTIFICATION_APPLICATION_RESUMED and game != null and application_resume_pending:
		application_resume_pending = false
		call_deferred("_resume_from_background")
		return
	if what == NOTIFICATION_WM_CLOSE_REQUEST and game != null:
		_save_runtime_state()

func _ready():
	# Apply centered text to every Button in the scene tree, now and whenever
	# any game page or overlay creates additional buttons.
	get_tree().node_added.connect(_on_ui_node_added)
	_center_existing_button_texts(self)
	layout_direction = Control.LAYOUT_DIRECTION_RTL if LanguageManager.is_rtl(ui_language) else Control.LAYOUT_DIRECTION_LTR
	_load_ui_font()
	# Open the full-screen loading experience immediately on launch.
	call_deferred("_start_game_loading")


func _start_game_loading():
	if game != null:
		return
	if startup_entry_layer != null and is_instance_valid(startup_entry_layer):
		startup_entry_layer.queue_free()
	startup_entry_layer = null
	_create_startup_loading_screen()
	# The deferred call already starts after the scene enters the tree;
	# avoid suspending startup on an extra frame before initialization.
	_set_startup_progress(3, "آماده‌سازی محیط بازی...")

	_load_ui_font()
	_set_startup_progress(12, "بارگذاری فونت و رابط فارسی...")

	audio_manager = AudioManagerScript.new()
	add_child(audio_manager)
	_set_startup_progress(20, "آماده‌سازی صداها...")

	game = EngineScript.new()
	_set_startup_progress(34, "آماده‌سازی اطلاعات شهر...")

	var has_existing_save = game.load_game()
	if not has_existing_save and game.has_unsupported_save_version():
		_show_unsupported_save_dialog()
		return
	ui_language = str(game.state.get("ui_language", "fa"))
	if ui_language not in LanguageManager.LANGUAGES:
		ui_language = "fa"
	LanguageManager.active_language = ui_language
	layout_direction = Control.LAYOUT_DIRECTION_RTL if LanguageManager.is_rtl(ui_language) else Control.LAYOUT_DIRECTION_LTR
	if not has_existing_save:
		game.new_game()
		# First launch starts in portrait. Later launches always use the saved orientation.
		game.state["screen_orientation"] = "portrait"
		game.save_game()
	_set_startup_progress(52, "بارگذاری اطلاعات و ذخیره شهر...")

	var saved_orientation = str(game.state.get("screen_orientation", "portrait"))
	if saved_orientation not in ["auto", "portrait", "landscape"]:
		saved_orientation = "portrait"
		game.state["screen_orientation"] = saved_orientation
		game.save_game()
	_apply_screen_orientation(saved_orientation)
	game.register_login_today()
	_set_startup_progress(63, "به‌روزرسانی وضعیت روزانه...")

	game.get_daily_missions()
	game.get_weekly_challenge()
	last_activity_ticks = Time.get_ticks_msec()
	await _apply_offline_progress()
	clock_cycle_seconds = float(game.state.get("clock_cycle_seconds", 0))
	last_audio_night_mode = clock_cycle_seconds >= 420.0
	# Configure audio without generating long PCM streams during the loading screen.
	audio_manager.configure_startup_night_mode(last_audio_night_mode)
	set_process(true)
	_set_startup_progress(76, "ساخت صفحه‌های بازی...")

	_build_ui()
	last_layout_viewport_size = Vector2.ZERO
	_apply_responsive_layout()
	get_viewport().size_changed.connect(_on_viewport_size_changed)
	_set_startup_progress(90, "آماده‌سازی شهر و منوها...")

	show_page("home")
	if str(game.state.get("city_name", "")).strip_edges() == "":
		_open_city_name_setup(true)
	else:
		_show_offline_summary()
	_set_startup_progress(100, "آماده‌ای! خوش اومدی به مینی زکا سیتی")
	await _wait_for_startup_progress()
	_finish_startup_loading()
	# Start ambient audio only after the first playable frame; avoid generating it twice.
	audio_manager.call_deferred("start_ambience")


func _create_startup_loading_screen():
	var layer = CanvasLayer.new()
	layer.name = "StartupLoadingLayer"
	layer.layer = 200
	add_child(layer)
	startup_loading_layer = layer

	# A true edge-to-edge loading page: no popup, card, or in-game menu.
	var background = ColorRect.new()
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.color = Color("#071522")
	background.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(background)

	# Subtle upper and lower atmosphere bands.
	var upper_glow = ColorRect.new()
	upper_glow.anchor_left = 0.0
	upper_glow.anchor_right = 1.0
	upper_glow.anchor_top = 0.0
	upper_glow.anchor_bottom = 0.46
	upper_glow.offset_bottom = 0.0
	upper_glow.color = Color(0.08, 0.25, 0.34, 0.30)
	upper_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(upper_glow)

	var lower_glow = ColorRect.new()
	lower_glow.anchor_left = 0.0
	lower_glow.anchor_right = 1.0
	lower_glow.anchor_top = 0.72
	lower_glow.anchor_bottom = 1.0
	lower_glow.color = Color(0.03, 0.20, 0.19, 0.22)
	lower_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(lower_glow)

	# A quiet skyline gives the loading page a city-building identity.
	var skyline = Control.new()
	skyline.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	skyline.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(skyline)
	var viewport_size = get_viewport_rect().size
	var skyline_base = viewport_size.y * 0.91
	var building_specs = [
		[0.00, 0.15, 0.10], [0.09, 0.22, 0.08], [0.17, 0.12, 0.12],
		[0.29, 0.19, 0.09], [0.39, 0.27, 0.10], [0.50, 0.16, 0.11],
		[0.61, 0.23, 0.09], [0.70, 0.14, 0.12], [0.82, 0.21, 0.09],
		[0.91, 0.17, 0.11]
	]
	for spec in building_specs:
		var building = ColorRect.new()
		building.position = Vector2(viewport_size.x * float(spec[0]), skyline_base - viewport_size.y * float(spec[1]))
		building.size = Vector2(viewport_size.x * float(spec[2]), viewport_size.y * float(spec[1]))
		building.color = Color("#102b3a")
		building.mouse_filter = Control.MOUSE_FILTER_IGNORE
		skyline.add_child(building)
		for row in range(3):
			for column in range(2):
				var window_light = ColorRect.new()
				window_light.position = Vector2(7.0 + column * max(13.0, building.size.x * 0.38), 12.0 + row * 23.0)
				window_light.size = Vector2(5, 8)
				window_light.color = Color(0.95, 0.73, 0.39, 0.55 if (row + column) % 2 == 0 else 0.22)
				window_light.mouse_filter = Control.MOUSE_FILTER_IGNORE
				building.add_child(window_light)

	var safe = _get_safe_area_insets()
	var page = VBoxContainer.new()
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	page.offset_left = safe.x + 28.0
	page.offset_right = -(safe.z + 28.0)
	page.offset_top = safe.y + 30.0
	page.offset_bottom = -(safe.w + 28.0)
	page.add_theme_constant_override("separation", 10)
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(page)

	var brand = Label.new()
	brand.text = "ZEKAMEDIAFA  •  PRESENTS"
	brand.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	brand.add_theme_font_size_override("font_size", 12)
	brand.add_theme_color_override("font_color", Color("#75cdbd"))
	page.add_child(brand)

	var top_space = Control.new()
	top_space.size_flags_vertical = Control.SIZE_EXPAND_FILL
	top_space.custom_minimum_size.y = 12
	page.add_child(top_space)

	var emblem_wrap = CenterContainer.new()
	emblem_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page.add_child(emblem_wrap)
	var emblem = TextureRect.new()
	emblem.custom_minimum_size = Vector2(184, 184)
	emblem.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
	emblem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	emblem.texture = load("res://assets/minizekacity-icon.svg")
	emblem_wrap.add_child(emblem)

	var title = Label.new()
	title.text = "مینی زکا سیتی"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_apply_font(title, 31)
	title.add_theme_color_override("font_color", Color("#f7f4e9"))
	page.add_child(title)

	var subtitle = Label.new()
	subtitle.text = "شهر خودت را بساز؛ آینده را مدیریت کن"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_apply_font(subtitle, 15)
	subtitle.add_theme_color_override("font_color", Color("#9cc9c8"))
	page.add_child(subtitle)

	var divider = ColorRect.new()
	divider.custom_minimum_size = Vector2(72, 3)
	divider.color = Color("#e8bd70")
	divider.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	page.add_child(divider)

	var progress_space = Control.new()
	progress_space.size_flags_vertical = Control.SIZE_EXPAND_FILL
	progress_space.custom_minimum_size.y = 12
	page.add_child(progress_space)

	startup_loading_label = Label.new()
	startup_loading_label.text = "در حال آماده‌سازی شهر..."
	startup_loading_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_apply_font(startup_loading_label, 15)
	startup_loading_label.add_theme_color_override("font_color", Color("#d8e6e7"))
	page.add_child(startup_loading_label)

	startup_loading_bar = ProgressBar.new()
	startup_loading_bar.min_value = 0
	startup_loading_bar.max_value = 100
	startup_loading_bar.value = 0
	startup_loading_bar.show_percentage = false
	startup_loading_bar.custom_minimum_size = Vector2(0, 13)
	var track = StyleBoxFlat.new()
	track.bg_color = Color("#203746")
	track.set_corner_radius_all(7)
	var fill = StyleBoxFlat.new()
	fill.bg_color = Color("#55d6b3")
	fill.set_corner_radius_all(7)
	startup_loading_bar.add_theme_stylebox_override("background", track)
	startup_loading_bar.add_theme_stylebox_override("fill", fill)
	page.add_child(startup_loading_bar)

	startup_loading_percent = Label.new()
	startup_loading_percent.text = "۰٪"
	startup_loading_percent.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_apply_font(startup_loading_percent, 17)
	startup_loading_percent.add_theme_color_override("font_color", Color("#f0c878"))
	page.add_child(startup_loading_percent)

	var tip_heading = Label.new()
	tip_heading.text = "✦  نکته‌ای برای شهرت"
	tip_heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_apply_font(tip_heading, 14)
	tip_heading.add_theme_color_override("font_color", Color("#f0c878"))
	page.add_child(tip_heading)

	startup_tip_label = Label.new()
	startup_tip_label.text = ""
	startup_tip_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	startup_tip_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	startup_tip_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	startup_tip_label.custom_minimum_size = Vector2(0, 54)
	_apply_font(startup_tip_label, 14)
	startup_tip_label.add_theme_color_override("font_color", Color("#c4d9df"))
	page.add_child(startup_tip_label)
	_show_next_startup_tip()

	var footer = Label.new()
	footer.text = "BUILD YOUR CITY  •  SHAPE YOUR FUTURE"
	footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	footer.add_theme_font_size_override("font_size", 10)
	footer.add_theme_color_override("font_color", Color("#62828d"))
	page.add_child(footer)

	var bottom_space = Control.new()
	bottom_space.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bottom_space.custom_minimum_size.y = 8
	page.add_child(bottom_space)

	startup_tip_timer = Timer.new()
	startup_tip_timer.wait_time = 4.0
	startup_tip_timer.one_shot = false
	startup_tip_timer.timeout.connect(_show_next_startup_tip)
	layer.add_child(startup_tip_timer)
	startup_tip_timer.start()


func _show_next_startup_tip():
	if startup_tip_label == null or not is_instance_valid(startup_tip_label):
		return
	var tips = [
		"با اسلایدر بازار، مقدار خرید و فروش هر کالا رو دقیق انتخاب کن.",
		"مدیریت پول شهر مهمه؛ قبل از خرید، موجودی خزانه رو بررسی کن.",
		"از بخش خدمات شهری، وضعیت پوشش خدمات و زیرساخت‌ها رو بررسی کن.",
		"تولید داخلی می‌تونه نیاز شهر رو تأمین کنه؛ ظرفیت انبار رو هم در نظر بگیر.",
		"با تکمیل مأموریت‌ها و چالش‌ها، پاداش‌های شهر رو دریافت کن.",
		"در بازار، صادرات راهی برای فروش کالاهای مازاد شهره."
	]
	if tips.size() <= 1:
		startup_tip_index = 0
	else:
		var next_index = randi_range(0, tips.size() - 1)
		while next_index == startup_tip_index:
			next_index = randi_range(0, tips.size() - 1)
		startup_tip_index = next_index
	startup_tip_label.text = PersianText.reshaper(tips[startup_tip_index])


func _update_startup_progress_visual(value: float):
	if startup_loading_bar != null and is_instance_valid(startup_loading_bar):
		startup_loading_bar.value = value
	if startup_loading_percent != null and is_instance_valid(startup_loading_percent):
		startup_loading_percent.text = "%d٪" % int(round(value))


func _set_startup_progress(value: int, message: String):
	var safe_value = clampi(value, 0, 100)
	if startup_loading_label != null and is_instance_valid(startup_loading_label):
		startup_loading_label.text = PersianText.reshaper(message)
	var current_value = 0.0
	if startup_loading_bar != null and is_instance_valid(startup_loading_bar):
		current_value = startup_loading_bar.value
	# Checkpoints reflect completed work. Keep the animation running in the
	# background instead of blocking initialization on every tween.
	if startup_progress_tween != null and startup_progress_tween.is_running():
		startup_progress_tween.kill()
	var distance = absf(float(safe_value) - current_value)
	var duration = clampf(distance * 0.035, 0.16, 0.72)
	startup_progress_tween = create_tween()
	startup_progress_tween.set_trans(Tween.TRANS_CUBIC)
	startup_progress_tween.set_ease(Tween.EASE_OUT)
	startup_progress_tween.tween_method(_update_startup_progress_visual, current_value, float(safe_value), duration)

func _wait_for_startup_progress():
	if startup_progress_tween != null and startup_progress_tween.is_running():
		await startup_progress_tween.finished


func _finish_startup_loading():
	if startup_loading_layer != null and is_instance_valid(startup_loading_layer):
		startup_loading_layer.queue_free()
	startup_loading_layer = null
	startup_loading_bar = null
	startup_loading_label = null
	startup_loading_percent = null
	startup_tip_label = null
	startup_tip_timer = null



func _update_city_name_keyboard_position():
	if city_name_center_container == null or not is_instance_valid(city_name_center_container):
		return
	# Headless/desktop display servers do not expose a virtual keyboard. Avoid
	# polling the unsupported API every frame; on Android this feature is present.
	if not DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD):
		return
	var keyboard_height = DisplayServer.virtual_keyboard_get_height()
	if keyboard_height == city_name_keyboard_height:
		return
	city_name_keyboard_height = keyboard_height
	# Move the complete name-entry card upward while the Android keyboard is open.
	# The capped offset keeps the title and action buttons visible on short screens.
	var upward_shift = minf(float(keyboard_height) * 0.35, 140.0) if keyboard_height > 0 else 0.0
	# Keep the city-name card slightly lower to clear the phone camera/notch area.
	var modal_safe = _get_safe_area_insets()
	city_name_center_container.offset_left = modal_safe.x + 16.0
	city_name_center_container.offset_right = -(modal_safe.z + 16.0)
	city_name_center_container.offset_top = modal_safe.y + 16.0 - upward_shift
	city_name_center_container.offset_bottom = -(modal_safe.w + 16.0) - upward_shift


func _open_city_name_setup(first_time = false):
	city_name_setup_first_time = bool(first_time)
	if city_name_overlay != null and is_instance_valid(city_name_overlay):
		var old_layer = city_name_overlay.get_parent()
		if old_layer != null:
			old_layer.queue_free()
	var layer = CanvasLayer.new()
	layer.name = "CityNameSetupLayer"
	layer.layer = 120
	add_child(layer)
	city_name_overlay = Control.new()
	city_name_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	city_name_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(city_name_overlay)
	var shade = ColorRect.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.015, 0.035, 0.065, 0.96)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	city_name_overlay.add_child(shade)
	var center = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var modal_safe = _get_safe_area_insets()
	center.offset_left = modal_safe.x + 16.0
	center.offset_right = -(modal_safe.z + 16.0)
	center.offset_top = modal_safe.y + 16.0
	center.offset_bottom = -(modal_safe.w + 16.0)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	city_name_center_container = center
	city_name_keyboard_height = -1
	city_name_overlay.add_child(center)
	var card = PanelContainer.new()
	var city_modal_width = get_viewport_rect().size.x - modal_safe.x - modal_safe.z - 32.0
	card.custom_minimum_size = Vector2(max(0.0, min(520.0, city_modal_width)), 0)
	var style = StyleBoxFlat.new()
	style.bg_color = Color("#14243a")
	style.border_color = Color("#38bdf8")
	style.set_border_width_all(2)
	style.set_corner_radius_all(22)
	style.content_margin_left = 22
	style.content_margin_right = 22
	style.content_margin_top = 26
	style.content_margin_bottom = 24
	card.add_theme_stylebox_override("panel", style)
	center.add_child(card)
	var layout = VBoxContainer.new()
	layout.add_theme_constant_override("separation", 14)
	card.add_child(layout)
	if city_name_setup_first_time:
		var brand_badge = PanelContainer.new()
		brand_badge.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		var brand_style = StyleBoxFlat.new()
		brand_style.bg_color = Color("#102f46")
		brand_style.border_color = Color("#38bdf8")
		brand_style.set_border_width_all(1)
		brand_style.set_corner_radius_all(18)
		brand_style.content_margin_left = 18
		brand_style.content_margin_right = 18
		brand_style.content_margin_top = 7
		brand_style.content_margin_bottom = 11
		brand_badge.add_theme_stylebox_override("panel", brand_style)
		var brand_text = Label.new()
		brand_text.text = "✦  zekamediafa  ✦"
		brand_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_apply_font(brand_text, 14)
		brand_text.add_theme_color_override("font_color", Color("#7dd3fc"))
		brand_badge.add_child(brand_text)
		layout.add_child(brand_badge)
	var title = Label.new()
	title.text = PersianText.reshaper("به شهر خودت خوش اومدی! 🏙️" if city_name_setup_first_time else "نام شهر رو تغییر بده")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_apply_font(title, 23)
	title.add_theme_color_override("font_color", Color("#ffffff"))
	layout.add_child(title)
	var subtitle = Label.new()
	subtitle.text = PersianText.reshaper("برای شهرت یه اسم انتخاب کن؛ این اسم بالای شهر نمایش داده می‌شه." if city_name_setup_first_time else "اسم جدید شهر رو وارد کن.")
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_apply_font(subtitle, 15)
	subtitle.add_theme_color_override("font_color", Color("#cbd5e1"))
	layout.add_child(subtitle)
	city_name_input = LineEdit.new()
	city_name_input.text = str(game.state.get("city_name", ""))
	city_name_input.placeholder_text = "مثلاً: زکا‌آباد"
	city_name_input.max_length = 24
	city_name_input.custom_minimum_size = Vector2(0, 54)
	city_name_input.alignment = HORIZONTAL_ALIGNMENT_CENTER
	city_name_input.clear_button_enabled = true
	_apply_font(city_name_input, 19)
	layout.add_child(city_name_input)
	if city_name_setup_first_time:
		var random_name_button = Button.new()
		random_name_button.text = PersianText.reshaper("🎲 انتخاب اسم تصادفی")
		random_name_button.custom_minimum_size = Vector2(0, 46)
		_apply_font(random_name_button, 16)
		_style_button(random_name_button, false)
		random_name_button.pressed.connect(_choose_random_city_name)
		layout.add_child(random_name_button)
	var save_button = Button.new()
	save_button.text = PersianText.reshaper("ساخت شهر من 🚀" if city_name_setup_first_time else "ذخیره نام جدید")
	save_button.custom_minimum_size = Vector2(0, 54)
	_apply_font(save_button, 18)
	_style_button(save_button, true)
	save_button.pressed.connect(_save_city_name)
	layout.add_child(save_button)
	if not city_name_setup_first_time:
		var cancel_button = Button.new()
		cancel_button.text = PersianText.reshaper("انصراف")
		cancel_button.custom_minimum_size = Vector2(0, 46)
		_apply_font(cancel_button, 16)
		_style_button(cancel_button, false)
		cancel_button.pressed.connect(_close_city_name_setup)
		layout.add_child(cancel_button)
	city_name_input.grab_focus()


func _choose_random_city_name():
	if game == null or city_name_input == null or not is_instance_valid(city_name_input):
		return
	# Selecting a suggested name must not save it immediately; let the player
	# review or edit it before confirming with the primary save button.
	city_name_input.text = game.get_random_city_name()


func _show_unsupported_save_dialog():
	var dialog = AcceptDialog.new()
	dialog.title = "ذخیرهٔ بازی قابل بازکردن نیست"
	dialog.dialog_text = "این شهر با نسخهٔ جدیدتری از بازی ذخیره شده است. برای جلوگیری از پاک‌شدن پیشرفت شهر، بازی متوقف شد. لطفاً نسخهٔ جدیدتر مینی زکا سیتی را نصب کن."
	dialog.ok_button_text = "متوجه شدم"
	dialog.dialog_autowrap = true
	add_child(dialog)
	dialog.popup_centered(Vector2i(560, 240))


func _save_city_name():
	if city_name_input == null or not is_instance_valid(city_name_input):
		return
	var chosen_name = city_name_input.text.strip_edges()
	if chosen_name.is_empty():
		city_name_input.placeholder_text = "اول یه اسم برای شهرت بنویس"
		return
	chosen_name = chosen_name.substr(0, 24)
	game.state["city_name"] = chosen_name
	game.save_game()
	var was_first_time = city_name_setup_first_time
	_close_city_name_setup()
	show_page("home")
	if was_first_time:
		_show_message("شهر «%s» ساخته شد؛ خوش اومدی!" % chosen_name)
		_show_offline_summary()
	else:
		_show_message("نام شهر به «%s» تغییر کرد." % chosen_name)


func _close_city_name_setup():
	if city_name_overlay != null and is_instance_valid(city_name_overlay):
		var layer = city_name_overlay.get_parent()
		if layer != null:
			layer.queue_free()
	city_name_overlay = null
	city_name_input = null
	city_name_center_container = null
	city_name_keyboard_height = -1


func _on_viewport_size_changed():
	call_deferred("_apply_responsive_layout")

func _get_safe_area_insets():
	# Convert Android's physical safe-area rectangle into the current game viewport.
	var viewport_size = get_viewport_rect().size
	var screen_size = DisplayServer.screen_get_size()
	if screen_size.x <= 0 or screen_size.y <= 0:
		return Vector4.ZERO
	var safe_rect = DisplayServer.get_display_safe_area()
	if safe_rect.size.x <= 0 or safe_rect.size.y <= 0:
		return Vector4.ZERO
	var scale_x = viewport_size.x / float(screen_size.x)
	var scale_y = viewport_size.y / float(screen_size.y)
	return Vector4(
		maxf(0.0, float(safe_rect.position.x) * scale_x),
		maxf(0.0, float(safe_rect.position.y) * scale_y),
		maxf(0.0, float(screen_size.x - safe_rect.position.x - safe_rect.size.x) * scale_x),
		maxf(0.0, float(screen_size.y - safe_rect.position.y - safe_rect.size.y) * scale_y)
	)

func _apply_safe_area_to_floating_controls():
	var inset = safe_area_insets
	var viewport_size = get_viewport_rect().size
	var narrow = viewport_size.x < 500.0
	var usable_width = maxf(0.0, viewport_size.x - inset.x - inset.z)
	var right_edge = viewport_size.x - inset.z
	var button_size = Vector2(50, 50) if narrow else Vector2(56, 56)
	# The worker control includes a count ("۲/۲"), so it needs a horizontal
	# pill shape instead of the square footprint used by icon-only shortcuts.
	var worker_button_size = Vector2(76, 40) if narrow else Vector2(86, 44)
	var ranking_button_size = Vector2(60, 56) if narrow else Vector2(66, 60)
	var gap = 8.0
	# Keep the second row safely below the tallest first-row control.
	var row_y = inset.y + 16.0 + button_size.y + gap + 12.0

	# Normalize every floating action button and place them in one clean grid.
	for floating in [daily_reward_button, menu_button, help_button, construction_capacity_button, ranking_button, report_button]:
		if floating == null or not is_instance_valid(floating):
			continue
		floating.anchor_left = 0.0
		floating.anchor_top = 0.0
		floating.anchor_right = 0.0
		floating.anchor_bottom = 0.0
		var target_size = button_size
		if floating == construction_capacity_button:
			target_size = worker_button_size
		elif floating == ranking_button or floating == daily_reward_button:
			target_size = ranking_button_size
		floating.custom_minimum_size = target_size
		floating.size = target_size

	# Left controls: hamburger on top; ranking directly below it, with the
	# daily-reward calendar beside ranking on the same horizontal line.
	var left_x = inset.x + 12.0
	var top_y = inset.y + 16.0
	var menu_height = button_size.y
	if menu_button != null and is_instance_valid(menu_button):
		menu_button.position = Vector2(left_x, top_y)
		_apply_font(menu_button, 22 if narrow else 25)
		menu_height = maxf(menu_height, menu_button.get_combined_minimum_size().y)
	var shortcut_row_y = top_y + menu_height + gap
	if ranking_button != null and is_instance_valid(ranking_button):
		ranking_button.position = Vector2(left_x, shortcut_row_y)
		_apply_font(ranking_button, 27 if narrow else 31)
	if daily_reward_button != null and is_instance_valid(daily_reward_button):
		daily_reward_button.position = Vector2(left_x + ranking_button_size.x + gap, shortcut_row_y)
		_apply_font(daily_reward_button, 27 if narrow else 31)

	# Second row: keep the worker/construction button at the far right,
	# below the clock HUD, and distribute the remaining shortcuts to its left.
	var shortcuts = []
	for candidate in [report_button, help_button]:
		if candidate != null and is_instance_valid(candidate):
			shortcuts.append(candidate)
	var worker_button_valid = construction_capacity_button != null and is_instance_valid(construction_capacity_button)
	var worker_x = right_edge - worker_button_size.x - 12.0
	var shortcut_area_right = worker_x - gap if worker_button_valid else right_edge
	var shortcut_area_width = maxf(0.0, shortcut_area_right - inset.x)
	var usable_span = maxf(0.0, shortcut_area_width - button_size.x)
	var last_shortcut_index = maxi(1, shortcuts.size() - 1)
	for i in range(shortcuts.size()):
		var shortcut = shortcuts[i]
		var x = inset.x + usable_span * float(i) / float(last_shortcut_index)
		shortcut.position = Vector2(x, row_y)
		if shortcut == report_button:
			_apply_font(shortcut, 25 if narrow else 27)
		else:
			_apply_font(shortcut, 22 if narrow else 24)

	if day_night_hud != null and is_instance_valid(day_night_hud):
		var ultra_narrow = usable_width < 310.0
		var hud_width = maxf(100.0, usable_width - 24.0) if ultra_narrow else (136.0 if narrow else 152.0)
		day_night_hud.anchor_left = 0.0
		day_night_hud.anchor_right = 0.0
		day_night_hud.anchor_top = 0.0
		day_night_hud.anchor_bottom = 0.0
		day_night_hud.position = Vector2(right_edge - hud_width - 12.0, inset.y + 10.0)
		day_night_hud.custom_minimum_size = Vector2(hud_width, 52.0 if narrow else 56.0)
		day_night_hud.size = Vector2(hud_width, 52.0 if narrow else 56.0)
		if day_night_icon_label != null and is_instance_valid(day_night_icon_label):
			day_night_icon_label.custom_minimum_size = Vector2(32, 36) if narrow else Vector2(42, 42)
			_apply_font(day_night_icon_label, 22 if narrow else 29)
		if day_night_day_label != null and is_instance_valid(day_night_day_label):
			_apply_font(day_night_day_label, 12 if narrow else 14)
		if day_night_timer_label != null and is_instance_valid(day_night_timer_label):
			_apply_font(day_night_timer_label, 12 if narrow else 14)

	# Keep the worker shortcut close to the clock instead of pushing it below
	# the full currency header; the right-side column is reserved for this control.
	if worker_button_valid:
		var worker_row_y = row_y
		if day_night_hud != null and is_instance_valid(day_night_hud):
			worker_row_y = maxf(worker_row_y, day_night_hud.get_global_rect().end.y + 10.0)
		construction_capacity_button.position = Vector2(worker_x, worker_row_y)
		_apply_font(construction_capacity_button, 20 if narrow else 22)

	if construction_capacity_button != null and is_instance_valid(construction_capacity_button):
		_update_construction_capacity_button()

func _apply_responsive_layout():
	if main_layout == null or not is_instance_valid(main_layout):
		return
	var viewport_size = get_viewport_rect().size
	if viewport_size.x <= 0.0 or viewport_size.y <= 0.0:
		return
	if viewport_size.is_equal_approx(last_layout_viewport_size):
		return
	var previous_scroll = 0
	if game_scroll_container != null and is_instance_valid(game_scroll_container):
		previous_scroll = game_scroll_container.scroll_vertical
	last_layout_viewport_size = viewport_size
	var compact = viewport_size.x < 900.0
	var narrow = viewport_size.x < 380.0
	var short_screen = viewport_size.y < 500.0
	var horizontal_margin = 12.0 if narrow else 22.0
	var top_margin = 24.0 if not short_screen else 18.0
	var bottom_margin = 24.0 if not short_screen else 18.0
	safe_area_insets = _get_safe_area_insets()
	main_layout.offset_left = safe_area_insets.x + horizontal_margin
	main_layout.offset_right = -(safe_area_insets.z + horizontal_margin)
	main_layout.offset_top = safe_area_insets.y + top_margin
	main_layout.offset_bottom = -(safe_area_insets.w + bottom_margin)
	_apply_safe_area_to_floating_controls()
	# Recalculate once container layout has settled so the worker pill uses the
	# final currency HUD bounds on compact Android screens.
	call_deferred("_apply_safe_area_to_floating_controls")
	main_layout.add_theme_constant_override("separation", 8 if viewport_size.y < 500.0 else (12 if compact else 12))
	if main_navigation_grid != null and is_instance_valid(main_navigation_grid):
		main_navigation_grid.visible = false
	# The five-item dock is the primary navigation on every screen size.
	if bottom_navigation_bar != null and is_instance_valid(bottom_navigation_bar):
		# Keep the dock tall enough for larger icons and captions without wrapping.
		bottom_navigation_bar.custom_minimum_size.y = 154 if compact else 162
	for button in bottom_navigation_buttons.values():
		if button == null or not is_instance_valid(button):
			continue
		var icon_label = button.get_node_or_null("BottomNavContent/BottomNavIcon")
		var caption_label = button.get_node_or_null("BottomNavContent/BottomNavCaption")
		if icon_label != null:
			icon_label.add_theme_font_size_override("font_size", 48)
			icon_label.custom_minimum_size.y = 52
		if caption_label != null:
			# Keep a little extra room on narrow phones to guarantee one-line labels.
			_apply_font(caption_label, 16 if viewport_size.x >= 400.0 else 15)
			caption_label.autowrap_mode = TextServer.AUTOWRAP_OFF
			caption_label.clip_text = false
	if main_navigation_grid != null and is_instance_valid(main_navigation_grid):
		# Keep three columns on wider landscape phones so navigation does not
		# consume most of the short screen; use two on portrait phones.
		main_navigation_grid.columns = 3 if viewport_size.x >= 650.0 and viewport_size.x > viewport_size.y else 2
	for button in navigation_buttons:
		if button == null or not is_instance_valid(button):
			continue
		button.custom_minimum_size = Vector2(0, 52 if viewport_size.y < 500.0 else 58)
		_apply_font(button, 14 if narrow else (16 if compact else 18))
		button.alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var available_modal_width = maxf(0.0, viewport_size.x - safe_area_insets.x - safe_area_insets.z - 32.0)
	if menu_card != null and is_instance_valid(menu_card):
		menu_card.custom_minimum_size = Vector2(min(440.0, available_modal_width), 0)
		var menu_scroll = menu_card.find_child("PhoneMenuScroll", true, false)
		if menu_scroll is ScrollContainer:
			menu_scroll.custom_minimum_size.y = maxf(80.0, minf(560.0, viewport_size.y - safe_area_insets.y - safe_area_insets.w - 190.0))
	if menu_overlay != null and is_instance_valid(menu_overlay):
		var menu_center = menu_overlay.find_child("MenuSafeCenter", true, false)
		if menu_center is Control:
			menu_center.offset_left = safe_area_insets.x + 16.0
			menu_center.offset_right = -(safe_area_insets.z + 16.0)
			menu_center.offset_top = safe_area_insets.y + 16.0
			menu_center.offset_bottom = -(safe_area_insets.w + 16.0)
	if city_name_center_container != null and is_instance_valid(city_name_center_container):
		city_name_keyboard_height = -1
		_update_city_name_keyboard_position()
	if help_overlay != null and is_instance_valid(help_overlay):
		var help_center = help_overlay.find_child("HelpSafeCenter", true, false)
		if help_center is Control:
			help_center.offset_left = safe_area_insets.x + 16.0
			help_center.offset_right = -(safe_area_insets.z + 16.0)
			help_center.offset_top = safe_area_insets.y + 16.0
			help_center.offset_bottom = -(safe_area_insets.w + 16.0)
		var help_card = help_overlay.find_child("HelpModalCard", true, false)
		if help_card is Control:
			help_card.custom_minimum_size = Vector2(minf(560.0, available_modal_width), minf(760.0, maxf(0.0, viewport_size.y - safe_area_insets.y - safe_area_insets.w - 32.0)))
	if header_label != null and is_instance_valid(header_label):
		_apply_font(header_label, 22 if compact else 26)
	if game != null and content != null and is_instance_valid(content):
		show_page(current_page)
		if game_scroll_container != null and is_instance_valid(game_scroll_container):
			game_scroll_container.scroll_vertical = previous_scroll

func _get_ambient_background_target():
	# Muted colors keep the time-of-day atmosphere gentle and readable.
	var day_color = Color("#24394b")
	var dusk_color = Color("#3a3540")
	var night_color = Color("#151f31")
	var t = float(clock_cycle_seconds)
	if t < 30.0:
		return night_color.lerp(day_color, smoothstep(0.0, 30.0, t))
	if t < 360.0:
		return day_color
	if t < 420.0:
		return day_color.lerp(dusk_color, smoothstep(360.0, 420.0, t))
	if t < 570.0:
		return night_color
	return night_color.lerp(day_color, smoothstep(570.0, 600.0, t))

func _update_ambient_background(delta, immediate=false):
	if ambient_background == null or not is_instance_valid(ambient_background):
		return
	var target = _get_ambient_background_target()
	if immediate:
		ambient_background_color = target
	else:
		# Slow interpolation avoids abrupt flashes and distracting changes.
		ambient_background_color = ambient_background_color.lerp(target, clamp(float(delta) * 0.045, 0.0, 1.0))
	ambient_background.color = ambient_background_color


func _create_currency_hud(parent: VBoxContainer, compact_layout: bool):
	currency_hud = HBoxContainer.new()
	currency_hud.name = "CurrencyHud"
	currency_hud.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	currency_hud.add_theme_constant_override("separation", 10 if compact_layout else 14)
	parent.add_child(currency_hud)

	var money_card = _create_currency_card("💰", "پول شهر", compact_layout)
	money_balance_label = money_card.get_node("Content/Details/Amount")
	currency_hud.add_child(money_card)

	var coin_card = _create_currency_card("🪙", "Zeka Coin", compact_layout)
	zeka_coin_balance_label = coin_card.get_node("Content/Details/Amount")
	currency_hud.add_child(coin_card)
	_refresh_currency_hud()


func _create_currency_card(icon_text: String, title_text: String, compact_layout: bool) -> PanelContainer:
	var card = PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size = Vector2(0, 66 if compact_layout else 72)
	var panel_style = StyleBoxFlat.new()
	panel_style.bg_color = Color("#526f89")
	panel_style.border_color = Color("#d8e8f2")
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(30)
	panel_style.content_margin_left = 9
	panel_style.content_margin_right = 10
	panel_style.content_margin_top = 5
	panel_style.content_margin_bottom = 5
	card.add_theme_stylebox_override("panel", panel_style)

	var content_row = HBoxContainer.new()
	content_row.name = "Content"
	content_row.alignment = BoxContainer.ALIGNMENT_CENTER
	content_row.add_theme_constant_override("separation", 7)
	card.add_child(content_row)

	var icon = Label.new()
	icon.text = icon_text
	icon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	icon.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	icon.custom_minimum_size = Vector2(38 if compact_layout else 44, 42)
	_apply_font(icon, 29 if compact_layout else 33)
	content_row.add_child(icon)

	var details = VBoxContainer.new()
	details.name = "Details"
	details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	details.alignment = BoxContainer.ALIGNMENT_CENTER
	details.add_theme_constant_override("separation", 0)
	content_row.add_child(details)

	var title = Label.new()
	title.text = title_text
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", Color("#e3edf5"))
	_apply_font(title, 11 if compact_layout else 12)
	details.add_child(title)

	var amount = Label.new()
	amount.name = "Amount"
	amount.text = "0"
	amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	amount.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	amount.add_theme_color_override("font_color", Color("#ffffff"))
	amount.add_theme_color_override("font_shadow_color", Color("#20394f"))
	amount.add_theme_constant_override("shadow_offset_y", 1)
	amount.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	amount.clip_text = true
	_apply_font(amount, 21 if compact_layout else 24)
	details.add_child(amount)
	return card


func _refresh_currency_hud():
	if game == null:
		return
	if money_balance_label != null and is_instance_valid(money_balance_label):
		money_balance_label.text = PersianText.reshaper(str(int(game.state.get("money", 0))))
	if zeka_coin_balance_label != null and is_instance_valid(zeka_coin_balance_label):
		zeka_coin_balance_label.text = PersianText.reshaper(str(game.get_zeka_coins()))


func _create_bottom_navigation(parent: VBoxContainer, compact_layout: bool):
	bottom_navigation_bar = PanelContainer.new()
	bottom_navigation_bar.name = "BottomNavigationBar"
	bottom_navigation_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bottom_navigation_bar.custom_minimum_size = Vector2(0, 150 if compact_layout else 158)
	var dock_style = StyleBoxFlat.new()
	dock_style.bg_color = Color("#34485b")
	dock_style.border_color = Color("#8297a8")
	dock_style.border_width_top = 1
	dock_style.content_margin_left = 4
	dock_style.content_margin_right = 4
	dock_style.content_margin_top = 9
	dock_style.content_margin_bottom = 8
	bottom_navigation_bar.add_theme_stylebox_override("panel", dock_style)
	parent.add_child(bottom_navigation_bar)

	# Keep the legacy hint node available for UI regression checks without displaying text.
	# Horizontal navigation remains gesture-based, but the hint itself stays hidden.
	var gesture_hint = Label.new()
	gesture_hint.name = "HomeGestureHint"
	gesture_hint.text = ""
	gesture_hint.visible = false
	bottom_navigation_bar.add_child(gesture_hint)

	var dock_row = HBoxContainer.new()
	dock_row.add_theme_constant_override("separation", 0)
	dock_row.alignment = BoxContainer.ALIGNMENT_CENTER
	bottom_navigation_bar.add_child(dock_row)
	bottom_navigation_buttons.clear()
	var entries = [
		{"id":"development","icon":"🏗️","label":_tr("ساخت و ساز"),"page":"development"},
		{"id":"missions","icon":"🏆","label":_tr("ماموریت‌ها"),"page":"missions"},
		{"id":"home","icon":"🏠","label":_tr("شهر من"),"page":"home"},
		{"id":"commerce","icon":"🛒","label":_tr("بازار و انبار"),"page":"commerce"},
		{"id":"bank","icon":"🏦","label":_tr("بانک"),"page":"bank"}
	]
	for entry in entries:
		# A slim vertical divider separates each of the five navigation targets.
		if dock_row.get_child_count() > 0:
			var divider = ColorRect.new()
			divider.name = "BottomNavDivider"
			divider.color = Color("#8297a8")
			divider.custom_minimum_size = Vector2(1, 100)
			divider.size_flags_vertical = Control.SIZE_EXPAND_FILL
			divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
			dock_row.add_child(divider)
		# Keep the icon visually dominant above a single-line caption.
		# The whole stack is inside one Button, so the complete tile remains tappable.
		var button = Button.new()
		button.name = "BottomNav_" + str(entry.id)
		button.text = ""
		button.custom_minimum_size = Vector2(0, 96)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.size_flags_stretch_ratio = 1.0
		button.alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.flat = true
		var nav_stack = VBoxContainer.new()
		nav_stack.name = "BottomNavContent"
		nav_stack.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		nav_stack.add_theme_constant_override("separation", 2)
		nav_stack.alignment = BoxContainer.ALIGNMENT_CENTER
		nav_stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
		nav_stack.add_theme_constant_override("margin_left", 1)
		nav_stack.add_theme_constant_override("margin_right", 1)
		button.add_child(nav_stack)
		var icon_label = Label.new()
		icon_label.name = "BottomNavIcon"
		icon_label.text = str(entry.icon)
		icon_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		icon_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		icon_label.custom_minimum_size = Vector2(0, 48)
		icon_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		icon_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon_label.add_theme_font_size_override("font_size", 48)
		nav_stack.add_child(icon_label)
		var caption_label = Label.new()
		caption_label.name = "BottomNavCaption"
		caption_label.text = str(entry.label)
		caption_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		caption_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		caption_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		caption_label.clip_text = false
		caption_label.autowrap_mode = TextServer.AUTOWRAP_OFF
		caption_label.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
		caption_label.add_theme_color_override("font_color", Color("#e5edf5"))
		caption_label.add_theme_font_size_override("font_size", 16 if get_viewport_rect().size.x >= 400.0 else 15)
		_apply_font(caption_label, 16 if get_viewport_rect().size.x >= 400.0 else 15)
		nav_stack.add_child(caption_label)
		var target_page = str(entry.page)
		button.pressed.connect(func():
			show_page(target_page)
		)
		if str(entry.id) == "missions":
			mission_badge_panel = PanelContainer.new()
			mission_badge_panel.name = "MissionRewardNotificationBadge"
			mission_badge_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
			mission_badge_panel.custom_minimum_size = Vector2(22, 22)
			mission_badge_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
			mission_badge_panel.offset_left = -12
			mission_badge_panel.offset_top = 2
			mission_badge_panel.offset_right = 10
			mission_badge_panel.offset_bottom = 24
			mission_badge_panel.z_index = 10
			var badge_style = StyleBoxFlat.new()
			badge_style.bg_color = Color("#ef4444")
			badge_style.set_corner_radius_all(11)
			badge_style.content_margin_left = 2
			badge_style.content_margin_right = 2
			badge_style.content_margin_top = 0
			badge_style.content_margin_bottom = 0
			mission_badge_panel.add_theme_stylebox_override("panel", badge_style)
			var badge_text = Label.new()
			badge_text.name = "MissionRewardNotificationCount"
			badge_text.text = "0"
			badge_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			badge_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			badge_text.add_theme_color_override("font_color", Color("#ffffff"))
			badge_text.add_theme_font_size_override("font_size", 12)
			mission_badge_panel.add_child(badge_text)
			button.add_child(mission_badge_panel)
			mission_badge_panel.visible = false
		dock_row.add_child(button)
		bottom_navigation_buttons[str(entry.id)] = button
	_update_bottom_navigation()


func _update_bottom_navigation():
	if bottom_navigation_buttons.is_empty():
		return
	var active_id = ""
	match current_page:
		"home": active_id = "home"
		"development", "buildings", "transport": active_id = "development"
		"storage", "commerce", "imports": active_id = "commerce"
		"missions", "progress": active_id = "missions"
		"commerce": active_id = "commerce"
		"bank": active_id = "bank"
	for id in bottom_navigation_buttons.keys():
		var button = bottom_navigation_buttons[id]
		if button == null or not is_instance_valid(button):
			continue
		var selected = str(id) == active_id
		var style = StyleBoxFlat.new()
		# A subtle teal selection is applied uniformly to whichever tab is active.
		style.bg_color = Color("#29495B") if selected else Color(0, 0, 0, 0)
		style.set_corner_radius_all(8)
		style.set_border_width_all(0)
		style.border_width_bottom = 3 if selected else 0
		style.border_color = Color("#65C8E8")
		style.content_margin_top = 8
		style.content_margin_bottom = 7
		style.content_margin_left = 2
		style.content_margin_right = 2
		button.add_theme_stylebox_override("normal", style)
		var hover = style.duplicate()
		if not selected:
			hover.bg_color = Color("#223D50")
		button.add_theme_stylebox_override("hover", hover)
		button.add_theme_stylebox_override("pressed", hover)
		button.add_theme_color_override("font_color", Color("#ffffff") if selected else Color("#e5edf5"))
		button.scale = Vector2(1.0, 1.0)
		# Preserve identical geometry for every tab, including the center home tab.
		button.custom_minimum_size.y = 138 if bottom_navigation_bar != null and get_viewport_rect().size.x < 900.0 else 146


func _build_ui():
	ambient_background = ColorRect.new()
	ambient_background.name = "SoftDayNightBackground"
	ambient_background.color = Color("#172536")
	ambient_background.anchor_right = 1
	ambient_background.anchor_bottom = 1
	ambient_background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ambient_background.z_index = -100
	add_child(ambient_background)
	_update_ambient_background(0.0, true)
	var root = VBoxContainer.new()
	main_layout = root
	root.name = "MainLayout"
	root.anchor_right = 1
	root.anchor_bottom = 1
	var initial_viewport_size = get_viewport_rect().size
	var compact_layout = initial_viewport_size.x < 900.0
	var narrow_layout = initial_viewport_size.x < 380.0
	var short_screen = initial_viewport_size.y < 500.0
	var horizontal_margin = 18.0 if narrow_layout else (22.0 if compact_layout else 28.0)
	var top_margin = 18.0 if short_screen else (40.0 if compact_layout else 36.0)
	var bottom_margin = 18.0 if short_screen else (28.0 if compact_layout else 26.0)
	root.offset_left = horizontal_margin
	root.offset_top = top_margin
	root.offset_right = -horizontal_margin
	root.offset_bottom = -bottom_margin
	root.add_theme_constant_override("separation", 16 if compact_layout else 12)
	add_child(root)
	header_label = Label.new()
	header_label.text = PersianText.reshaper(str(game.state.get("city_name", "شهر من")))
	header_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	header_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	header_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_apply_font(header_label, 28 if compact_layout else 26)
	header_label.add_theme_color_override("font_color", Color("#ffffff"))
	root.add_child(header_label)
	brand_label = Label.new()
	brand_label.text = "✦  MINI ZEKA CITY  ✦"
	brand_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	brand_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	brand_label.add_theme_color_override("font_color", Color("#7dd3fc"))
	brand_label.add_theme_color_override("font_shadow_color", Color("#0c4a6e"))
	brand_label.add_theme_constant_override("shadow_offset_x", 1)
	brand_label.add_theme_constant_override("shadow_offset_y", 1)
	_apply_font(brand_label, 12 if compact_layout else 14)
	root.add_child(brand_label)
	# The home dashboard already contains the actionable satisfaction card; omit the duplicate header chip.
	satisfaction_warning_control = null
	# Add a little breathing room above the currency cards.
	var currency_top_spacing = Control.new()
	currency_top_spacing.name = "CurrencyTopSpacing"
	currency_top_spacing.custom_minimum_size.y = 12.0 if compact_layout else 14.0
	root.add_child(currency_top_spacing)
	_create_currency_hud(root, compact_layout)
	var menu_row = HBoxContainer.new()
	menu_row.alignment = BoxContainer.ALIGNMENT_CENTER
	root.add_child(menu_row)
	menu_button = Button.new()
	menu_button.text = "☰"
	menu_button.tooltip_text = "باز کردن منوی بازی"
	menu_button.custom_minimum_size = Vector2(68 if compact_layout else 60, 62 if compact_layout else 52)
	menu_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_apply_font(menu_button, 29 if compact_layout else 25)
	_style_button(menu_button, true)
	menu_row.add_child(menu_button)

	# The guide is available from the settings menu; keep the header uncluttered.
	menu_row.remove_child(menu_button)
	menu_row.visible = false
	menu_button.anchor_left = 0.0
	menu_button.anchor_top = 0.0
	menu_button.anchor_right = 0.0
	menu_button.anchor_bottom = 0.0
	menu_button.position = Vector2(105, 48)
	menu_button.z_index = 15
	add_child(menu_button)
	daily_reward_button = Button.new()
	daily_reward_button.name = "DailyRewardCalendarButton"
	daily_reward_button.text = "🗓️"
	daily_reward_button.tooltip_text = "تقویم جایزه ورود روزانه"
	daily_reward_button.custom_minimum_size = Vector2(50, 50)
	daily_reward_button.anchor_left = 0.0
	daily_reward_button.anchor_top = 0.0
	daily_reward_button.anchor_right = 0.0
	daily_reward_button.anchor_bottom = 0.0
	daily_reward_button.z_index = 15
	_apply_font(daily_reward_button, 25)
	_style_button(daily_reward_button, true)
	daily_reward_button.pressed.connect(_open_daily_reward_calendar)
	add_child(daily_reward_button)
	# Full-screen modal menu dims the city and separates menu actions
	# from the navigation and city controls behind it.
	var menu_layer = CanvasLayer.new()
	menu_layer.layer = 50
	add_child(menu_layer)
	menu_overlay = ColorRect.new()
	menu_overlay.name = "GameMenuBackdrop"
	# A dim translucent backdrop gives the menu a frosted-glass feel.
	menu_overlay.color = Color(0.025, 0.055, 0.09, 0.72)
	menu_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	menu_overlay.visible = false
	menu_layer.add_child(menu_overlay)
	# Help uses its own modal surface so the city navigation is fully covered.
	help_overlay = ColorRect.new()
	help_overlay.name = "GameHelpBackdrop"
	help_overlay.color = Color("#0b1727")
	help_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	help_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	help_overlay.visible = false
	menu_layer.add_child(help_overlay)
	var help_center = CenterContainer.new()
	help_center.name = "HelpSafeCenter"
	help_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var help_safe = _get_safe_area_insets()
	help_center.offset_left = help_safe.x + 16.0
	help_center.offset_right = -(help_safe.z + 16.0)
	help_center.offset_top = help_safe.y + 16.0
	help_center.offset_bottom = -(help_safe.w + 16.0)
	help_overlay.add_child(help_center)
	var help_card = PanelContainer.new()
	help_card.name = "HelpModalCard"
	var initial_safe = _get_safe_area_insets()
	help_card.custom_minimum_size = Vector2(min(560.0, initial_viewport_size.x - initial_safe.x - initial_safe.z - 32.0), min(760.0, initial_viewport_size.y - initial_safe.y - initial_safe.w - 32.0))
	help_card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var help_card_style = StyleBoxFlat.new()
	help_card_style.bg_color = Color("#101f32")
	help_card_style.border_color = Color("#38bdf8")
	help_card_style.set_border_width_all(2)
	help_card_style.set_corner_radius_all(20)
	help_card_style.content_margin_left = 14
	help_card_style.content_margin_right = 14
	help_card_style.content_margin_top = 12
	help_card_style.content_margin_bottom = 12
	help_card.add_theme_stylebox_override("panel", help_card_style)
	help_center.add_child(help_card)
	var help_layout = VBoxContainer.new()
	help_layout.size_flags_vertical = Control.SIZE_EXPAND_FILL
	help_layout.add_theme_constant_override("separation", 10)
	help_card.add_child(help_layout)
	var help_header = HBoxContainer.new()
	help_header.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	help_layout.add_child(help_header)
	var help_heading = Label.new()
	help_heading.text = PersianText.reshaper("راهنمای بازی")
	help_heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	help_heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_apply_font(help_heading, 22 if compact_layout else 20)
	help_heading.add_theme_color_override("font_color", Color("#f8fafc"))
	help_header.add_child(help_heading)
	var help_spacer = Control.new()
	help_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	help_header.add_child(help_spacer)
	var help_close_button = Button.new()
	help_close_button.text = "✕"
	help_close_button.tooltip_text = "بستن راهنما"
	help_close_button.custom_minimum_size = Vector2(48, 46)
	_apply_font(help_close_button, 24)
	_style_button(help_close_button, false)
	help_close_button.connect("pressed", Callable(self, "_close_help"))
	help_header.add_child(help_close_button)
	help_body = VBoxContainer.new()
	help_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	help_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	help_body.add_theme_constant_override("separation", 10)
	help_layout.add_child(help_body)
	var menu_center = CenterContainer.new()
	menu_center.name = "MenuSafeCenter"
	menu_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var menu_safe = _get_safe_area_insets()
	menu_center.offset_left = menu_safe.x + 16.0
	menu_center.offset_right = -(menu_safe.z + 16.0)
	menu_center.offset_top = menu_safe.y + 16.0
	menu_center.offset_bottom = -(menu_safe.w + 16.0)
	menu_overlay.add_child(menu_center)
	menu_card = PanelContainer.new()
	var menu_initial_safe = _get_safe_area_insets()
	menu_card.custom_minimum_size = Vector2(min(440.0, initial_viewport_size.x - menu_initial_safe.x - menu_initial_safe.z - 32.0), 0)
	menu_card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var menu_card_style = StyleBoxFlat.new()
	# Frosted-glass style: translucent deep-blue surface, soft edge, and restrained highlight.
	menu_card_style.bg_color = Color(0.055, 0.12, 0.19, 0.84)
	menu_card_style.border_color = Color(0.45, 0.78, 0.91, 0.42)
	menu_card_style.set_border_width_all(1)
	menu_card_style.set_corner_radius_all(20)
	menu_card_style.content_margin_left = 18
	menu_card_style.content_margin_right = 18
	menu_card_style.content_margin_top = 18
	menu_card_style.content_margin_bottom = 18
	menu_card_style.shadow_color = Color(0, 0, 0, 0.55)
	menu_card_style.shadow_size = 18
	menu_card.add_theme_stylebox_override("panel", menu_card_style)
	menu_center.add_child(menu_card)
	# PanelContainer must own one vertical content root; header and scroll live inside it.
	var menu_content = VBoxContainer.new()
	menu_content.name = "MenuContent"
	menu_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	menu_content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	menu_content.add_theme_constant_override("separation", 12)
	menu_card.add_child(menu_content)
	var menu_header = HBoxContainer.new()
	menu_header.name = "MenuHeader"
	menu_header.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	menu_header.add_theme_constant_override("separation", 8)
	menu_content.add_child(menu_header)
	var menu_heading = Label.new()
	menu_heading.text = PersianText.reshaper("منوی بازی")
	menu_heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	menu_heading.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	menu_heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_apply_font(menu_heading, 23 if compact_layout else 21)
	menu_heading.add_theme_color_override("font_color", Color("#f8fafc"))
	menu_header.add_child(menu_heading)
	var menu_close_button = Button.new()
	menu_close_button.name = "MenuCloseButton"
	menu_close_button.text = "✕"
	menu_close_button.tooltip_text = "بستن منو"
	menu_close_button.custom_minimum_size = Vector2(52, 50)
	menu_close_button.size_flags_horizontal = Control.SIZE_SHRINK_END
	menu_close_button.focus_mode = Control.FOCUS_NONE
	_apply_font(menu_close_button, 27)
	var menu_close_style = StyleBoxFlat.new()
	menu_close_style.bg_color = Color(0.72, 0.20, 0.22, 0.82)
	menu_close_style.border_color = Color(1.0, 0.68, 0.66, 0.72)
	menu_close_style.set_border_width_all(1)
	menu_close_style.set_corner_radius_all(16)
	menu_close_button.add_theme_stylebox_override("normal", menu_close_style)
	var menu_close_hover = menu_close_style.duplicate()
	menu_close_hover.bg_color = Color(0.88, 0.25, 0.27, 0.96)
	menu_close_button.add_theme_stylebox_override("hover", menu_close_hover)
	menu_close_button.add_theme_color_override("font_color", Color("#ffffff"))
	menu_close_button.add_theme_color_override("font_hover_color", Color("#ffffff"))
	menu_close_button.pressed.connect(_close_game_menu)
	menu_header.add_child(menu_close_button)
	var menu_scroll = ScrollContainer.new()
	menu_scroll.name = "PhoneMenuScroll"
	menu_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	menu_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	menu_scroll.custom_minimum_size = Vector2(0, min(560.0, max(220.0, get_viewport_rect().size.y - 150.0)))
	menu_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	menu_content.add_child(menu_scroll)
	menu_panel = VBoxContainer.new()
	menu_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	menu_panel.add_theme_constant_override("separation", 12)
	menu_scroll.add_child(menu_panel)
	var navigation_heading = Label.new()
	navigation_heading.text = PersianText.reshaper("تنظیمات و ابزارهای بازی")
	navigation_heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_apply_font(navigation_heading, 18 if compact_layout else 17)
	navigation_heading.add_theme_color_override("font_color", Color("#7dd3fc"))
	menu_panel.add_child(navigation_heading)
	var settings_items = [
		{"t":"🔊 صدا و موسیقی","action":"open_audio_settings"},
		{"t":"🎮 تنظیمات بازی","action":"open_game_settings"},
		{"t":"❔ راهنمای بازی","action":"open_help"},
		{"t":"🔄 شروع دوباره شهر","action":"confirm_restart_from_menu"}
	]
	for menu_item in settings_items:
		var section_button = Button.new()
		section_button.name = "MenuAction_" + str(menu_item.action)
		section_button.text = PersianText.reshaper(str(menu_item.t))
		section_button.custom_minimum_size = Vector2(0, 52 if compact_layout else 48)
		section_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_apply_font(section_button, 17 if compact_layout else 16)
		_style_button(section_button, true)
		var action_name = str(menu_item.action)
		if action_name == "confirm_restart_from_menu":
			# Connect restart confirmation directly; it must not close the menu.
			section_button.pressed.connect(confirm_restart_from_menu)
		else:
			# Bind each action as an immutable signal argument.
			section_button.pressed.connect(_on_settings_menu_action.bind(action_name))
		menu_panel.add_child(section_button)
	# Replace the default bright separator with a subtle glass-like accent line.
	var menu_divider = ColorRect.new()
	menu_divider.name = "MenuSoftDivider"
	menu_divider.custom_minimum_size = Vector2(0, 1)
	menu_divider.color = Color(0.55, 0.78, 0.91, 0.22)
	menu_divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu_panel.add_child(menu_divider)
	# The menu is closed from the X button in the card header.
	menu_button.connect("pressed", Callable(self, "_toggle_game_menu"))
	# Restart confirmation is a separate centered modal, never part of the
	# scrolling menu. This keeps both actions fully visible on short phone screens.
	var restart_center = CenterContainer.new()
	restart_center.name = "RestartConfirmationCenter"
	restart_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var restart_safe = _get_safe_area_insets()
	restart_center.offset_left = restart_safe.x + 18.0
	restart_center.offset_right = -(restart_safe.z + 18.0)
	restart_center.offset_top = restart_safe.y + 18.0
	restart_center.offset_bottom = -(restart_safe.w + 18.0)
	restart_center.mouse_filter = Control.MOUSE_FILTER_STOP
	restart_center.visible = false
	menu_overlay.add_child(restart_center)
	restart_confirm_panel = PanelContainer.new()
	restart_confirm_panel.name = "RestartConfirmationCard"
	restart_confirm_panel.custom_minimum_size = Vector2(min(420.0, initial_viewport_size.x - restart_safe.x - restart_safe.z - 52.0), 0)
	var restart_card_style = StyleBoxFlat.new()
	restart_card_style.bg_color = Color("#14243a")
	restart_card_style.border_color = Color("#f59e0b")
	restart_card_style.set_border_width_all(2)
	restart_card_style.set_corner_radius_all(20)
	restart_card_style.content_margin_left = 18
	restart_card_style.content_margin_right = 18
	restart_card_style.content_margin_top = 18
	restart_card_style.content_margin_bottom = 18
	restart_confirm_panel.add_theme_stylebox_override("panel", restart_card_style)
	restart_center.add_child(restart_confirm_panel)
	var restart_confirm_content = VBoxContainer.new()
	restart_confirm_content.add_theme_constant_override("separation", 10)
	restart_confirm_panel.add_child(restart_confirm_content)
	var restart_confirm_text = Label.new()
	restart_confirm_text.text = PersianText.reshaper("⚠️ شروع دوباره شهر؟\n\nصفر می‌شوند: ساختمان‌ها، جمعیت، خزانه و پول، منابع و کالاها، سطح و تجربه شهر، مأموریت‌ها و پیشرفت دستاوردها.\n\nپس از کسر زکای دریافت‌شده از دستاوردها، باقی‌مانده موجودی Zeka Coin حفظ می‌شود.\n\nآیا مطمئن هستید؟")
	restart_confirm_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	restart_confirm_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	restart_confirm_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	restart_confirm_text.custom_minimum_size = Vector2(0, 94 if compact_layout else 76)
	_apply_font(restart_confirm_text, 18 if compact_layout else 17)
	restart_confirm_text.add_theme_color_override("font_color", Color("#fde68a"))
	restart_confirm_content.add_child(restart_confirm_text)
	var restart_yes_button = Button.new()
	restart_yes_button.text = PersianText.reshaper("بله، شروع دوباره")
	restart_yes_button.custom_minimum_size = Vector2(0, 52)
	restart_yes_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_apply_font(restart_yes_button, 18 if compact_layout else 17)
	_style_button(restart_yes_button, false)
	restart_yes_button.pressed.connect(_restart_city)
	restart_confirm_content.add_child(restart_yes_button)
	var restart_no_button = Button.new()
	restart_no_button.text = PersianText.reshaper("انصراف")
	restart_no_button.custom_minimum_size = Vector2(0, 52)
	restart_no_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_apply_font(restart_no_button, 18 if compact_layout else 17)
	_style_button(restart_no_button, true)
	restart_no_button.pressed.connect(_cancel_restart)
	restart_confirm_content.add_child(restart_no_button)
	_build_exit_confirmation(menu_layer)
	# Persistent city progression panel: stays visible above navigation on every page.
	var progress_panel = VBoxContainer.new()
	progress_panel.add_theme_constant_override("separation", 3)
	root.add_child(progress_panel)
	level_status_label = Label.new()
	level_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	level_status_label.add_theme_color_override("font_color", Color("#fbbf24"))
	_apply_font(level_status_label, 17 if compact_layout else 15)
	progress_panel.add_child(level_status_label)
	level_status_bar = ProgressBar.new()
	level_status_bar.min_value = 0
	level_status_bar.max_value = 100
	level_status_bar.value = 100
	level_status_bar.show_percentage = false
	level_status_bar.custom_minimum_size = Vector2(0, 10 if compact_layout else 8)
	var level_fill = StyleBoxFlat.new()
	level_fill.bg_color = Color("#d97706")
	level_fill.set_corner_radius_all(5)
	level_status_bar.add_theme_stylebox_override("fg", level_fill)
	var level_bg = StyleBoxFlat.new()
	level_bg.bg_color = Color("#334155")
	level_bg.set_corner_radius_all(5)
	level_status_bar.add_theme_stylebox_override("bg", level_bg)
	progress_panel.add_child(level_status_bar)
	xp_progress_label = Label.new()
	xp_progress_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	xp_progress_label.add_theme_color_override("font_color", Color("#a5f3fc"))
	_apply_font(xp_progress_label, 15 if compact_layout else 13)
	progress_panel.add_child(xp_progress_label)
	xp_progress_bar = ProgressBar.new()
	xp_progress_bar.min_value = 0
	xp_progress_bar.max_value = 100
	xp_progress_bar.show_percentage = false
	xp_progress_bar.custom_minimum_size = Vector2(0, 12 if compact_layout else 10)
	var xp_fill = StyleBoxFlat.new()
	xp_fill.bg_color = Color("#06b6d4")
	xp_fill.set_corner_radius_all(5)
	xp_progress_bar.add_theme_stylebox_override("fg", xp_fill)
	var xp_bg = StyleBoxFlat.new()
	xp_bg.bg_color = Color("#334155")
	xp_bg.set_corner_radius_all(5)
	xp_progress_bar.add_theme_stylebox_override("bg", xp_bg)
	progress_panel.add_child(xp_progress_bar)
	_update_progress_hud()
	var nav = GridContainer.new()
	main_navigation_grid = nav
	nav.name = "MainNavigationGrid"
	nav.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nav.columns = 2 if compact_layout else 3
	nav.add_theme_constant_override("h_separation", 8)
	nav.add_theme_constant_override("v_separation", 8)
	root.add_child(nav)
	navigation_buttons.clear()
	for item in [{"t":"شهر من و شهروندان","p":"home"},{"t":"ساختمان‌ها","p":"buildings"},{"t":"بانک و امور مالی","p":"bank"},{"t":"شهرداری","p":"municipality"},{"t":"اقتصاد خصوصی","p":"private_economy"},{"t":"بازار و تجارت","p":"commerce"},{"t":"توسعه شهر","p":"transport"},{"t":"انبار","p":"storage"},{"t":"گزارش","p":"report"},{"t":"پیشرفت و مأموریت‌ها","p":"missions"}]:
		var nav_item = VBoxContainer.new()
		nav_item.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nav_item.add_theme_constant_override("separation", 2)
		var nav_title = str(item.t)
		if compact_layout:
			match str(item.p):
				"home": nav_title = "شهر من"
				"buildings": nav_title = "ساختمان"
				"bank": nav_title = "بانک"
				"private_economy": nav_title = "اقتصاد"
				"commerce": nav_title = "بازار"
				"transport": nav_title = "توسعه شهر"
				"missions": nav_title = "پیشرفت"
				"progress": nav_title = "پیشرفت"
		var b = Button.new()
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.text_direction = Control.TEXT_DIRECTION_RTL
		var civic_page_locked = item.p in ["municipality", "private_economy"] and not game.has_municipal_hall()
		b.text = PersianText.reshaper(nav_title + (" 🔒" if civic_page_locked else ""))
		# Keep locked entries tappable so the player can learn how to unlock them.
		b.disabled = false
		b.custom_minimum_size = Vector2(0, 64 if compact_layout else 58)
		b.flat = false
		_apply_font(b, 17 if compact_layout else 18)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_style_button(b, true)
		if str(item.p) == "ranking":
			# Keep ranking visually consistent with the other navigation buttons.
			b.text = PersianText.reshaper("رتبه‌بندی شهرها")
			b.alignment = HORIZONTAL_ALIGNMENT_CENTER
			b.text_direction = Control.TEXT_DIRECTION_RTL
		if str(item.p) == "missions":
			b.alignment = HORIZONTAL_ALIGNMENT_CENTER
			b.text_direction = Control.TEXT_DIRECTION_RTL
			mission_navigation_button = b
			mission_navigation_title = nav_title
		navigation_buttons.append(b)
		b.connect("pressed", Callable(self, "_on_navigation_pressed").bind(item.p, b, nav_title))
		nav_item.add_child(b)
		nav.add_child(nav_item)
	var line = HSeparator.new()
	root.add_child(line)
	var scroll = ScrollContainer.new()
	game_scroll_container = scroll
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.clip_contents = true
	root.add_child(scroll)
	# Hide both scrollbars completely; scrolling remains available by touch/drag.
	var horizontal_bar = scroll.get_h_scroll_bar()
	var vertical_bar = scroll.get_v_scroll_bar()
	horizontal_bar.visible = false
	vertical_bar.visible = false
	horizontal_bar.modulate = Color(1, 1, 1, 0)
	vertical_bar.modulate = Color(1, 1, 1, 0)
	_create_bottom_navigation(root, compact_layout)
	horizontal_bar.custom_minimum_size = Vector2(0, 0)
	vertical_bar.custom_minimum_size = Vector2(0, 0)
	content = VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.custom_minimum_size = Vector2(0, 0)
	content.add_theme_constant_override("separation", 16 if compact_layout else 10)
	scroll.add_child(content)
	message_label = Label.new()
	message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	message_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	message_label.custom_minimum_size = Vector2(0, 76 if compact_layout else 58)
	var message_font = _apply_font(message_label, 27 if compact_layout else 23)
	if message_font != null:
		message_label.add_theme_constant_override("outline_size", 1)
		message_label.add_theme_color_override("font_outline_color", Color("#101827"))
	message_label.add_theme_color_override("font_color", Color("#ffffff"))
	message_label.modulate = Color("#ffffff")
	root.add_child(message_label)
	_build_ranking_button()
	_build_day_night_hud()
	_build_construction_capacity_button()

func _build_ranking_button():
	ranking_button = Button.new()
	ranking_button.name = "TopRankingButton"
	ranking_button.text = "🏆"
	ranking_button.tooltip_text = "رتبه‌بندی شهرها"
	ranking_button.custom_minimum_size = Vector2(66, 60)
	ranking_button.anchor_left = 0.0
	ranking_button.anchor_top = 0.0
	ranking_button.anchor_right = 0.0
	ranking_button.anchor_bottom = 0.0
	ranking_button.position = Vector2(206, 20)
	ranking_button.z_index = 15
	_apply_font(ranking_button, 27)
	_style_button(ranking_button, true)
	ranking_button.pressed.connect(func(): show_page("ranking"))
	add_child(ranking_button)

func _build_day_night_hud():
	day_night_hud = PanelContainer.new()
	day_night_hud.name = "DayNightHud"
	day_night_hud.anchor_left = 1.0
	day_night_hud.anchor_right = 1.0
	day_night_hud.anchor_top = 0.0
	day_night_hud.anchor_bottom = 0.0
	day_night_hud.offset_left = -166.0
	day_night_hud.offset_right = -14.0
	# The clock belongs in the upper-right corner; all floating action buttons stay on the left.
	day_night_hud.offset_top = 18.0
	day_night_hud.offset_bottom = 74.0
	day_night_hud.custom_minimum_size = Vector2(152, 56)
	day_night_hud.z_index = 15
	day_night_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var hud_style = StyleBoxFlat.new()
	hud_style.bg_color = Color("#172b3e")
	hud_style.border_color = Color("#52718b")
	hud_style.set_border_width_all(1)
	hud_style.set_corner_radius_all(15)
	hud_style.content_margin_left = 9
	hud_style.content_margin_right = 9
	hud_style.content_margin_top = 5
	hud_style.content_margin_bottom = 5
	day_night_hud.add_theme_stylebox_override("panel", hud_style)
	add_child(day_night_hud)

	var row = HBoxContainer.new()
	row.layout_direction = Control.LAYOUT_DIRECTION_LTR
	row.add_theme_constant_override("separation", 8)
	day_night_hud.add_child(row)

	day_night_icon_label = Label.new()
	day_night_icon_label.text = "☀️"
	day_night_icon_label.custom_minimum_size = Vector2(42, 42)
	day_night_icon_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	day_night_icon_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_apply_font(day_night_icon_label, 29)
	row.add_child(day_night_icon_label)

	var details = VBoxContainer.new()
	details.alignment = BoxContainer.ALIGNMENT_CENTER
	details.add_theme_constant_override("separation", 1)
	details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(details)

	day_night_day_label = Label.new()
	day_night_day_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	day_night_day_label.add_theme_color_override("font_color", Color("#f8fafc"))
	_apply_font(day_night_day_label, 14)
	details.add_child(day_night_day_label)

	day_night_timer_label = Label.new()
	day_night_timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	day_night_timer_label.add_theme_color_override("font_color", Color("#cbd5e1"))
	_apply_font(day_night_timer_label, 14)
	details.add_child(day_night_timer_label)

	_update_day_night_hud()


func _update_day_night_hud():
	if day_night_hud == null or not is_instance_valid(day_night_hud) or game == null:
		return
	var is_daytime = clock_cycle_seconds < 420.0
	var phase_remaining = max(0, int((420.0 if is_daytime else 600.0) - clock_cycle_seconds))
	if day_night_icon_label != null and is_instance_valid(day_night_icon_label):
		day_night_icon_label.text = "☀️" if is_daytime else "🌙"
	if day_night_day_label != null and is_instance_valid(day_night_day_label):
		day_night_day_label.text = PersianText.reshaper("روز %d" % int(game.state.get("day", 1)))
	if day_night_timer_label != null and is_instance_valid(day_night_timer_label):
		day_night_timer_label.text = _format_time_display(int(phase_remaining / 60), phase_remaining % 60)


func _get_available_construction_workers():
	if game == null:
		return 0
	# The 2/2 indicator represents free construction crews, not unemployed citizens.
	var active_projects = int(game.get_active_construction_count())
	return clampi(int(game.MAX_CONCURRENT_CONSTRUCTIONS) - active_projects, 0, int(game.MAX_CONCURRENT_CONSTRUCTIONS))


func _build_construction_capacity_button():
	construction_capacity_button = Button.new()
	construction_capacity_button.name = "ConstructionCapacityButton"
	construction_capacity_button.text = "👷  2/2"
	construction_capacity_button.custom_minimum_size = Vector2(100, 50)
	construction_capacity_button.anchor_left = 0.0
	construction_capacity_button.anchor_top = 0.0
	construction_capacity_button.anchor_right = 0.0
	construction_capacity_button.anchor_bottom = 0.0
	construction_capacity_button.position = Vector2(22, 116)
	construction_capacity_button.z_index = 15
	construction_capacity_button.layout_direction = Control.LAYOUT_DIRECTION_LTR
	construction_capacity_button.autowrap_mode = TextServer.AUTOWRAP_OFF
	construction_capacity_button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	construction_capacity_button.tooltip_text = "مشاهده پروژه‌های در حال ساخت و پیشنهاد ساخت"
	_apply_font(construction_capacity_button, 17)
	_style_button(construction_capacity_button, false)
	construction_capacity_button.pressed.connect(_open_construction_details)
	add_child(construction_capacity_button)
	_update_construction_capacity_button()


func _update_construction_capacity_button():
	if construction_capacity_button == null or not is_instance_valid(construction_capacity_button) or game == null:
		return
	var available = _get_available_construction_workers()
	var available_text = str(available).replace("0", "۰").replace("1", "۱").replace("2", "۲")
	# Show the free construction-worker count beside the worker icon.
	construction_capacity_button.text = "👷 %s/۲" % available_text
	construction_capacity_button.tooltip_text = "کارگر آزاد ساخت: %d از ۲؛ مشاهده پروژه‌ها و پیشنهاد ساخت" % available


func _open_construction_details():
	if construction_details_layer != null and is_instance_valid(construction_details_layer):
		construction_details_layer.queue_free()
	construction_details_layer = CanvasLayer.new()
	construction_details_layer.name = "ConstructionDetailsLayer"
	construction_details_layer.layer = 81
	add_child(construction_details_layer)
	var backdrop = ColorRect.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.015, 0.035, 0.065, 0.88)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	construction_details_layer.add_child(backdrop)
	var center = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var construction_safe = _get_safe_area_insets()
	center.offset_left = construction_safe.x + 14.0
	center.offset_right = -(construction_safe.z + 14.0)
	center.offset_top = construction_safe.y + 18.0
	center.offset_bottom = -(construction_safe.w + 18.0)
	backdrop.add_child(center)
	var card = PanelContainer.new()
	var construction_viewport = get_viewport_rect().size
	card.custom_minimum_size = Vector2(min(520.0, construction_viewport.x - construction_safe.x - construction_safe.z - 28.0), 0)
	card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var card_style = StyleBoxFlat.new()
	card_style.bg_color = Color("#14243a")
	card_style.border_color = Color("#f59e0b")
	card_style.set_border_width_all(2)
	card_style.set_corner_radius_all(20)
	card_style.content_margin_left = 16
	card_style.content_margin_right = 16
	card_style.content_margin_top = 16
	card_style.content_margin_bottom = 16
	card.add_theme_stylebox_override("panel", card_style)
	center.add_child(card)
	var layout = VBoxContainer.new()
	layout.add_theme_constant_override("separation", 10)
	card.add_child(layout)
	var header = HBoxContainer.new()
	layout.add_child(header)
	var title = Label.new()
	title.text = PersianText.reshaper("👷 مدیریت ساخت‌وساز")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_apply_font(title, 21)
	title.add_theme_color_override("font_color", Color("#fde68a"))
	header.add_child(title)
	var close_button = Button.new()
	close_button.text = "✕"
	close_button.custom_minimum_size = Vector2(42, 40)
	_apply_font(close_button, 21)
	_style_button(close_button, false)
	close_button.pressed.connect(_close_construction_details)
	header.add_child(close_button)
	var available = _get_available_construction_workers()
	var summary = Label.new()
	summary.text = PersianText.reshaper("ظرفیت آزاد ساخت‌وساز برای پروژه جدید: %d از ۲" % available)
	summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_apply_font(summary, 17)
	summary.add_theme_color_override("font_color", Color("#a7f3d0") if available > 0 else Color("#fca5a5"))
	layout.add_child(summary)
	var projects = game.get_construction_status()
	if projects.is_empty():
		var empty_label = Label.new()
		empty_label.text = PersianText.reshaper("در حال حاضر هیچ پروژه‌ای در دست ساخت نیست.")
		empty_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_apply_font(empty_label, 16)
		layout.add_child(empty_label)
	else:
		for index in range(projects.size()):
			var project = projects[index]
			var project_panel = PanelContainer.new()
			var project_style = StyleBoxFlat.new()
			project_style.bg_color = Color("#1e344b")
			project_style.border_color = Color("#64748b")
			project_style.set_border_width_all(1)
			project_style.set_corner_radius_all(12)
			project_style.content_margin_left = 12
			project_style.content_margin_right = 12
			project_style.content_margin_top = 10
			project_style.content_margin_bottom = 10
			project_panel.add_theme_stylebox_override("panel", project_style)
			layout.add_child(project_panel)
			var project_info = VBoxContainer.new()
			project_info.add_theme_constant_override("separation", 5)
			project_panel.add_child(project_info)
			var project_name = Label.new()
			project_name.text = PersianText.reshaper("پروژه %d: %s" % [index + 1, str(project.get("name", "ساختمان"))])
			project_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			_apply_font(project_name, 18)
			project_name.add_theme_color_override("font_color", Color("#f8fafc"))
			project_info.add_child(project_name)
			var location_label = Label.new()
			location_label.text = PersianText.reshaper("محل ساخت: %s" % str(project.get("district_name", "منطقه صنعتی خارج شهر")))
			location_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			_apply_font(location_label, 15)
			location_label.add_theme_color_override("font_color", Color("#cbd5e1"))
			project_info.add_child(location_label)
			var remaining = int(project.get("remaining", 0))
			var time_label = Label.new()
			time_label.text = PersianText.reshaper("زمان باقی‌مانده: ") + _format_time_display(int(remaining / 60), remaining % 60)
			time_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			_apply_font(time_label, 16)
			time_label.add_theme_color_override("font_color", Color("#fde68a"))
			project_info.add_child(time_label)
			var cost_label = Label.new()
			cost_label.text = PersianText.reshaper("هزینه پرداخت‌شده: %s سکه" % str(int(project.get("cost", 0))))
			cost_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			_apply_font(cost_label, 14)
			cost_label.add_theme_color_override("font_color", Color("#cbd5e1"))
			project_info.add_child(cost_label)
			project_panel.name = "ConstructionProject_%d" % index
			var speedup_cost = max(1, int(ceil(float(remaining) / 300.0)))
			var speedup_button = Button.new()
			speedup_button.name = "ConstructionSpeedUpButton_%d" % index
			speedup_button.text = PersianText.reshaper("تکمیل فوری پروژه — %d ZC" % speedup_cost)
			speedup_button.custom_minimum_size = Vector2(0, 48)
			speedup_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			speedup_button.icon = load("res://assets/zeka-coin.svg")
			_apply_font(speedup_button, 15)
			_style_button(speedup_button, false)
			speedup_button.pressed.connect(_complete_construction_from_worker_popup.bind(int(project.get("construction_index", index))))
			project_info.add_child(speedup_button)

	# Offer a practical next-build suggestion based on the city's weakest service.
	var recommendation = _get_construction_recommendation()
	if not recommendation.is_empty():
		var recommendation_panel = PanelContainer.new()
		var recommendation_style = StyleBoxFlat.new()
		recommendation_style.bg_color = Color("#203b43")
		recommendation_style.border_color = Color("#34d399")
		recommendation_style.set_border_width_all(1)
		recommendation_style.set_corner_radius_all(12)
		recommendation_style.content_margin_left = 12
		recommendation_style.content_margin_right = 12
		recommendation_style.content_margin_top = 10
		recommendation_style.content_margin_bottom = 10
		recommendation_panel.add_theme_stylebox_override("panel", recommendation_style)
		layout.add_child(recommendation_panel)
		var recommendation_content = VBoxContainer.new()
		recommendation_content.add_theme_constant_override("separation", 6)
		recommendation_panel.add_child(recommendation_content)
		var recommendation_title = Label.new()
		recommendation_title.text = PersianText.reshaper("💡 پیشنهاد برای ساخت بعدی")
		recommendation_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_apply_font(recommendation_title, 17)
		recommendation_title.add_theme_color_override("font_color", Color("#6ee7b7"))
		recommendation_content.add_child(recommendation_title)
		var recommendation_reason = Label.new()
		recommendation_reason.text = PersianText.reshaper(str(recommendation.get("reason", "")))
		recommendation_reason.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		recommendation_reason.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_apply_font(recommendation_reason, 15)
		recommendation_reason.add_theme_color_override("font_color", Color("#e2e8f0"))
		recommendation_content.add_child(recommendation_reason)
		var recommendation_button = Button.new()
		recommendation_button.text = PersianText.reshaper("مشاهده ساختمان پیشنهادی: %s" % str(recommendation.get("name", "ساختمان")))
		recommendation_button.custom_minimum_size = Vector2(0, 46)
		_apply_font(recommendation_button, 15)
		_style_button(recommendation_button, false)
		recommendation_button.pressed.connect(_open_recommended_construction.bind(str(recommendation.get("building_id", ""))))
		recommendation_content.add_child(recommendation_button)


func _get_construction_recommendation():
	if game == null:
		return {}
	var needs = game.state.get("needs", {})
	var candidates = [
		{"need":"food", "building_id":"grocery_store", "reason":"نیاز غذایی شهروندان پایین است؛ فروشگاه مواد غذایی می‌تواند کمک کند."},
		{"need":"water", "building_id":"water_tower", "reason":"تأمین آب شهر ضعیف است؛ ساخت برج آب را در اولویت بگذار."},
		{"need":"power", "building_id":"power_station", "reason":"وضعیت برق شهر نیاز به تقویت دارد؛ نیروگاه جدید بساز."},
		{"need":"health", "building_id":"clinic", "reason":"سلامت شهروندان نیاز به توجه دارد؛ یک درمانگاه بساز."},
		{"need":"education", "building_id":"school", "reason":"آموزش شهروندان ضعیف است؛ ساخت مدرسه را پیشنهاد می‌کنم."},
		{"need":"safety", "building_id":"police_station", "reason":"امنیت شهر پایین است؛ ساخت کلانتری می‌تواند کمک کند."},
		{"need":"leisure", "building_id":"small_park", "reason":"تفریح شهروندان کم است؛ یک پارک کوچک بساز."},
		{"need":"sanitation", "building_id":"waste_facility", "reason":"بهداشت محیط شهر نیاز به تقویت دارد؛ مرکز مدیریت پسماند بساز."}
	]
	var selected = {}
	var lowest_value = 101
	for candidate in candidates:
		var need_value = int(needs.get(str(candidate.get("need", "")), 100))
		if need_value < lowest_value:
			lowest_value = need_value
			selected = candidate
	if selected.is_empty() or lowest_value >= 75:
		selected = {"building_id":"small_park", "reason":"وضعیت خدمات شهر متعادل است؛ برای افزایش رضایت شهروندان، پارک کوچک گزینه خوبی برای پروژه بعدی است."}
	var building_id = str(selected.get("building_id", ""))
	var definition = game.get_building_definitions().get(building_id, {})
	if definition.is_empty():
		return {}
	return {"building_id":building_id, "name":str(definition.get("name", "ساختمان")), "reason":str(selected.get("reason", ""))}


func _open_recommended_construction(building_id):
	var definition = game.get_building_definitions().get(str(building_id), {})
	if definition.is_empty():
		_show_message("ساختمان پیشنهادی پیدا نشد.")
		return
	_close_construction_details()
	mission_target_building_id = str(building_id)
	selected_building_category = str(definition.get("category", ""))
	if selected_building_category == "خانه‌ها":
		selected_building_group = "مسکونی"
	elif selected_building_category == "انبارها":
		selected_building_group = "انبارها"
	elif selected_building_category in ["کشاورزی", "ماهیگیری", "معادن", "کارخانه‌ها", "کسب‌وکارها"]:
		selected_building_group = "اقتصادی"
	elif selected_building_category == "حمل‌ونقل":
		selected_building_group = "حمل‌ونقل"
	else:
		selected_building_group = "عمومی"
	show_page("buildings")
	_show_message("ساختمان پیشنهادی را برای بررسی باز کردم.")


func _complete_construction_from_worker_popup(construction_index):
	if game == null:
		return
	var result = game.speed_up_construction(int(construction_index))
	if bool(result.get("ok", false)):
		if audio_manager != null:
			audio_manager.play_sfx("construction")
		_update_construction_capacity_button()
		_open_construction_details()
	_show_message(str(result.get("message", "")))


func _close_construction_details():
	if construction_details_layer != null and is_instance_valid(construction_details_layer):
		construction_details_layer.queue_free()
	construction_details_layer = null


func _open_daily_reward_calendar():
	if daily_reward_layer != null and is_instance_valid(daily_reward_layer):
		daily_reward_layer.queue_free()
	daily_reward_layer = CanvasLayer.new()
	daily_reward_layer.name = "DailyRewardCalendarLayer"
	daily_reward_layer.layer = 80
	add_child(daily_reward_layer)

	var backdrop = ColorRect.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.025, 0.055, 0.085, 0.84)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	daily_reward_layer.add_child(backdrop)

	var center = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var reward_safe = _get_safe_area_insets()
	center.offset_left = reward_safe.x + 14.0
	center.offset_right = -(reward_safe.z + 14.0)
	center.offset_top = reward_safe.y + 14.0
	center.offset_bottom = -(reward_safe.w + 14.0)
	backdrop.add_child(center)

	var card = PanelContainer.new()
	var reward_viewport = get_viewport_rect().size
	card.custom_minimum_size = Vector2(min(520.0, reward_viewport.x - reward_safe.x - reward_safe.z - 28.0), 0)
	card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var card_style = StyleBoxFlat.new()
	card_style.bg_color = Color("#f8fafc")
	card_style.border_color = Color("#55c9a7")
	card_style.set_border_width_all(2)
	card_style.set_corner_radius_all(26)
	card_style.content_margin_left = 14
	card_style.content_margin_right = 14
	card_style.content_margin_top = 13
	card_style.content_margin_bottom = 14
	card.add_theme_stylebox_override("panel", card_style)
	center.add_child(card)

	var layout = VBoxContainer.new()
	var compact_reward_layout = reward_viewport.y < 560.0
	layout.add_theme_constant_override("separation", 5 if compact_reward_layout else 9)
	card.add_child(layout)

	var header = HBoxContainer.new()
	header.alignment = BoxContainer.ALIGNMENT_CENTER
	layout.add_child(header)
	var close_button = Button.new()
	close_button.text = "✕"
	close_button.custom_minimum_size = Vector2(38, 38)
	_apply_font(close_button, 19)
	close_button.add_theme_color_override("font_color", Color("#64748b"))
	var close_style = StyleBoxFlat.new()
	close_style.bg_color = Color("#e8eef5")
	close_style.set_corner_radius_all(19)
	for style_name in ["normal", "hover", "pressed"]:
		close_button.add_theme_stylebox_override(style_name, close_style)
	close_button.pressed.connect(_close_daily_reward_calendar)
	header.add_child(close_button)

	var gift_icon = Label.new()
	gift_icon.text = "🎁"
	gift_icon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_apply_font(gift_icon, 28 if compact_reward_layout else 38)
	gift_icon.add_theme_color_override("font_color", Color("#0f766e"))
	layout.add_child(gift_icon)

	var title = Label.new()
	title.text = PersianText.reshaper("هدیه روزانه")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_apply_font(title, 20 if compact_reward_layout else 24)
	title.add_theme_color_override("font_color", Color("#172b3e"))
	layout.add_child(title)

	var status = game.get_login_reward_status()
	var intro = Label.new()
	intro.text = PersianText.reshaper("هر روز وارد شو و جایزه‌ات رو بگیر!")
	intro.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_apply_font(intro, 12 if compact_reward_layout else 14)
	intro.add_theme_color_override("font_color", Color("#64748b"))
	layout.add_child(intro)

	var scroll = ScrollContainer.new()
	var reward_available_height = reward_viewport.y - reward_safe.y - reward_safe.w
	scroll.custom_minimum_size = Vector2(0, maxf(60.0, minf(330.0, reward_available_height - (340.0 if compact_reward_layout else 390.0))))
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	layout.add_child(scroll)

	var days_grid = GridContainer.new()
	days_grid.columns = 2 if reward_viewport.x - reward_safe.x - reward_safe.z < 560.0 else 4
	days_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	days_grid.add_theme_constant_override("h_separation", 7)
	days_grid.add_theme_constant_override("v_separation", 7)
	scroll.add_child(days_grid)

	var rewards = game.get_login_reward_calendar()
	var next_day = int(status.next_day)
	var streak = int(status.streak)
	for reward_data in rewards:
		var day = int(reward_data.day)
		var claimed = (day == 7) if streak == 7 and next_day == 1 else (day <= streak)
		var is_next = day == next_day
		var available_now = is_next and bool(status.can_claim)
		var tile = PanelContainer.new()
		tile.custom_minimum_size = Vector2(0, 116 if days_grid.columns == 2 else 108)
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var tile_style = StyleBoxFlat.new()
		tile_style.bg_color = Color("#e4f7ef") if claimed else (Color("#fff4d6") if available_now else Color("#edf2f8"))
		tile_style.border_color = Color("#20a879") if claimed else (Color("#e8ae38") if available_now or day == 7 else Color("#d5dee8"))
		tile_style.set_border_width_all(2 if available_now or day == 7 else 1)
		tile_style.set_corner_radius_all(13)
		tile_style.content_margin_left = 3
		tile_style.content_margin_right = 3
		tile_style.content_margin_top = 5
		tile_style.content_margin_bottom = 5
		tile.add_theme_stylebox_override("panel", tile_style)
		days_grid.add_child(tile)

		var tile_layout = VBoxContainer.new()
		tile_layout.alignment = BoxContainer.ALIGNMENT_CENTER
		tile_layout.add_theme_constant_override("separation", 2)
		tile.add_child(tile_layout)

		var day_caption = Label.new()
		day_caption.text = PersianText.reshaper("روز %d%s" % [day, " ⭐" if day == 7 else ""])
		day_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_apply_font(day_caption, 12)
		day_caption.add_theme_color_override("font_color", Color("#475569"))
		tile_layout.add_child(day_caption)

		var coin_icon = Label.new()
		coin_icon.text = "🪙"
		coin_icon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_apply_font(coin_icon, 20)
		tile_layout.add_child(coin_icon)

		var prize_label = Label.new()
		prize_label.text = PersianText.reshaper("%s سکه" % str(int(reward_data.coins)))
		prize_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		prize_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_apply_font(prize_label, 13)
		prize_label.add_theme_color_override("font_color", Color("#172b3e"))
		tile_layout.add_child(prize_label)

		var xp_label = Label.new()
		xp_label.text = PersianText.reshaper("+%d XP" % int(reward_data.xp))
		xp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_apply_font(xp_label, 10)
		xp_label.add_theme_color_override("font_color", Color("#64748b"))
		tile_layout.add_child(xp_label)

		var state_label = Label.new()
		if claimed:
			state_label.text = "✓ دریافت شد"
		elif available_now:
			state_label.text = "🎁 آماده"
		elif is_next:
			var remain = int(status.seconds_remaining)
			state_label.text = "%02d:%02d" % [int(remain / 3600), int((remain % 3600) / 60)]
		else:
			state_label.text = "🔒"
		state_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_apply_font(state_label, 10)
		state_label.add_theme_color_override("font_color", Color("#16845f") if claimed else Color("#8a641d") if available_now else Color("#94a3b8"))
		tile_layout.add_child(state_label)

	var footer = Label.new()
	footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	footer.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_apply_font(footer, 13)
	footer.add_theme_color_override("font_color", Color("#0f766e"))
	if bool(status.can_claim):
		footer.text = PersianText.reshaper("جایزه روز %d منتظرته!" % next_day)
	else:
		var remain_seconds = int(status.seconds_remaining)
		footer.text = PersianText.reshaper("تا جایزه بعدی: %d ساعت و %d دقیقه" % [int(remain_seconds / 3600), int((remain_seconds % 3600) / 60)])
	layout.add_child(footer)

	var claim_button = Button.new()
	claim_button.text = PersianText.reshaper("🎁  دریافت جایزه روز %d" % next_day if bool(status.can_claim) else "⏳  منتظر جایزه بعدی")
	claim_button.custom_minimum_size = Vector2(0, 48 if compact_reward_layout else 54)
	_apply_font(claim_button, 16 if compact_reward_layout else 18)
	var claim_style = StyleBoxFlat.new()
	claim_style.bg_color = Color("#20b66f")
	claim_style.border_color = Color("#138653")
	claim_style.set_border_width_all(1)
	claim_style.set_corner_radius_all(27)
	claim_style.content_margin_left = 12
	claim_style.content_margin_right = 12
	for style_name in ["normal", "hover", "pressed", "disabled"]:
		claim_button.add_theme_stylebox_override(style_name, claim_style)
	claim_button.add_theme_color_override("font_color", Color("#ffffff"))
	claim_button.add_theme_color_override("font_disabled_color", Color("#e2e8f0"))
	claim_button.disabled = not bool(status.can_claim)
	claim_button.pressed.connect(claim_login_reward)
	layout.add_child(claim_button)

	var hint = Label.new()
	hint.text = PersianText.reshaper("با از دست دادن مهلت ۲۴ ساعته، زنجیره از روز اول شروع می‌شود.")
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_apply_font(hint, 9 if compact_reward_layout else 10)
	hint.add_theme_color_override("font_color", Color("#94a3b8"))
	layout.add_child(hint)

func _close_daily_reward_calendar():
	if daily_reward_layer != null and is_instance_valid(daily_reward_layer):
		daily_reward_layer.queue_free()
	daily_reward_layer = null

func toggle_storage_production():
	storage_production_expanded = not storage_production_expanded
	show_page("storage")

func _get_daily_production_totals():
	var totals = {}
	var definitions = game.get_building_definitions()
	var resources = game.get_resource_definitions()
	var available_inputs = game.state.get("resources", {}).duplicate(true)
	for building_index in range(game.state.get("buildings", []).size()):
		var building = game.state.buildings[building_index]
		if int(building.get("rented_to", 0)) > 0:
			continue
		var building_id = str(building.get("id", ""))
		var data = definitions.get(building_id, {})
		var output_id = str(data.get("output", ""))
		if output_id.is_empty() or not resources.has(output_id):
			continue
		var workers = int(game._workers_for_building(building_index))
		var required_workers = int(data.get("jobs", 0))
		if workers <= 0:
			continue
		var amount = int(data.get("amount", 0))
		if required_workers > 0:
			amount = max(1, int(floor(float(amount) * float(workers) / float(required_workers))))
		var input_id = str(data.get("input", ""))
		var input_amount = int(data.get("input_amount", 0))
		if not input_id.is_empty():
			if required_workers > 0:
				input_amount = max(1, int(ceil(float(input_amount) * float(workers) / float(required_workers))))
			if int(available_inputs.get(input_id, 0)) < input_amount:
				continue
			available_inputs[input_id] = int(available_inputs.get(input_id, 0)) - input_amount
		if building_id == "woodcutter":
			amount = min(amount, int(game.state.get("forest_trees", 0)))
		if amount <= 0:
			continue
		totals[output_id] = int(totals.get(output_id, 0)) + amount
		available_inputs[output_id] = int(available_inputs.get(output_id, 0)) + amount
	return totals

func _update_mission_reward_badge():
	if game == null:
		return
	var ready_count = 0

	# The badge mirrors the page: only the first unclaimed daily mission is visible.
	for daily_mission in game.get_daily_missions():
		if bool(daily_mission.get("claimed", false)):
			continue
		if int(daily_mission.get("progress", 0)) >= int(daily_mission.get("goal", 1)):
			ready_count += 1
		break

	# Count only the first currently visible mission in each track.
	# Locked future missions never contribute to the badge, even if progress
	# data exists for them in an older or migrated save.
	var seen_main = false
	var seen_side = false
	var seen_legacy = false
	for mission in game.get_missions():
		if bool(mission.get("claimed", false)):
			continue
		var definition = {}
		for item in game.MISSION_DEFINITIONS:
			if str(item.id) == str(mission.get("id", "")):
				definition = item
				break
		if definition.is_empty():
			continue
		var is_completed = bool(mission.get("completed", false))
		var is_legacy = bool(definition.get("legacy", false))
		if is_legacy:
			if seen_legacy or not is_completed:
				continue
			seen_legacy = true
			ready_count += 1
			continue
		if not bool(mission.get("unlocked", false)):
			continue
		var mission_type = str(definition.get("type", "main"))
		if mission_type == "side":
			if seen_side:
				continue
			seen_side = true
		elif not seen_main:
			seen_main = true
		else:
			continue
		if is_completed:
			ready_count += 1

	if mission_navigation_button != null and is_instance_valid(mission_navigation_button):
		mission_navigation_button.text = PersianText.reshaper(mission_navigation_title)

	if mission_badge_panel != null and is_instance_valid(mission_badge_panel):
		mission_badge_panel.visible = ready_count > 0
		var badge_text = mission_badge_panel.get_node_or_null("MissionRewardNotificationCount")
		if badge_text != null:
			badge_text.text = str(ready_count) if ready_count <= 99 else "99+"

func _on_settings_menu_action(action_name: String) -> void:
	match action_name:
		"open_help":
			_close_game_menu()
			_open_help()
		"confirm_restart_from_menu":
			confirm_restart_from_menu()
		_:
			_close_game_menu()
			if has_method(action_name):
				call(action_name)
			else:
				push_warning("Unknown settings menu action: " + action_name)

func _create_menu_action(title, callback):
	var button = Button.new()
	button.text = _display_text(title)
	var phone_layout = get_viewport_rect().size.x < 900
	# Keep menu actions compact while never exceeding the actual safe viewport.
	var safe = _get_safe_area_insets()
	var action_width = min(320.0 if phone_layout else 360.0, get_viewport_rect().size.x - safe.x - safe.z - (72.0 if phone_layout else 96.0))
	button.custom_minimum_size = Vector2(max(0.0, action_width), 62 if phone_layout else 54)
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.text_direction = Control.TEXT_DIRECTION_RTL if LanguageManager.is_rtl(ui_language) else Control.TEXT_DIRECTION_LTR
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_apply_font(button, 19 if phone_layout else 17)
	_style_button(button, false)
	button.connect("pressed", Callable(self, callback))
	if audio_manager != null:
		button.connect("pressed", Callable(audio_manager, "play_sfx").bind("click"))
	menu_panel.add_child(button)
	return button

func _toggle_game_menu():
	if menu_panel == null or menu_overlay == null or not is_instance_valid(menu_overlay):
		return
	if exit_overlay != null and is_instance_valid(exit_overlay):
		exit_overlay.visible = false
	var should_open = not menu_overlay.visible
	menu_overlay.visible = should_open
	game_paused = should_open
	# Settings pages hide the menu contents while leaving the menu overlay closed.
	# Restore the contents whenever the player opens the menu again.
	menu_panel.visible = should_open

func _close_game_menu():
	if menu_overlay != null and is_instance_valid(menu_overlay):
		menu_overlay.visible = false
	game_paused = false
	if restart_confirm_panel != null and is_instance_valid(restart_confirm_panel):
		restart_confirm_panel.get_parent().visible = false
	if menu_card != null and is_instance_valid(menu_card):
		menu_card.visible = true

func _handle_device_back():
	# Android may report one physical press through both KEY_BACK and the
	# window notification. Ignore only duplicate events.
	var now_ticks = Time.get_ticks_msec()
	if last_device_back_ticks > 0 and now_ticks - last_device_back_ticks < 220:
		return
	last_device_back_ticks = now_ticks

	# On the My City home screen, Back always opens the exit confirmation.
	if current_page == "home":
		device_back_press_count = 0
		device_back_window_start_ticks = now_ticks
		if exit_overlay != null and is_instance_valid(exit_overlay) and exit_overlay.visible:
			exit_overlay.visible = false
		else:
			_show_exit_confirmation()
		return

	# Existing modal/overlay navigation takes priority over page navigation.
	if exit_overlay != null and is_instance_valid(exit_overlay) and exit_overlay.visible:
		exit_overlay.visible = false
		return
	if help_overlay != null and is_instance_valid(help_overlay) and help_overlay.visible:
		_close_help()
		return
	if restart_confirm_panel != null and is_instance_valid(restart_confirm_panel) and restart_confirm_panel.get_parent().visible:
		_cancel_restart()
		return
	if menu_overlay != null and is_instance_valid(menu_overlay) and menu_overlay.visible:
		_close_game_menu()
		return

	# On every other page, five consecutive Back presses return to My City.
	# A normal touch/click resets this count in _input().
	if now_ticks - device_back_window_start_ticks > 5000:
		device_back_window_start_ticks = now_ticks
		device_back_press_count = 0
	device_back_press_count += 1
	if device_back_press_count >= 5:
		device_back_press_count = 0
		device_back_window_start_ticks = now_ticks
		page_navigation_history.clear()
		_show_page_without_history("home")
	else:
		_show_message("برای بازگشت به شهر من، ۵ بار پشت سر هم دکمه بازگشت گوشی را بزن.")

func _show_page_without_history(page):
	suppress_page_history = true
	show_page(page)
	suppress_page_history = false

func _build_exit_confirmation(parent_layer):
	exit_overlay = ColorRect.new()
	exit_overlay.name = "ExitGameConfirmation"
	exit_overlay.color = Color(0.015, 0.035, 0.065, 0.86)
	exit_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	exit_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	exit_overlay.visible = false
	exit_overlay.z_index = 20
	parent_layer.add_child(exit_overlay)
	var center = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var exit_safe = _get_safe_area_insets()
	center.offset_left = exit_safe.x + 16.0
	center.offset_right = -(exit_safe.z + 16.0)
	center.offset_top = exit_safe.y + 16.0
	center.offset_bottom = -(exit_safe.w + 16.0)
	exit_overlay.add_child(center)
	var card = PanelContainer.new()
	var exit_viewport = get_viewport_rect().size
	card.custom_minimum_size = Vector2(min(420.0, exit_viewport.x - exit_safe.x - exit_safe.z - 32.0), 0)
	var style = StyleBoxFlat.new()
	style.bg_color = Color("#14243a")
	style.border_color = Color("#f59e0b")
	style.set_border_width_all(2)
	style.set_corner_radius_all(22)
	style.content_margin_left = 20
	style.content_margin_right = 20
	style.content_margin_top = 22
	style.content_margin_bottom = 22
	card.add_theme_stylebox_override("panel", style)
	center.add_child(card)
	var layout = VBoxContainer.new()
	layout.add_theme_constant_override("separation", 14)
	card.add_child(layout)
	var title = Label.new()
	title.text = PersianText.reshaper("خروج از بازی؟")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_apply_font(title, 23)
	title.add_theme_color_override("font_color", Color("#f8fafc"))
	layout.add_child(title)
	var description = Label.new()
	description.text = PersianText.reshaper("می‌خواهی از مینی زکا سیتی خارج شوی؟ پیشرفتت ذخیره می‌شود.")
	description.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_apply_font(description, 16)
	description.add_theme_color_override("font_color", Color("#cbd5e1"))
	layout.add_child(description)
	var continue_button = Button.new()
	continue_button.text = PersianText.reshaper("ادامه بازی")
	continue_button.custom_minimum_size = Vector2(0, 60)
	continue_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_apply_font(continue_button, 19)
	_style_button(continue_button, true)
	continue_button.pressed.connect(_cancel_exit_game)
	layout.add_child(continue_button)
	var exit_button = Button.new()
	exit_button.text = PersianText.reshaper("خروج از بازی")
	exit_button.custom_minimum_size = Vector2(0, 60)
	exit_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_apply_font(exit_button, 19)
	_style_button(exit_button, false)
	exit_button.pressed.connect(_confirm_exit_game)
	layout.add_child(exit_button)

func _show_exit_confirmation():
	if exit_overlay != null and is_instance_valid(exit_overlay):
		exit_overlay.visible = true

func _cancel_exit_game():
	if exit_overlay != null and is_instance_valid(exit_overlay):
		exit_overlay.visible = false

func _confirm_exit_game():
	if game != null:
		game.state["clock_last_unix"] = Time.get_unix_time_from_system()
		game.state["clock_cycle_seconds"] = int(clock_cycle_seconds)
		game.save_game()
	get_tree().quit()

func confirm_restart_from_menu() -> void:
	if restart_confirm_panel == null or not is_instance_valid(restart_confirm_panel):
		push_error("Restart confirmation panel is not initialized")
		return
	# Show the standalone confirmation card above the menu backdrop.
	if menu_overlay != null:
		menu_overlay.visible = true
	if menu_card != null:
		menu_card.visible = false
	var restart_center = restart_confirm_panel.get_parent()
	if restart_center != null:
		restart_center.visible = true
	game_paused = true
	restart_confirm_panel.queue_sort()

func _cancel_restart():
	if restart_confirm_panel != null and is_instance_valid(restart_confirm_panel):
		restart_confirm_panel.get_parent().visible = false
	if menu_card != null and is_instance_valid(menu_card):
		menu_card.visible = true
	game_paused = true

func return_home_from_menu():
	game_paused = false
	if menu_panel != null:
		menu_panel.visible = false
	show_page("home")

func _restart_city():
	# Reset the game exactly like a first launch: create a blank city state,
	# persist it so an interrupted setup is shown again on the next launch,
	# then require the player to choose a name before entering the city.
	_close_game_menu()
	game_paused = false
	clock_cycle_seconds = 0.0
	clock_save_accumulator = 0.0
	construction_check_accumulator = 0.0
	# Charge the shared Zeka Coin balance for achievement rewards earned in this city.
	# The achievement and claim records are intentionally reset with the new city.
	var achievement_coins_earned = 0
	var claimed_achievement_rewards = game.state.get("achievement_zeka_coin_rewards_claimed", {})
	if typeof(claimed_achievement_rewards) == TYPE_DICTIONARY:
		for achievement in game.ACHIEVEMENT_DEFINITIONS:
			var achievement_id = str(achievement.get("id", ""))
			if bool(claimed_achievement_rewards.get(achievement_id, false)):
				achievement_coins_earned += max(0, int(achievement.get("zeka_coin_reward", 0)))
	var remaining_zeka_coins = max(0, game.get_zeka_coins() - achievement_coins_earned)
	game.new_game()
	game.state["zeka_coins"] = remaining_zeka_coins
	game.state["clock_last_unix"] = Time.get_unix_time_from_system()
	game.state["clock_cycle_seconds"] = 0
	game.save_game()
	_open_city_name_setup(true)

func _update_progress_hud():
	if game == null or level_status_label == null or xp_progress_bar == null:
		return
	var level = max(1, int(game.state.get("level", 1)))
	var xp = max(0, int(game.state.get("xp", 0)))
	var required = max(1, int(game.get_xp_required_for_next_level()))
	var percent = clamp(float(xp) * 100.0 / float(required), 0.0, 100.0)
	var district_count = int(game.state.get("districts", []).size())
	var geographic_rank = _get_geographic_rank_name(district_count)
	level_status_label.text = PersianText.reshaper("سطح شهر %d  |  %s" % [level, geographic_rank])
	xp_progress_label.text = PersianText.reshaper("تجربه شهر: %d٪" % int(round(percent)))
	xp_progress_bar.max_value = required
	xp_progress_bar.value = min(xp, required)
	level_status_bar.value = 100

func _get_geographic_rank_name(district_count):
	if game != null:
		return str(game.get_geographic_rank_for_district_count(district_count).get("name", "آبادی کوچک"))
	return "آبادی کوچک"

func _load_ui_font():
	# Godot 4 uses FontFile itself as the font resource; the old DynamicFont
	# wrapper and its font_path/font_data/size properties no longer exist.
	ui_font = load("res://assets/fonts/Vazirmatn.ttf") as Font
	if ui_font == null:
		push_error("Could not load Vazirmatn font from res://assets/fonts/Vazirmatn.ttf")

func _apply_font(control, size=18):
	if ui_font == null:
		return null
	control.add_theme_font_override("font", ui_font)
	control.add_theme_font_size_override("font_size", int(size) + (5 if get_viewport_rect().size.x < 900 else 4))
	control.add_theme_constant_override("outline_size", 0)
	return ui_font

func _button_style(bg_color, border_color):
	return MainUITheme.button_style(bg_color, border_color)

func _style_button(button, navigation=false):
	MainUITheme.style_button(button, navigation)

func _clear_content():
	construction_time_labels.clear()
	# Detach old controls immediately before queueing them for deletion. This
	# prevents stale, queued nodes from shadowing same-named controls on a page
	# rebuilt in the same frame.
	for child in content.get_children():
		content.remove_child(child)
		child.queue_free()

func _tr(text) -> String:
	return LanguageManager.translate(str(text), ui_language)

func _display_text(text) -> String:
	var localized = _tr(str(text))
	return PersianText.reshaper(localized) if LanguageManager.is_rtl(ui_language) else localized

func set_language(language):
	var selected_language = str(language)
	if selected_language not in LanguageManager.LANGUAGES:
		return
	ui_language = selected_language
	LanguageManager.active_language = ui_language
	if game != null:
		game.state["ui_language"] = ui_language
		game.save_game()
	layout_direction = Control.LAYOUT_DIRECTION_RTL if LanguageManager.is_rtl(ui_language) else Control.LAYOUT_DIRECTION_LTR
	show_page(current_page)
	_show_message("زبان به‌روزرسانی شد.")

func _add_label(text, size=18):
	var label = Label.new()
	label.text = _display_text(text)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if LanguageManager.is_rtl(ui_language) else HORIZONTAL_ALIGNMENT_LEFT
	_apply_font(label, size)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# Let wrapped Persian text determine its own height instead of clipping to a fixed row.
	label.custom_minimum_size = Vector2.ZERO
	label.add_theme_color_override("font_color", Color("#f8fafc"))
	label.add_theme_color_override("font_color_shadow", Color("#0b1220"))
	label.modulate = Color("#ffffff")
	var target = active_section_container if active_section_container != null else content
	target.add_child(label)
	return label

func _add_category_icon_button(icon_text: String, label_text: String, button_target, callback: String, args=[]):
	var row = HBoxContainer.new()
	row.name = "CategoryAction_" + str(label_text).replace(" ", "_")
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.custom_minimum_size.y = 62
	row.add_theme_constant_override("separation", 10)
	row.layout_direction = Control.LAYOUT_DIRECTION_RTL
	var icon_label = Label.new()
	icon_label.text = icon_text
	icon_label.custom_minimum_size = Vector2(52, 58)
	icon_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	icon_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	icon_label.add_theme_font_size_override("font_size", 34)
	icon_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(icon_label)
	var button = Button.new()
	button.text = _display_text(label_text)
	button.custom_minimum_size = Vector2(0, 58)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.text_direction = Control.TEXT_DIRECTION_RTL
	_apply_font(button, 19 if get_viewport_rect().size.x < 900.0 else 17)
	_style_button(button, false)
	if audio_manager != null and button_target != audio_manager:
		button.pressed.connect(Callable(audio_manager, "play_sfx").bind("click"))
	button.pressed.connect(Callable(button_target, callback).bindv(args))
	row.add_child(button)
	var parent = active_section_container if active_section_container != null else content
	parent.add_child(row)
	return button

func _add_button(text, button_target, callback, args=[]):
	var button = Button.new()
	button.text = _display_text(text)
	var viewport_width = get_viewport_rect().size.x
	var compact = viewport_width < 900.0
	var base_height = 58.0 if compact else 50.0
	var estimated_line_width = maxf(140.0, viewport_width - (52.0 if compact else 80.0))
	var characters_per_line = maxf(18.0, estimated_line_width / (13.0 if compact else 11.0))
	var estimated_lines = maxi(1, int(ceil(float(str(text).length()) / characters_per_line)))
	button.custom_minimum_size = Vector2(0, maxf(base_height, float(estimated_lines * 30 + 20)))
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.text_direction = Control.TEXT_DIRECTION_RTL
	_apply_font(button, 19 if compact else 17)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_button(button, false)
	if audio_manager != null and button_target != audio_manager:
		button.connect("pressed", Callable(audio_manager, "play_sfx").bind("click"))
	button.connect("pressed", Callable(button_target, callback).bindv(args))
	var parent = active_section_container if active_section_container != null else content
	parent.add_child(button)
	return button

func _toggle_commerce_section(section_id):
	var key = str(section_id)
	var was_expanded = bool(commerce_section_expanded.get(key, false))
	for existing_key in commerce_section_expanded.keys():
		commerce_section_expanded[existing_key] = false
	commerce_section_expanded[key] = not was_expanded
	show_page("commerce")

func _show_message(text):
	message_label.text = _display_text(text)
	var report_text = str(text).strip_edges()
	# Lock explanations are contextual feedback shown under/near the locked control, not city reports.
	if report_text.begins_with("🔒") or report_text in ["برای ساخت این ساختمان جمعیت کافی نیست.", "به ساختمان موردنیاز این مأموریت رفتی."]:
		return
	if game != null and report_text != "" and game.has_method("add_report_event"):
		game.add_report_event(report_text, false)

func review_report_event(event_id):
	if game.review_report_event(event_id):
		show_page("report")
	else:
		_show_message("این گزارش قبلاً بررسی شده یا وجود ندارد.")

func _show_welcome_mission_hint():
	# Show the onboarding hint until the first tutorial mission is completed.
	for mission in game.get_missions():
		if str(mission.get("id", "")) == "buy_land_tutorial" and bool(mission.get("completed", false)):
			return

	var compact = get_viewport_rect().size.x < 900.0
	var panel = PanelContainer.new()
	panel.name = "WelcomeMissionHint"
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var panel_style = StyleBoxFlat.new()
	panel_style.bg_color = Color("#1e344b")
	panel_style.border_color = Color("#60a5fa")
	panel_style.set_border_width_all(1)
	panel_style.set_corner_radius_all(14)
	panel_style.content_margin_left = 14 if compact else 18
	panel_style.content_margin_right = 14 if compact else 18
	panel_style.content_margin_top = 12
	panel_style.content_margin_bottom = 12
	panel.add_theme_stylebox_override("panel", panel_style)
	content.add_child(panel)

	var layout = VBoxContainer.new()
	layout.add_theme_constant_override("separation", 9)
	panel.add_child(layout)

	var heading_row = HBoxContainer.new()
	heading_row.alignment = BoxContainer.ALIGNMENT_CENTER
	heading_row.add_theme_constant_override("separation", 8)
	layout.add_child(heading_row)

	var welcome_icon = Label.new()
	welcome_icon.text = "👋"
	_apply_font(welcome_icon, 23 if compact else 21)
	welcome_icon.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	heading_row.add_child(welcome_icon)

	var heading_label = Label.new()
	heading_label.text = PersianText.reshaper("شروع ماجراجویی در شهر")
	heading_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_apply_font(heading_label, 19 if compact else 18)
	heading_label.add_theme_color_override("font_color", Color("#bfdbfe"))
	heading_row.add_child(heading_label)

	var welcome_text = "به شهر خودت خوش اومدی! برای شروع، مأموریت‌ها رو ببین و اولین زمینت رو بخر."
	var welcome = Label.new()
	welcome.text = PersianText.reshaper(welcome_text)
	welcome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	welcome.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	welcome.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	welcome.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	welcome.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var text_length = welcome_text.length()
	var welcome_font_size = 18 if text_length < 90 else (16 if text_length < 180 else 14)
	_apply_font(welcome, welcome_font_size if compact else welcome_font_size - 1)
	welcome.add_theme_color_override("font_color", Color("#f1f5f9"))

	# The text takes only the space it needs. It becomes internally scrollable
	# only when its wrapped height exceeds this limit; the rest of the page stays still.
	var text_scroll = ScrollContainer.new()
	text_scroll.name = "WelcomeTextScroll"
	text_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	text_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	text_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_scroll.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	# ScrollContainer has no custom_maximum_size property in Godot 4.
	# Keep a bounded viewport; long text scrolls inside it instead of stretching the card.
	text_scroll.custom_minimum_size = Vector2(0, 116 if compact else 132)
	text_scroll.clip_contents = true
	text_scroll.add_child(welcome)
	layout.add_child(text_scroll)

	var go_button = Button.new()
	go_button.text = PersianText.reshaper("رفتن به مأموریت‌ها  ←")
	go_button.custom_minimum_size = Vector2(0, 50 if compact else 46)
	go_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_apply_font(go_button, 18 if compact else 17)
	_style_button(go_button, false)
	go_button.connect("pressed", Callable(self, "_open_missions_from_welcome"))
	layout.add_child(go_button)


func open_audio_settings():
	MainAudioSettingsController.open_audio_settings(self)

func open_game_settings():
	MainAudioSettingsController.open_game_settings(self)

func _apply_screen_orientation(mode):
	MainAudioSettingsController.apply_screen_orientation(self, mode)

func set_screen_orientation(mode):
	MainAudioSettingsController.set_screen_orientation(self, mode)

func toggle_music_enabled():
	MainAudioSettingsController.toggle_music_enabled(self)

func toggle_effects_enabled():
	MainAudioSettingsController.toggle_effects_enabled(self)

func toggle_environment_enabled():
	MainAudioSettingsController.toggle_environment_enabled(self)

func set_environment_mode(mode):
	MainAudioSettingsController.set_environment_mode(self, mode)

func preview_city_sound(kind):
	MainAudioSettingsController.preview_city_sound(self, kind)

func _add_audio_slider(kind):
	MainAudioSettingsController.add_audio_slider(self, kind)

func _on_music_volume_changed(value):
	MainAudioSettingsController.on_music_volume_changed(self, value)

func _on_effects_volume_changed(value):
	MainAudioSettingsController.on_effects_volume_changed(self, value)

func _on_environment_volume_changed(value):
	MainAudioSettingsController.on_environment_volume_changed(self, value)

func _open_help():
	game_paused = true
	if help_overlay == null or not is_instance_valid(help_overlay) or game_scroll_container == null or not is_instance_valid(game_scroll_container):
		return
	help_previous_page = current_page if current_page != "help" else "home"
	var old_parent = game_scroll_container.get_parent()
	if old_parent != null:
		help_scroll_original_index = old_parent.get_children().find(game_scroll_container)
		old_parent.remove_child(game_scroll_container)
	if game_scroll_container.get_parent() == null:
		help_body.add_child(game_scroll_container)
	game_scroll_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	menu_overlay.visible = false
	menu_panel.visible = false
	help_overlay.visible = true
	show_page("help")
	if game_scroll_container != null and is_instance_valid(game_scroll_container):
		game_scroll_container.scroll_vertical = 0

func _close_help():
	game_paused = false
	if help_overlay != null and is_instance_valid(help_overlay):
		help_overlay.visible = false
	if game_scroll_container != null and is_instance_valid(game_scroll_container):
		var old_parent = game_scroll_container.get_parent()
		if old_parent != null:
			old_parent.remove_child(game_scroll_container)
		if main_layout != null and is_instance_valid(main_layout):
			main_layout.add_child(game_scroll_container)
			main_layout.move_child(game_scroll_container, clamp(help_scroll_original_index, 0, main_layout.get_child_count() - 1))
	_show_page_without_history(help_previous_page)

func _open_help_target(target_page):
	_close_help()
	show_page(str(target_page))

func _toggle_help_mode():
	help_mode = "full" if help_mode == "quick" else "quick"
	show_page("help")
	if game_scroll_container != null and is_instance_valid(game_scroll_container):
		game_scroll_container.scroll_vertical = 0

func _add_quick_help_section(step, is_completed):
	var panel = PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var style = StyleBoxFlat.new()
	style.bg_color = Color("#183047") if not is_completed else Color("#17372f")
	style.border_color = Color("#38bdf8") if not is_completed else Color("#34d399")
	style.set_border_width_all(1)
	style.set_corner_radius_all(10)
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 9
	style.content_margin_bottom = 9
	panel.add_theme_stylebox_override("panel", style)
	content.add_child(panel)
	var body = VBoxContainer.new()
	body.add_theme_constant_override("separation", 6)
	panel.add_child(body)
	var heading = Label.new()
	heading.text = PersianText.reshaper(str(step.title) + ("  ✓" if is_completed else ""))
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_apply_font(heading, 18)
	heading.add_theme_color_override("font_color", Color("#6ee7b7") if is_completed else Color("#fbbf24"))
	body.add_child(heading)
	var details = Label.new()
	details.text = PersianText.reshaper(str(step.description))
	details.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_apply_font(details, 15)
	details.add_theme_color_override("font_color", Color("#e2e8f0"))
	body.add_child(details)
	var actions = HBoxContainer.new()
	actions.add_theme_constant_override("separation", 7)
	body.add_child(actions)
	var go = Button.new()
	go.text = PersianText.reshaper("رفتن به بخش مربوط  ←")
	go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	go.custom_minimum_size = Vector2(0, 44)
	_apply_font(go, 15)
	_style_button(go, false)
	go.pressed.connect(_open_help_target.bind(str(step.page)))
	actions.add_child(go)
	var done = Button.new()
	done.text = PersianText.reshaper("✓ انجام شد" if is_completed else "مطالعه شد")
	done.custom_minimum_size = Vector2(112, 44)
	_apply_font(done, 14)
	_style_button(done, is_completed)
	done.pressed.connect(_mark_quick_help_step.bind(str(step.id)))
	actions.add_child(done)

func _mark_quick_help_step(step_id):
	var completed = game.state.get("help_quick_completed", {})
	if typeof(completed) != TYPE_DICTIONARY:
		completed = {}
	completed[str(step_id)] = true
	game.state["help_quick_completed"] = completed
	game.save_game()
	show_page("help")

func _add_help_section(title, description, target_page=""):
	HelpPageBuilder.add_section(self, title, description, target_page)

func _open_missions_from_welcome():
	show_page("missions")
	if game_scroll_container != null and is_instance_valid(game_scroll_container):
		game_scroll_container.scroll_vertical = 0

func _add_progress_missions_tabs(active_page):
	var tabs = HBoxContainer.new()
	tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tabs.add_theme_constant_override("separation", 6)
	content.add_child(tabs)
	var tab_data = [
		{"id":"achievements","title":"🏅 دستاوردها"},
		{"id":"missions","title":"🎯 مأموریت‌ها"},
		{"id":"progress","title":"📈 پیشرفت شهر"}
	]
	for tab in tab_data:
		var selected = str(active_page) == str(tab.id)
		var tab_button = Button.new()
		tab_button.text = PersianText.reshaper(str(tab.title))
		tab_button.custom_minimum_size = Vector2(0, 48 if get_viewport_rect().size.x < 900 else 44)
		tab_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_apply_font(tab_button, 15 if get_viewport_rect().size.x < 500 else 16)
		_style_progress_missions_tab(tab_button, selected)
		tab_button.disabled = selected
		tab_button.pressed.connect(Callable(self, "show_page").bind(str(tab.id)))
		tabs.add_child(tab_button)

func _style_progress_missions_tab(button, selected):
	var normal_color = Color("#2563eb") if selected else Color("#263445")
	var hover_color = Color("#1d4ed8") if selected else Color("#34465c")
	var pressed_color = Color("#1e40af") if selected else Color("#1e293b")
	var border_color = Color("#93c5fd") if selected else Color("#526579")
	var normal_style = MainUITheme.button_style(normal_color, border_color)
	var hover_style = MainUITheme.button_style(hover_color, border_color)
	var pressed_style = MainUITheme.button_style(pressed_color, border_color)
	button.flat = false
	button.focus_mode = Control.FOCUS_NONE
	button.action_mode = BaseButton.ACTION_MODE_BUTTON_RELEASE
	button.add_theme_stylebox_override("normal", normal_style)
	button.add_theme_stylebox_override("hover", hover_style)
	button.add_theme_stylebox_override("focus", hover_style)
	button.add_theme_stylebox_override("pressed", pressed_style)
	button.add_theme_stylebox_override("disabled", normal_style)
	for color_name in ["font_color", "font_color_hover", "font_color_focus", "font_color_pressed", "font_color_disabled"]:
		button.add_theme_color_override(color_name, Color("#ffffff"))

func _on_navigation_pressed(page, button, title):
	# The Society section now owns aggregate private-economy and citizen-life views.
	# Legacy destinations are redirected so individual citizen/business lists stay out of navigation.
	if page in ["citizens", "private_economy"]:
		page = "society"
	var civic_page_locked = page == "municipality" and not game.has_municipal_hall()
	button.text = PersianText.reshaper(str(title) + (" 🔒" if civic_page_locked else ""))
	if civic_page_locked:
		_show_message("برای باز شدن این بخش، ابتدا ساختمان شهرداری را بساز و ساخت آن را کامل کن.")
		return
	show_page(page)

func _set_report_filter(category):
	report_filter_category = str(category)
	show_page("report")

func show_page(page):
	# Keep every trading destination inside one unified market screen.
	if page in ["imports", "market"]:
		page = "commerce"
	# The first visit to Missions unlocks the in-city tutorial next step.
	if page == "missions" and not bool(game.state.get("tutorial_missions_intro_seen", false)):
		game.state["tutorial_missions_intro_seen"] = true
		game.save_game()
	# Keep legacy destinations, but route citizen/private-economy screens into the aggregate Society section.
	if page in ["citizens", "private_economy"]:
		page = "society"
	var civic_page_locked = page == "municipality" and not game.has_municipal_hall()
	if civic_page_locked:
		page = "home"
	if not suppress_page_history and current_page != page:
		page_navigation_history.append(current_page)
		if page_navigation_history.size() > 30:
			page_navigation_history.pop_front()
	current_page = page
	# Never let labels/buttons from a previous collapsible section attach to an old page.
	active_section_container = null
	_clear_content()
	_show_message("")
	if civic_page_locked:
		_show_message("برای باز شدن شهرداری و اقتصاد خصوصی، ابتدا ساختمان شهرداری را از بخش ساختمان‌ها بساز و منتظر تکمیل آن بمان.")
	var s = game.state
	_update_progress_hud()
	_update_mission_reward_badge()
	_refresh_currency_hud()
	_update_bottom_navigation()
	match page:
		"development":
			_add_label("🏗️ ساخت‌وساز و مدیریت شهر", 25)
			_add_label("یک بخش را برای ساخت یا مدیریت انتخاب کن:", 16)
			_add_category_icon_button("🏙️", "توسعه شهر", self, "show_page", ["city_development"])
			_add_category_icon_button("🛣️", "حمل و نقل", self, "select_building_group", ["حمل‌ونقل"])
			_add_category_icon_button("🏠", "مسکونی", self, "select_building_group", ["مسکونی"])
			_add_category_icon_button("📦", "انبارها", self, "select_building_group", ["انبارها"])
			_add_category_icon_button("🏭", "اقتصادی و تولید", self, "select_building_group", ["اقتصادی"])
			_add_category_icon_button("🏛️", "خدمات و امکانات عمومی", self, "select_building_group", ["عمومی"])
		"city_development":
			_add_label("🏙️ توسعه شهر", 25)
			_add_label("زمین، محله‌ها، امکانات و پروژه‌های بزرگ شهر را از این بخش مدیریت کن.", 16)
			_add_label("زمین شهر: %d قطعه | اشغال‌شده: %d | آزاد: %d" % [int(s.get("land_owned", 10)), game.get_land_used(), game.get_land_free()], 17)
			_add_button("🏞️ خرید ۱ قطعه زمین | قیمت: %d سکه" % game.get_land_unit_price(), self, "buy_land")
			_add_button("🗺️ محله‌ها و نقشه شهر", self, "show_page", ["map"])
			_add_button("🏗️ فهرست همه ساختمان‌ها", self, "_open_all_buildings")
			_add_button("🏛️ ساخت خدمات شهری", self, "_open_building_category", ["خدمات شهری", "عمومی"])
			_add_button("🌳 پارک‌ها و فضای سبز", self, "_open_building_category", ["تفریح و فرهنگ", "عمومی"])
			_add_button("🏛️ پروژه‌های بزرگ و پیشرفت شهر", self, "show_page", ["progress"])
		"home":
			HomePage.build(self, s)
		"map":
			MapPage.build(self, s)
		"society":
			SocietyPage.build(self, s)
		"buildings":
			BuildingsPage.build(self, s)
		"citizens":
			CitizensPage.build(self, s)
		"bank":
			BankPage.build(self, s)
		"municipality":
			MunicipalityPage.build(self, s)
		"private_economy":
			PrivateEconomyPage.build(self, s)
		"commerce":
			_add_button("📦 مدیریت انبار و تولید", self, "show_page", ["storage"])
			CommercePage.build(self, s)
		"transport":
			TransportPage.build(self, s)
		"storage":
			StoragePage.build(self, s)
		"report":
			CityReportPage.build(self, s)
		"settings":
			_add_label("⚙️ تنظیمات بازی", 24)
			_add_label("زبان بازی", 19)
			_add_button(("فارسی ✓" if ui_language == "fa" else "فارسی"), self, "set_language", ["fa"])
			_add_button(("انگلیسی ✓" if ui_language == "en" else "انگلیسی"), self, "set_language", ["en"])
			_add_button(("ترکی ✓" if ui_language == "tr" else "ترکی"), self, "set_language", ["tr"])
			_add_button("🏙️ تغییر نام شهر", self, "_open_city_name_setup", [false])
			_add_label("در حالت خودکار، بازی با چرخش گوشی هماهنگ می‌شود؛ حتی وقتی گوشی را ۱۸۰ درجه می‌چرخانی. دو حالت دیگر جهت صفحه را ثابت نگه می‌دارند.", 16)
			var current_orientation = str(game.state.get("screen_orientation", "landscape"))
			_add_button(("🔄 خودکار ✓" if current_orientation == "auto" else "🔄 خودکار"), self, "set_screen_orientation", ["auto"])
			_add_button(("📱 افقی ✓" if current_orientation == "landscape" else "📱 افقی"), self, "set_screen_orientation", ["landscape"])
			_add_button(("📱 عمودی ✓" if current_orientation == "portrait" else "📱 عمودی"), self, "set_screen_orientation", ["portrait"])
		"audio":
			AudioSettingsPage.build(self)
		"help":
			_add_label("❔ مرکز آموزش مینی زکا سیتی", 25)
			_add_label("آموزش سریع برای شروع؛ راهنمای کامل برای شناخت تمام سیستم‌های شهر.", 16)
			_add_button("🏙️ برگشت به شهر من", self, "return_home_from_menu")
			_add_button(("📚 نمایش راهنمای کامل" if help_mode == "quick" else "🚀 نمایش آموزش سریع"), self, "_toggle_help_mode")
			if help_mode == "quick":
				var completed_steps = game.state.get("help_quick_completed", {})
				if typeof(completed_steps) != TYPE_DICTIONARY:
					completed_steps = {}
				var quick_steps = [
					{"id":"missions","title":"۱. مأموریت‌های آموزشی","description":"از مأموریت‌ها شروع کن. بازی قدم‌به‌قدم خرید زمین، ساخت خانه و مزرعه، استخدام شهروند و توسعه خدمات را آموزش می‌دهد.","page":"missions"},
					{"id":"land","title":"۲. زمین و ساختمان","description":"ابتدا زمین بخر و سپس ساختمان مناسب را انتخاب کن. هزینه، زمان ساخت، ظرفیت و نیروی کار موردنیاز را پیش از ساخت بررسی کن.","page":"buildings"},
					{"id":"citizens","title":"۳. شهروندان و شغل","description":"خانه ظرفیت سکونت می‌سازد؛ برای تولید و درآمد نیز به نیروی کار نیاز داری. وضعیت شاغلان و بیکاران را بررسی کن.","page":"home"},
					{"id":"economy","title":"۴. پول و اقتصاد","description":"درآمد روزانه شهرداری، خزانه آزاد، پول قفل‌شده و سود کسب‌وکارها را جداگانه بررسی کن. برای هزینه‌های ثابت به درآمد پایدار تکیه کن.","page":"bank"},
					{"id":"services","title":"۵. خدمات و رضایت","description":"آب، برق، خوراک، درمان، آموزش، امنیت و بهداشت محیط را متناسب با جمعیت تأمین کن. گزارش شهر کمبودها را نشان می‌دهد.","page":"home"},
					{"id":"transport","title":"۶. حمل‌ونقل و توسعه","description":"محله‌ها، جاده‌ها و ناوگان را مرحله‌ای گسترش بده و هزینه نگهداری و ظرفیت شهر را در نظر بگیر.","page":"transport"}
				]
				var done_count = 0
				for step in quick_steps:
					if bool(completed_steps.get(str(step.id), false)):
						done_count += 1
				var progress_label = Label.new()
				progress_label.text = PersianText.reshaper("پیشرفت آموزش سریع: %d از %d بخش" % [done_count, quick_steps.size()])
				progress_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
				_apply_font(progress_label, 17)
				progress_label.add_theme_color_override("font_color", Color("#7dd3fc"))
				content.add_child(progress_label)
				var progress_bar = ProgressBar.new()
				progress_bar.custom_minimum_size = Vector2(0, 12)
				progress_bar.max_value = quick_steps.size()
				progress_bar.value = done_count
				progress_bar.show_percentage = false
				content.add_child(progress_bar)
				for step in quick_steps:
					_add_quick_help_section(step, bool(completed_steps.get(str(step.id), false)))
				_add_label("وقتی این مراحل را یاد گرفتی، برای جزئیات بیشتر راهنمای کامل را باز کن.", 15)
			else:
				_add_label("راهنمای کامل: توضیحات تمام سیستم‌های بازی در دسته‌های جداگانه.", 16)
				_add_help_section("🚀 شروع سریع برای بازیکن تازه‌وارد", "از مأموریت‌های آموزشی شروع کن و به‌ترتیب زمین، خانه، مزرعه، نیروی انسانی و خدمات شهر را توسعه بده.", "missions")
				_add_label("💰 پول، درآمد و اقتصاد", 21)
				_add_help_section("خزانه و درآمد شهرداری", "در شهر من موجودی خزانه، ظرفیت خزانه، پول قفل‌شده و درآمد روزانه شهرداری را می‌بینی. سود کسب‌وکارها در حساب همان کسب‌وکار جمع می‌شود و در هر نوبت اقتصادی به‌صورت خودکار به خزانه منتقل می‌شود؛ اگر خزانه جا نداشته باشد، بخش منتقل‌نشده باقی می‌ماند تا بعداً واریز شود. ظرفیت خزانه محدود است؛ پول قفل‌شده را با پول آزاد اشتباه نگیر.", "home")
				_add_help_section("بانک، وام و امور مالی", "وام شهرداری فقط با ساخت بانک مرکزی فعال می‌شود و سپرده‌گذاری به بانک شهری نیاز دارد. شهروندان شاغل و کم‌پول نیز با فعال بودن بانک مرکزی می‌توانند خودکار وام بگیرند؛ هر شهروند حداکثر ۲ وام فعال دارد و قسط از کیف پول خودش کم می‌شود. سود سپرده‌ها برای ۷ روز ۳٪، برای ۱۴ روز ۷٪ و برای ۳۰ روز ۱۵٪ است؛ برداشت پیش از سررسید سودی ندارد. پیش از گرفتن وام، مبلغ، بهره، مدت بازپرداخت و قسط را با درآمد پایدار شهر مقایسه کن و برای هزینه‌های روزمره به وام تکیه نکن.", "bank")
				_add_help_section("اقتصاد خصوصی و کسب‌وکارها", "کسب‌وکارها می‌توانند از فعالیت شهروندان و تقاضای شهر درآمد بسازند. تعداد ساختمان، نیروی کار، رضایت و دسترسی به کالا روی نتیجه اثر می‌گذارند. درآمد خصوصی را با مالیات و درآمد شهرداری جداگانه بررسی کن.", "private_economy")
				_add_help_section("بازار، تجارت و منابع", "در بازار داخلی منابع را دستی بخر یا بفروش؛ موجودی هر کالا ابتدای روز روی ۱۰ واحد تازه می‌شود. در بخش تجارت استانی، هر روز ۳ پیشنهاد واردات و ۳ پیشنهاد صادرات می‌گیری. همه ذخایر ضروری را نفروش؛ مواد اولیه برای زنجیره تولید لازم می‌شوند و محموله‌های وارداتی پس از زمان حمل تحویل می‌رسند.", "commerce")
				_add_help_section("انبار و مدیریت موجودی", "انبار برای نگهداری منابع است. ظرفیت انبار محدود است؛ موجودی کالاها را بررسی کن و فضای کافی برای تولید بعدی نگه دار. اگر یک منبع کم است، زنجیره تولید وابسته به آن هم ممکن است متوقف شود.", "storage")
				_add_label("🏗️ توسعه، خدمات و زمان", 21)
				_add_help_section("خدمات شهری و رضایت", "آب، برق، خوراک، درمان، آموزش، امنیت، تفریح و بهداشت محیط نیازهای جداگانه‌اند. در شهر من میانگین پوشش خدمات را ببین و برای نیازهای ضعیف، ساختمان مناسب بساز. جمعیت بیشتر یعنی نیاز بیشتر به خدمات و زیرساخت.", "home")
				_add_help_section("شهرداری، زمین و محله‌ها", "پس از ساخت و تکمیل ساختمان شهرداری، بخش شهرداری باز می‌شود و می‌توانی زمین‌های خصوصی، مالیات، مجوزها، درخواست‌ها و پروژه‌های شهری را مدیریت کنی. ظرفیت ساخت هر محله و سهمیه ساختمان‌ها محدود است؛ پیش از خرید یا ساخت، محدودیت همان محله را بررسی کن و برای خدمات ضروری جا نگه دار.", "municipality")
				_add_help_section("روز، شب و ساخت‌وساز", "هر روز بازی ۱۰ دقیقه زمان واقعی دارد؛ ۷ دقیقه روز و ۳ دقیقه شب است. پایان روز، درآمدها، هزینه‌ها، تولید و رویدادها محاسبه می‌شوند. هم‌زمان حداکثر دو پروژه ساخت فعال می‌توانی داشته باشی؛ زمان ساخت را از بالای صفحه دنبال کن.", "home")
				_add_help_section("جاده و ناوگان", "جاده‌ها را در نقشه بساز و ساختمان‌ها را به مسیرهای متصل نگه دار. ناوگان با تعداد کامیون‌های فعال و نیروی کار، ظرفیت حمل تجارت استانی را تعیین می‌کند.", "transport")
				_add_label("🎯 مأموریت‌ها", 21)
				_add_help_section("مأموریت‌های روزانه و هفتگی", "مأموریت‌های روزانه با گذر روز عوض می‌شوند و مأموریت هفتگی هدف بزرگ‌تری دارد. انجام مأموریت همیشه به معنی دریافت جایزه نیست؛ اگر دکمه دریافت جایزه نمایش داده شد، آن را بزن. علامت هدیه بالای دکمه پیشرفت و مأموریت‌ها یعنی جایزه آماده دریافت داری.", "missions")
				_add_help_section("تقویم جایزه ورود", "از آیکون تقویم گوشه بالای صفحه، هر ۷ جایزه را ببین و جایزه آماده را دریافت کن. هر جایزه ۲۴ ساعت پس از دریافت قبلی باز می‌شود؛ اگر ۴۸ ساعت بگذرد و جایزه بعدی را نگیری، زنجیره از روز اول شروع می‌شود. روز هفتم صندوق طلایی ویژه دارد.", "home")
				_add_help_section("شهرهای رقیب و رتبه‌بندی", "شهرهای همسایه در گذر روزها رشد می‌کنند. امتیاز توسعه شهر تو با امتیاز آن‌ها مقایسه می‌شود؛ برای بهتر شدن رتبه، جمعیت، سطح و توسعه شهر را بالا ببر. این رتبه‌بندی فعلاً در همین ذخیره بازی محاسبه می‌شود.", "progress")
				_add_help_section("اتفاقات شهر و تصمیم‌های مهم", "رویدادهای تصادفی و تصمیم‌های شورای شهر می‌توانند روی پول، رضایت، اعتبار و نیازهای شهر اثر بگذارند. متن هر گزینه و هزینه‌اش را با دقت بخوان؛ بعضی تصمیم‌ها رایگان نیستند و پیامد انتخاب‌ها متفاوت است.", "home")
				_add_help_section("درخواست شهروندان", "گاهی شهروندان برای ساخت یک خدمت یا زیرساخت درخواست می‌دهند. درخواست را بخوان، در صورت توان قبول کن و ساختمان پیشنهادی را بساز. پس از تکمیل شرط، پاداش درخواست را دریافت کن؛ درخواست را فقط وقتی قبول کن که امکان انجامش را داری.", "home")
				_add_label("🌙 وقتی از بازی خارج می‌شوی", 21)
				_add_help_section("درآمد و گزارش زمان غیبت", "وقتی برمی‌گردی، بازی حداکثر ۱۰ روز غیبت را محاسبه می‌کند. درآمد خالص مثبت جدا نگه داشته می‌شود و تا وقتی خودت دکمه دریافت را نزنی وارد خزانه نمی‌شود. اگر درآمدی باقی نمانده باشد، ممکن است هزینه‌ها درآمد را خنثی کرده باشند.", "home")
				_add_help_section("ذخیره خودکار و شروع دوباره", "پیشرفت شهر به‌صورت خودکار و دوره‌ای ذخیره می‌شود؛ لازم نیست دکمه ذخیره را بزنی. شروع دوباره شهر، پیشرفت شهر فعلی را پاک می‌کند؛ قبل از تأیید این گزینه مطمئن شو واقعاً شهر تازه می‌خواهی.", "home")
				_add_label("💡 نکته‌های پیشرفت بهتر", 21)
				_add_label("• قبل از خرج بزرگ، درآمد روزانه، پول آزاد و ظرفیت خزانه را بررسی کن.", 16)
				_add_label("• خانه بساز، اما خدمات و شغل متناسب با جمعیت را فراموش نکن.", 16)
				_add_label("• همه منابع را نفروش؛ برای تولید و ساخت‌وساز ذخیره نگه دار.", 16)
				_add_button("🏙️ حالا برگردیم به شهر!", self, "return_home_from_menu")

		"ranking":
			RankingPage.build(self, s)
		"achievements":
			AchievementsPage.build(self, s)
		"progress":
			ProgressPage.build(self, s)
		"missions":
			MissionsPage.build(self, s)

		_:
			_add_label("بخش پیدا نشد.")
	# Extra scrollable safe area so the last controls/text stay above Android browser navigation bars.
	var bottom_scroll_space = Control.new()
	bottom_scroll_space.custom_minimum_size = Vector2(0, 180 if get_viewport_rect().size.x < 900 else 90)
	bottom_scroll_space.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_child(bottom_scroll_space)
	var header_stats = "خزانه: %d  |  جمعیت: %d" % [s.money,s.population]
	var city_title = str(s.get("city_name", "شهر من")).strip_edges()
	if city_title.is_empty():
		city_title = "شهر من"
	var header_text = city_title + "\n" + header_stats
	header_label.text = PersianText.reshaper(header_text)

func _municipality_section(title, section_id):
	var expanded = bool(municipality_section_expanded.get(section_id, false))
	var header = _add_button(("▼ " if expanded else "▶ ") + title, self, "toggle_municipality_section", [section_id])
	active_section_container = VBoxContainer.new()
	active_section_container.add_theme_constant_override("separation", 5)
	active_section_container.visible = expanded
	content.add_child(active_section_container)

func _end_municipality_section():
	active_section_container = null

func toggle_citizen_status_group(group_name):
	var key = str(group_name)
	var was_expanded = bool(citizen_status_expanded.get(key, false))
	for existing_key in citizen_status_expanded.keys():
		citizen_status_expanded[existing_key] = false
	citizen_status_expanded[key] = not was_expanded
	show_page("citizens")

func toggle_municipality_section(section_id):
	var key = str(section_id)
	var was_expanded = bool(municipality_section_expanded.get(key, false))
	for existing_key in municipality_section_expanded.keys():
		municipality_section_expanded[existing_key] = false
	municipality_section_expanded[key] = not was_expanded
	show_page("municipality")

func _add_home_services_panel(city_state):
	return CityDashboardBuilder._add_home_services_panel(self, city_state)


func _add_service_metric_card(parent, title_text, coverage, need, building_count, compact, priority_tier = "later", priority_label = "توسعه • اولویت بعدی"):
	return CityDashboardBuilder._add_service_metric_card(self, parent, title_text, coverage, need, building_count, compact, priority_tier, priority_label)


func show_reputation_details():
	if game == null:
		return
	var existing = find_child("MunicipalReputationBreakdown", true, false)
	if existing != null and is_instance_valid(existing):
		existing.queue_free()
	var state = game.state
	var needs = state.get("needs", {})
	var need_ids = ["food", "water", "power", "health", "education", "safety", "leisure", "sanitation"]
	var total = 0
	for need_id in need_ids:
		total += int(needs.get(need_id, 50))
	var average_services = int(round(float(total) / float(need_ids.size())))
	var service_effect = "میانگین خدمات فعلی %d است؛ در این محدوده اعتبار تغییر نمی‌کند." % average_services
	if average_services < 30:
		service_effect = "میانگین خدمات %d است؛ این وضعیت در هر محاسبه خدمات ۲ امتیاز از اعتبار کم می‌کند." % average_services
	elif average_services < 45:
		service_effect = "میانگین خدمات %d است؛ این وضعیت در هر محاسبه خدمات ۱ امتیاز از اعتبار کم می‌کند." % average_services
	elif average_services >= 80:
		service_effect = "میانگین خدمات %d است؛ این وضعیت در هر محاسبه خدمات ۱ امتیاز به اعتبار اضافه می‌کند." % average_services
	var explanation = "اعتبار فعلی شهرداری: %d از ۱۰۰\\n\\n۵۰ امتیاز، مقدار پایه‌ای است که شهر در شروع بازی با آن آغاز می‌کند. اعتبار با عملکرد شهرداری و اتفاقات شهر بالا و پایین می‌شود؛ این عدد با رضایت شهروندان فرق دارد.\\n\\nوضعیت فعلی خدمات: %s\\n\\nمواردی که اعتبار را کاهش می‌دهند:\\n• پرداخت نشدن کامل حقوق کارکنان: ۳- امتیاز.\\n• پرداخت نشدن کامل هزینه نگهداری ناوگان: ۱- امتیاز.\\n• میانگین خدمات کمتر از ۳۰: هر بار ۲- امتیاز؛ بین ۳۰ تا ۴۴: هر بار ۱- امتیاز.\\n• بعضی رویدادها و تصمیم‌های ناموفق شهری نیز اعتبار را کم می‌کنند.\\n\\nمواردی که اعتبار را افزایش می‌دهند:\\n• میانگین خدمات ۸۰ یا بیشتر: هر بار ۱+ امتیاز.\\n• بعضی رویدادها و تصمیم‌های موفق شهری: ۱+ یا ۲+ امتیاز.\\n\\nاعتبار همیشه بین صفر تا ۱۰۰ نگه داشته می‌شود." % [int(state.get("reputation", 50)), service_effect]

	var layer = CanvasLayer.new()
	layer.name = "MunicipalReputationBreakdown"
	layer.layer = 87
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(layer)
	var backdrop = ColorRect.new()
	backdrop.name = "MunicipalReputationBackdrop"
	backdrop.color = Color(0.0, 0.0, 0.0, 0.68)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(backdrop)
	var center = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_PASS
	layer.add_child(center)
	var viewport_size = get_viewport_rect().size
	var card = PanelContainer.new()
	card.name = "MunicipalReputationCard"
	card.custom_minimum_size = Vector2(min(620.0, viewport_size.x * 0.92), 0)
	card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	card.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var card_style = StyleBoxFlat.new()
	card_style.bg_color = Color("#172536")
	card_style.border_color = Color("#64748b")
	card_style.set_border_width_all(1)
	card_style.set_corner_radius_all(16)
	card_style.content_margin_left = 14
	card_style.content_margin_right = 14
	card_style.content_margin_top = 12
	card_style.content_margin_bottom = 12
	card.add_theme_stylebox_override("panel", card_style)
	center.add_child(card)
	var body = VBoxContainer.new()
	body.add_theme_constant_override("separation", 10)
	card.add_child(body)
	var header = HBoxContainer.new()
	body.add_child(header)
	var close_button = Button.new()
	close_button.name = "MunicipalReputationCloseButton"
	close_button.text = "✕"
	close_button.custom_minimum_size = Vector2(48, 48)
	_apply_font(close_button, 22)
	_style_button(close_button, false)
	close_button.pressed.connect(_close_reputation_details)
	header.add_child(close_button)
	var spacer = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(spacer)
	var heading = Label.new()
	heading.text = PersianText.reshaper("🏛️ دلیل اعتبار شهرداری")
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_apply_font(heading, 19)
	heading.add_theme_color_override("font_color", Color("#f8fafc"))
	header.add_child(heading)
	var scroll = ScrollContainer.new()
	scroll.name = "MunicipalReputationScroll"
	scroll.custom_minimum_size = Vector2(0, min(560.0, viewport_size.y * 0.68))
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(scroll)
	var details = Label.new()
	details.name = "MunicipalReputationText"
	details.text = PersianText.reshaper(explanation)
	details.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_apply_font(details, 15)
	details.add_theme_color_override("font_color", Color("#e2e8f0"))
	scroll.add_child(details)
	var footer_close = Button.new()
	footer_close.name = "MunicipalReputationFooterCloseButton"
	footer_close.text = PersianText.reshaper("بستن")
	footer_close.custom_minimum_size = Vector2(0, 50)
	footer_close.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_apply_font(footer_close, 17)
	_style_button(footer_close, true)
	footer_close.pressed.connect(_close_reputation_details)
	body.add_child(footer_close)


func _close_reputation_details():
	var dialog = find_child("MunicipalReputationBreakdown", true, false)
	if dialog != null and is_instance_valid(dialog):
		dialog.queue_free()


func show_satisfaction_details():
	if game == null:
		return
	if satisfaction_dialog_layer != null and is_instance_valid(satisfaction_dialog_layer):
		satisfaction_dialog_layer.queue_free()
	satisfaction_dialog_layer = CanvasLayer.new()
	satisfaction_dialog_layer.name = "SatisfactionActionDialog"
	satisfaction_dialog_layer.layer = 86
	add_child(satisfaction_dialog_layer)

	var backdrop = ColorRect.new()
	backdrop.color = Color(0.0, 0.0, 0.0, 0.58)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	satisfaction_dialog_layer.add_child(backdrop)

	var center = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_PASS
	satisfaction_dialog_layer.add_child(center)

	var viewport_size = get_viewport_rect().size
	var card = PanelContainer.new()
	card.name = "SatisfactionActionCard"
	card.custom_minimum_size = Vector2(min(680.0, viewport_size.x * 0.94), 0)
	card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	card.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var card_style = StyleBoxFlat.new()
	card_style.bg_color = Color("#172536")
	card_style.border_color = Color("#64748b")
	card_style.set_border_width_all(1)
	card_style.set_corner_radius_all(14)
	card_style.content_margin_left = 12
	card_style.content_margin_right = 12
	card_style.content_margin_top = 10
	card_style.content_margin_bottom = 10
	card.add_theme_stylebox_override("panel", card_style)
	center.add_child(card)

	var scroll = ScrollContainer.new()
	scroll.name = "SatisfactionActionScroll"
	scroll.custom_minimum_size = Vector2(0, min(720.0, viewport_size.y * 0.84))
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_child(scroll)
	var body = VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 9)
	scroll.add_child(body)

	var header = HBoxContainer.new()
	header.alignment = BoxContainer.ALIGNMENT_CENTER
	body.add_child(header)
	var close_button = Button.new()
	close_button.text = "×"
	close_button.custom_minimum_size = Vector2(42, 42)
	_apply_font(close_button, 24)
	_style_button(close_button, false)
	close_button.pressed.connect(_close_satisfaction_details)
	header.add_child(close_button)
	var header_spacer = Control.new()
	header_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(header_spacer)
	var heading = Label.new()
	heading.text = PersianText.reshaper("🔎 گزارش و راه‌حل رضایت شهروندان")
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_apply_font(heading, 20)
	heading.add_theme_color_override("font_color", Color("#f8fafc"))
	header.add_child(heading)

	var state = game.state
	var needs = state.get("needs", {})
	var population = max(1, int(state.get("population", 0)))
	var satisfaction_label = Label.new()
	satisfaction_label.text = PersianText.reshaper("رضایت فعلی شهر: %d از ۱۰۰" % int(state.get("satisfaction", 50)))
	satisfaction_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_apply_font(satisfaction_label, 19)
	satisfaction_label.add_theme_color_override("font_color", Color("#fcd34d"))
	body.add_child(satisfaction_label)

	var intro = Label.new()
	intro.text = PersianText.reshaper("برای هر مشکل، دکمه «ساخت» را بزن تا بدون جست‌وجو در منو، ساخت همان ساختمان شروع شود.")
	intro.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_apply_font(intro, 15)
	intro.add_theme_color_override("font_color", Color("#cbd5e1"))
	body.add_child(intro)

	var need_rows = [
		{"id":"water","label":"آب","building":"water_tower","tier":"critical"},
		{"id":"power","label":"برق","building":"power_station","tier":"critical"},
		{"id":"food","label":"خوراک","building":"grocery_store","fallback":"farm","tier":"critical"},
		{"id":"health","label":"سلامت","building":"clinic","tier":"warning"},
		{"id":"safety","label":"امنیت","building":"police_station","fallback":"fire_station","tier":"warning"},
		{"id":"sanitation","label":"بهداشت محیط","building":"waste_facility","fallback":"sewage_plant","tier":"warning"},
		{"id":"education","label":"آموزش","building":"school","tier":"later"},
		{"id":"leisure","label":"تفریح","building":"small_park","fallback":"playground","tier":"later"}
	]
	var problem_count = 0
	var ordered_need_rows = need_rows.duplicate(true)
	ordered_need_rows.sort_custom(func(a, b):
		return int(needs.get(str(a.get("id", "")), 60)) < int(needs.get(str(b.get("id", "")), 60))
	)
	var worst_need = {}
	for candidate in ordered_need_rows:
		var candidate_score = int(needs.get(str(candidate.get("id", "")), 60))
		if candidate_score < 55:
			worst_need = candidate
			break
	if not worst_need.is_empty():
		var priority = Label.new()
		priority.text = PersianText.reshaper("مهم‌ترین مشکل: %s با وضعیت %d٪" % [str(worst_need.get("label", "")), int(needs.get(str(worst_need.get("id", "")), 0))])
		priority.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		priority.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_apply_font(priority, 16)
		priority.add_theme_color_override("font_color", Color("#fca5a5"))
		body.add_child(priority)
	for row in ordered_need_rows:
		var need_id = str(row.get("id", ""))
		var score = int(needs.get(need_id, 60))
		if score >= 55:
			continue
		problem_count += 1
		var building_id = _get_service_action_building_id(row)
		var definition = game.get_building_definitions().get(building_id, {})
		var building_name = str(definition.get("name", building_id))
		var required_population = int(definition.get("unlock", 0))
		var required_level = int(definition.get("level_unlock", 1))
		var is_unlocked = population >= required_population and int(state.get("level", 1)) >= required_level
		var target_served = int(ceil(float(population) * 0.8))
		var current_served = int(game._get_service_capacity(need_id))
		var missing = max(0, target_served - current_served)
		var capacity = max(1, int(definition.get("service_capacity", 1)))
		var extra_buildings = max(1, int(ceil(float(missing) / float(capacity))))
		var tier = "critical" if score <= 25 else ("warning" if score <= 40 else "later")
		var row_panel = PanelContainer.new()
		row_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var row_style = StyleBoxFlat.new()
		row_style.bg_color = Color("#38252b") if tier == "critical" else (Color("#3a3023") if tier == "warning" else Color("#202f43"))
		row_style.border_color = Color("#ef4444") if tier == "critical" else (Color("#f59e0b") if tier == "warning" else Color("#64748b"))
		row_style.set_border_width_all(1)
		row_style.set_corner_radius_all(9)
		row_style.content_margin_left = 8
		row_style.content_margin_right = 8
		row_style.content_margin_top = 7
		row_style.content_margin_bottom = 7
		row_panel.add_theme_stylebox_override("panel", row_style)
		body.add_child(row_panel)

		var row_layout = HBoxContainer.new()
		row_layout.layout_direction = Control.LAYOUT_DIRECTION_RTL
		row_layout.add_theme_constant_override("separation", 8)
		row_panel.add_child(row_layout)
		var details = VBoxContainer.new()
		details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		details.add_theme_constant_override("separation", 3)
		row_layout.add_child(details)
		var title = Label.new()
		title.text = PersianText.reshaper("%s  •  وضعیت: %d٪" % [str(row.get("label", need_id)), score])
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_apply_font(title, 15)
		title.add_theme_color_override("font_color", Color("#fecaca") if tier == "critical" else (Color("#fde68a") if tier == "warning" else Color("#e2e8f0")))
		details.add_child(title)
		var recommendation = Label.new()
		var building_cost = int(definition.get("cost", 0))
		if not definition.is_empty() and not is_unlocked:
			recommendation.text = PersianText.reshaper("%s — نیازمند جمعیت %d و سطح %d • هزینه: %d سکه" % [building_name, required_population, required_level, building_cost])
		elif not definition.is_empty():
			recommendation.text = PersianText.reshaper("پیشنهاد: ساخت %d عدد %s • هزینه هرکدام: %d سکه" % [extra_buildings, building_name, building_cost])
		else:
			recommendation.text = PersianText.reshaper("ساختمان پیشنهادی در اطلاعات بازی پیدا نشد.")
		recommendation.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		recommendation.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_apply_font(recommendation, 13)
		recommendation.add_theme_color_override("font_color", Color("#cbd5e1"))
		details.add_child(recommendation)

		if not definition.is_empty():
			var build_button = Button.new()
			var can_afford = int(state.get("money", 0)) >= building_cost
			build_button.text = PersianText.reshaper("ساخت" if is_unlocked and can_afford else ("پول کافی نیست" if is_unlocked else "قفل"))
			build_button.custom_minimum_size = Vector2(104, 48)
			build_button.disabled = not is_unlocked or not can_afford
			if not can_afford and is_unlocked:
				build_button.tooltip_text = "برای ساخت %d سکه کمبود داری." % (building_cost - int(state.get("money", 0)))
			_apply_font(build_button, 15)
			_style_button(build_button, false)
			build_button.add_theme_color_override("font_color", Color("#ffffff"))
			build_button.pressed.connect(_build_from_satisfaction_popup.bind(building_id))
			row_layout.add_child(build_button)

	if int(state.get("business_tax_rate", 8)) >= 20:
		problem_count += 1
		var tax_warning = Label.new()
		tax_warning.text = PersianText.reshaper("⚠️ مالیات کسب‌وکارها بالاست: %d٪ — نرخ مالیات را در بخش شهرداری کاهش بده." % int(state.get("business_tax_rate", 8)))
		tax_warning.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		tax_warning.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_apply_font(tax_warning, 14)
		tax_warning.add_theme_color_override("font_color", Color("#fbbf24"))
		body.add_child(tax_warning)

	if problem_count == 0:
		var healthy = Label.new()
		healthy.text = PersianText.reshaper("✅ در حال حاضر کمبود بحرانی خدمات یا مالیات بیش از حد شناسایی نشد.")
		healthy.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		healthy.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_apply_font(healthy, 15)
		healthy.add_theme_color_override("font_color", Color("#86efac"))
		body.add_child(healthy)

	var footer = Label.new()
	footer.text = PersianText.reshaper("ساخت از این میانبر همان بررسی هزینه، زمین، سطح و ظرفیت ساخت‌وساز را انجام می‌دهد؛ محل ساختمان طبق سیستم فعلی شهر به‌صورت خودکار تعیین می‌شود.")
	footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	footer.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_apply_font(footer, 13)
	footer.add_theme_color_override("font_color", Color("#94a3b8"))
	body.add_child(footer)


func _get_service_action_building_id(row):
	var candidates = []
	var primary = str(row.get("building", ""))
	var fallback = str(row.get("fallback", ""))
	if str(row.get("id", "")) == "food" and int(game.state.get("resources", {}).get("food", 0)) < int(game.state.get("population", 0)) * 2 and fallback != "":
		candidates.append(fallback)
	if primary != "":
		candidates.append(primary)
	if fallback != "" and not candidates.has(fallback):
		candidates.append(fallback)
	var definitions = game.get_building_definitions()
	for candidate in candidates:
		if not definitions.has(candidate):
			continue
		var definition = definitions[candidate]
		if int(game.state.get("population", 0)) >= int(definition.get("unlock", 0)) and int(game.state.get("level", 1)) >= int(definition.get("level_unlock", 1)):
			return candidate
	for candidate in candidates:
		if definitions.has(candidate):
			return candidate
	return ""


func _build_from_satisfaction_popup(building_id):
	_close_satisfaction_details()
	build_building(str(building_id))


func _close_satisfaction_details():
	if satisfaction_dialog_layer != null and is_instance_valid(satisfaction_dialog_layer):
		satisfaction_dialog_layer.queue_free()
	satisfaction_dialog_layer = null

func _service_summary():
	return CityDashboardBuilder._service_summary(self)


func _needs_summary():
	return CityDashboardBuilder._needs_summary(self)


func _active_mine_count():
	return CityDashboardBuilder._active_mine_count(self)


func _sort_building_ids_by_unlock_priority(a, b):
	return CityDashboardBuilder._sort_building_ids_by_unlock_priority(self, a, b)


func _add_building_category_items(category):
	return CityDashboardBuilder._add_building_category_items(self, category)


func _open_building_category(category, group_name):
	selected_building_group = str(group_name)
	selected_building_category = str(category)
	show_page("buildings")


func _open_all_buildings():
	selected_building_group = ""
	selected_building_category = ""
	show_page("buildings")


func select_building_group(group_name):
	# Selecting a construction group is a navigation action, not a toggle.
	# Repeated taps must keep the requested group instead of clearing it and
	# unexpectedly showing every building category.
	selected_building_group = str(group_name)
	selected_building_category = ""
	show_page("buildings")

func select_building_category(category):
	var requested = str(category)
	selected_building_category = "" if selected_building_category == requested else requested
	show_page("buildings")

func refill_mine(index):
	var result = game.refill_iron_mine(index)
	show_page("buildings")
	_show_message(result.message)

func _resource_summary():
	return CityDashboardBuilder._resource_summary(self)


func resolve_civic_request(request_id, approved):
	var result = game.resolve_civic_request(request_id, approved)
	show_page("municipality")
	_show_message(result.message)

func resolve_private_request(request_id, approved):
	var result = game.resolve_civic_request(request_id, approved)
	show_page("private_economy")
	_show_message(result.message)

func set_private_request_mode(mode):
	var result = game.set_private_request_mode(mode)
	show_page("society")
	_show_message(result.message)

func _add_policy_slider(title, current_value, minimum_value, maximum_value, step_value, method_name, unit_text):
	var group = VBoxContainer.new()
	group.add_theme_constant_override("separation", 5)
	group.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_child(group)
	var title_label = Label.new()
	title_label.text = PersianText.reshaper(str(title))
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	title_label.text_direction = Control.TEXT_DIRECTION_RTL
	_apply_font(title_label, 16)
	group.add_child(title_label)
	var value_label = Label.new()
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	value_label.text = PersianText.reshaper("%s %s" % [str(int(current_value)), str(unit_text)])
	_apply_font(value_label, 19)
	value_label.add_theme_color_override("font_color", Color("#f5d477"))
	group.add_child(value_label)
	var slider = HSlider.new()
	slider.min_value = float(minimum_value)
	slider.max_value = float(maximum_value)
	slider.step = float(step_value)
	slider.value = clampf(float(current_value), float(minimum_value), float(maximum_value))
	slider.custom_minimum_size = Vector2(0, 38)
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	group.add_child(slider)
	slider.value_changed.connect(func(value):
		value_label.text = PersianText.reshaper("%s %s" % [str(int(round(value))), str(unit_text)])
	)
	slider.drag_ended.connect(func(changed):
		if changed:
			var target_value = int(round(slider.value / float(step_value))) * int(step_value)
			var delta = target_value - int(current_value)
			if delta != 0:
				call(method_name, delta)
	)
	return slider

func adjust_business_tax(delta):
	var result = game.adjust_business_tax(delta)
	show_page("municipality")
	_show_message(result.message)

func adjust_business_permit_fee(delta):
	var result = game.adjust_business_permit_fee(delta)
	show_page("municipality")
	_show_message(result.message)

func adjust_private_land_price(delta):
	var result = game.adjust_private_land_price(delta)
	show_page("municipality")
	_show_message(result.message)

func adjust_society_business_tax(delta):
	var result = game.adjust_business_tax(delta)
	show_page("society")
	_show_message(result.message)

func adjust_society_permit_fee(delta):
	var result = game.adjust_business_permit_fee(delta)
	show_page("society")
	_show_message(result.message)

func adjust_society_private_land_price(delta):
	var result = game.adjust_private_land_price(delta)
	show_page("society")
	_show_message(result.message)

func request_bank_loan(amount, days):
	var result = game.take_bank_loan(int(amount),int(days))
	show_page("bank")
	_show_message(result.message)

func repay_bank_loan_manual(index):
	var result = game.repay_bank_loan_manual(int(index))
	show_page("bank")
	_show_message(result.message)

func repay_bank_loan(index):
	var result = game.repay_bank_loan_early(int(index))
	show_page("bank")
	_show_message(result.message)

func open_bank_deposit(amount, days):
	var result = game.create_bank_deposit(int(amount),int(days))
	show_page("bank")
	_show_message(result.message)

func withdraw_bank_savings(index):
	var result = game.withdraw_bank_deposit(int(index))
	show_page("bank")
	_show_message(result.message)

func buy_land():
	var result = game.buy_land(1)
	show_page("city_development")
	_show_message(result.message)

func start_building_placement(id):
	var building_id = str(id)
	if not game.get_building_definitions().has(building_id):
		return
	selected_building_placement_id = building_id
	road_placement_mode = false
	selected_map_district_id = ""
	selected_map_building_data = {}
	show_page("map")
	var building_name = str(game.get_building_definitions()[building_id].get("name", "ساختمان"))
	_show_message("محل ساخت %s را روی یک قطعه خالی نقشه انتخاب کن." % building_name)

func cancel_building_placement():
	selected_building_placement_id = ""
	show_page("map")

func place_selected_building(district_id="", plot_index=-1):
	if selected_building_placement_id == "":
		return
	var building_id = selected_building_placement_id
	var preferred_district = str(district_id)
	var preferred_plot = int(plot_index)
	if building_id in game.OUTSIDE_CITY_BUILDINGS:
		preferred_district = ""
		preferred_plot = -1
	build_building(building_id, preferred_district, preferred_plot)

func build_building(id, preferred_district_id="", preferred_plot_index=-1):
	var data = game.get_building_definitions().get(str(id), {})
	if data.is_empty():
		return
	if str(id) in ["fish_market", "fish_processing_plant"] and game.get_building_count("fishing_dock") <= 0:
		_show_message("برای استفاده از این بخش، اول باید اسکله صیادی بسازی.")
		return
	var is_first_building_started = game.state.get("buildings", []).size() <= 1 and game.state.get("constructions", []).is_empty()
	var required_level = int(data.get("level_unlock", 1))
	var required_population = int(data.get("unlock", 0))
	var current_level = int(game.state.get("level", 1))
	var current_population = int(game.state.get("population", 0))
	if current_level < required_level or current_population < required_population:
		var reasons = []
		if current_level < required_level:
			reasons.append("سطح شهر باید به %d برسد (سطح فعلی: %d)" % [required_level, current_level])
		if current_population < required_population:
			reasons.append("جمعیت شهر باید به %d نفر برسد (جمعیت فعلی: %d)" % [required_population, current_population])
		_show_message("🔒 برای باز شدن %s: %s." % [str(data.get("name", "این ساختمان")), " و ".join(reasons)])
		return
	var previous_level = int(game.state.get("level", 1))
	var result = game.build(id, str(preferred_district_id), int(preferred_plot_index))
	if bool(result.get("ok", false)):
		audio_manager.play_sfx("construction")
		if int(game.state.get("level", 1)) > previous_level:
			audio_manager.play_sfx("level")
	if bool(result.get("ok", false)):
		selected_building_placement_id = ""
		show_page("map")
	else:
		show_page("map" if selected_building_placement_id != "" else "buildings")
	_show_message(result.message)
	if bool(result.get("ok", false)) and is_first_building_started:
		_show_temporary_message("💡 برای دیدن جزئیات، به بخش «شهر من» برو.", 4.0)

func _show_temporary_message(text, seconds=4.0):
	var shown_text = PersianText.reshaper(str(text))
	message_label.text = shown_text
	await get_tree().create_timer(float(seconds)).timeout
	if is_instance_valid(message_label) and message_label.text == shown_text:
		message_label.text = ""

func toggle_home_city_details():
	var was_expanded = home_city_details_expanded
	home_city_details_expanded = not was_expanded
	show_page("home")
	if not was_expanded:
		call_deferred("_scroll_to_home_expanded_section")

func _scroll_to_home_expanded_section():
	if game_scroll_container == null or not is_instance_valid(game_scroll_container):
		return
	var target_name = ""
	if home_city_details_expanded:
		target_name = "HomeCityServicesPanel"
	if target_name == "":
		return
	# This method is already called deferred, after show_page has rebuilt the
	# content tree. Apply the scroll now so the next frame can update the viewport.
	if current_page != "home":
		return
	var target = content.find_child(target_name, true, false)
	if target == null or not is_instance_valid(target):
		return
	var viewport_rect = game_scroll_container.get_global_rect()
	var target_rect = target.get_global_rect()
	var scroll_bar = game_scroll_container.get_v_scroll_bar()
	var max_scroll = max(0.0, scroll_bar.max_value - scroll_bar.page)
	var desired_scroll = game_scroll_container.scroll_vertical
	if target_rect.position.y < viewport_rect.position.y + 12.0:
		desired_scroll -= viewport_rect.position.y + 12.0 - target_rect.position.y
	elif target_rect.end.y > viewport_rect.end.y - 12.0:
		desired_scroll += target_rect.position.y - viewport_rect.position.y - 12.0
	game_scroll_container.scroll_vertical = int(clamp(desired_scroll, 0.0, max_scroll))

func demolish_building(index):
	var result = game.demolish(index)
	selected_map_building_data = {}
	show_page("map")
	_show_message(result.message)

func set_recruitment_mode(mode):
	var result = game.set_citizen_recruitment_mode(mode)
	show_page("citizens")
	_show_message(result.message)

func accept_citizen_request(index):
	var result = game.accept_citizen_request(index)
	show_page("citizens")
	_show_message(result.message)

func reject_citizen_request(index):
	var result = game.reject_citizen_request(index)
	show_page("citizens")
	_show_message(result.message)

func reassign_jobs():
	game.assign_jobs()
	game.save_game()
	show_page("citizens")
	_show_message("تخصیص شغل‌ها به‌روزرسانی شد.")

func start_road_placement():
	selected_building_placement_id = ""
	road_placement_mode = true
	show_page("map")
	_show_message("یک قطعه خالی و خریداری‌شده را برای ساخت جاده انتخاب کن. هزینه هر قطعه ۱۸۰ سکه است.")

func cancel_road_placement():
	road_placement_mode = false
	show_page("map")

func build_road_on_plot(district_id, cell_index):
	var result = game.build_district_road(str(district_id), int(cell_index))
	selected_map_building_data = {}
	show_page("map")
	_show_message(str(result.get("message", "ساخت جاده انجام نشد.")))

func build_transport_facility(building_id):
	var data = game.get_building_definitions().get(str(building_id), {})
	if data.is_empty():
		return
	var required_level = int(data.get("level_unlock", 1))
	var required_population = int(data.get("unlock", 0))
	var current_level = int(game.state.get("level", 1))
	var current_population = int(game.state.get("population", 0))
	if current_level < required_level or current_population < required_population:
		var reasons = []
		if current_level < required_level:
			reasons.append("سطح شهر باید به %d برسد (سطح فعلی: %d)" % [required_level, current_level])
		if current_population < required_population:
			reasons.append("جمعیت شهر باید به %d نفر برسد (جمعیت فعلی: %d)" % [required_population, current_population])
		_show_message("🔒 برای باز شدن %s: %s." % [str(data.get("name", "این ایستگاه")), " و ".join(reasons)])
		return
	var previous_level = int(game.state.get("level", 1))
	var result = game.build(str(building_id))
	if bool(result.get("ok", false)):
		audio_manager.play_sfx("construction")
		if int(game.state.get("level", 1)) > previous_level:
			audio_manager.play_sfx("level")
	show_page("transport")
	_show_message(result.message)

func advance_day():
	var report = game.end_day()
	game.state["clock_last_unix"] = Time.get_unix_time_from_system()
	clock_cycle_seconds = 0.0
	game.state["clock_cycle_seconds"] = 0
	show_page("home")
	_show_message(report)

func import_from_city(city_id, resource_id, amount):
	var result = game.order_import(city_id, resource_id, amount)
	show_page("commerce")
	_show_message(result.message)

func export_to_city(city_id, resource_id, amount):
	var result = game.trade_with_city(city_id, resource_id, amount)
	show_page("commerce")
	_show_message(result.message)

func buy_item(id, amount):
	var result = game.buy_resource(id, amount)
	show_page("commerce")
	_show_message(result.message)

func sell_item(id, amount):
	var result = game.sell_resource(id, amount)
	show_page("market")
	_show_message(result.message)

func open_domestic_resource_purchase(resource_id):
	var definitions = game.get_resource_definitions()
	if not definitions.has(str(resource_id)):
		return
	var id = str(resource_id)
	var definition = definitions[id]
	var buy_unit_price = int(game.get_market_price(id, "buy"))
	var sell_unit_price = int(game.get_market_price(id, "sell"))
	var market_stock = int(game.state.market_stock.get(id, 0))
	var buy_maximum = min(market_stock, min(game.get_free_storage(), int(floor(float(game.get_available_money()) / max(1, buy_unit_price)))))
	var inventory = int(game.state.resources.get(id, 0))
	var market_room = max(0, 100 - market_stock)
	var treasury_room = max(0, game.get_treasury_capacity() - int(game.state.money))
	var sell_maximum = min(inventory, min(market_room, int(floor(float(treasury_room) / max(1, sell_unit_price)))))
	if buy_maximum <= 0 and sell_maximum <= 0:
		_show_message("در حال حاضر امکان خرید یا فروش این کالا وجود ندارد؛ پول، موجودی بازار، انبار و ظرفیت خزانه را بررسی کن.")
		return
	var dialog = AcceptDialog.new()
	dialog.title = str(definition.name) + " | بازار داخلی"
	dialog.dialog_text = ""
	dialog.ok_button_text = "بستن"
	var layout = VBoxContainer.new()
	layout.custom_minimum_size = Vector2(300, 360)
	layout.add_theme_constant_override("separation", 9)
	var add_section_title = func(caption):
		var label = Label.new()
		label.text = caption
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size", 18)
		layout.add_child(label)
	var add_separator = func():
		var separator = HSeparator.new()
		layout.add_child(separator)
	var add_trade_section = func(is_buy: bool, maximum: int, unit_price: int):
		add_section_title.call("🛒 خرید" if is_buy else "💰 فروش")
		var preview = Label.new()
		preview.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		layout.add_child(preview)
		var selected_amount = [maximum]
		var update_preview = func():
			preview.text = "تعداد: %d واحد | %s: %d سکه" % [selected_amount[0], "هزینه" if is_buy else "درآمد", selected_amount[0] * unit_price]
		var percentage_row = HBoxContainer.new()
		percentage_row.add_theme_constant_override("separation", 5)
		percentage_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		for percentage in [25, 50, 75, 100]:
			var percentage_button = Button.new()
			percentage_button.text = "%d%%" % percentage
			percentage_button.custom_minimum_size = Vector2(55, 40)
			percentage_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			percentage_button.disabled = maximum <= 0
			percentage_button.pressed.connect(func():
				var amount = maximum if percentage == 100 else max(1, int(floor(float(maximum) * float(percentage) / 100.0)))
				selected_amount[0] = clampi(amount, 1, maximum)
				update_preview.call()
			)
			percentage_row.add_child(percentage_button)
		layout.add_child(percentage_row)
		var action_button = Button.new()
		action_button.text = ("خرید از بازار" if is_buy else "فروش به بازار")
		action_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		action_button.disabled = maximum <= 0
		action_button.pressed.connect(func():
			var result = game.buy_resource(id, selected_amount[0]) if is_buy else game.sell_resource(id, selected_amount[0])
			dialog.hide()
			dialog.queue_free()
			show_page("commerce")
			_show_message(result.message)
		)
		layout.add_child(action_button)
		if maximum <= 0:
			var unavailable = Label.new()
			unavailable.text = "فعلاً امکان " + ("خرید" if is_buy else "فروش") + " وجود ندارد."
			unavailable.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			unavailable.add_theme_color_override("font_color", Color("#b45309"))
			layout.add_child(unavailable)
		update_preview.call()
	add_trade_section.call(true, buy_maximum, buy_unit_price)
	add_separator.call()
	add_trade_section.call(false, sell_maximum, sell_unit_price)
	dialog.add_child(layout)
	get_tree().root.add_child(dialog)
	dialog.popup_centered(Vector2i(390, 540))


func open_trade_proposal_detail(proposal_id):
	var proposal = null
	for item in game.state.get("trade_proposals", []):
		if int(item.get("id", 0)) == int(proposal_id) and str(item.get("status", "pending")) == "pending":
			proposal = item
			break
	if proposal == null:
		_show_message("این پیشنهاد دیگر معتبر نیست.")
		show_page("commerce")
		return
	var is_export = str(proposal.get("kind", "")) == "export"
	var city_id = str(proposal.get("city_id", ""))
	var resource_id = str(proposal.get("resource_id", ""))
	var amount = int(proposal.get("amount", 0))
	var resource = game.get_resource_definitions().get(resource_id, {"name":"کالا"})
	var cities = game.get_trade_cities() if is_export else game.get_import_cities()
	var city = cities.get(city_id, {"name":"استان","travel_days":1})
	var dialog = ConfirmationDialog.new()
	dialog.title = "جزئیات پیشنهاد صادرات" if is_export else "جزئیات پیشنهاد واردات"
	dialog.ok_button_text = "تأیید پیشنهاد"
	dialog.cancel_button_text = "بستن"
	var layout = VBoxContainer.new()
	layout.custom_minimum_size = Vector2(300, 170)
	layout.add_theme_constant_override("separation", 8)
	var add_detail = func(caption):
		var label = Label.new()
		label.text = caption
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		layout.add_child(label)
	if is_export:
		var available = int(game.state.resources.get(resource_id, 0))
		var sell_amount = min(amount, available)
		var unit_price = int(proposal.get("unit_price", 0))
		add_detail.call("استان خریدار: %s" % city.get("name", "استان"))
		add_detail.call("کالای درخواستی: %s" % resource.get("name", "کالا"))
		add_detail.call("مقدار درخواستی: %d واحد | موجودی شهر: %d واحد" % [amount, available])
		add_detail.call("مقدار قابل فروش: %d واحد" % sell_amount)
		add_detail.call("قیمت هر واحد: %d سکه | درآمد احتمالی: %d سکه" % [unit_price, sell_amount * unit_price])
		dialog.get_ok_button().disabled = sell_amount <= 0
	else:
		var unit_price = int(game.get_import_price(city_id, resource_id))
		var goods_cost = amount * unit_price
		var shipping_fee = max(1, int(ceil(float(goods_cost) * 0.10)))
		var total_cost = goods_cost + shipping_fee
		add_detail.call("استان فروشنده: %s" % city.get("name", "استان"))
		add_detail.call("کالای پیشنهادی: %s" % resource.get("name", "کالا"))
		add_detail.call("مقدار: %d واحد | قیمت هر واحد: %d سکه" % [amount, unit_price])
		add_detail.call("هزینه کالا: %d سکه | کرایه حمل: %d سکه" % [goods_cost, shipping_fee])
		add_detail.call("مبلغ نهایی: %d سکه | پول آزاد: %d سکه" % [total_cost, game.get_available_money()])
		add_detail.call("فضای خالی انبار: %d واحد | زمان حمل: %d روز" % [game.get_free_storage(), int(city.get("travel_days", 1))])
		if game.get_free_storage() < amount or game.get_available_money() < total_cost:
			dialog.get_ok_button().disabled = true
			add_detail.call("برای تأیید، پول آزاد یا ظرفیت انبار کافی نیست.")
	var reject_button = Button.new()
	reject_button.text = "رد پیشنهاد"
	reject_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	reject_button.pressed.connect(func():
		dialog.hide()
		dialog.queue_free()
		respond_to_trade_proposal(proposal_id, false)
	)
	layout.add_child(reject_button)
	dialog.add_child(layout)
	dialog.confirmed.connect(func():
		dialog.queue_free()
		respond_to_trade_proposal(proposal_id, true)
	)
	get_tree().root.add_child(dialog)
	dialog.popup_centered(Vector2i(390, 350))


func respond_to_trade_proposal(proposal_id, accept):
	var result = game.respond_trade_proposal(proposal_id, accept)
	show_page("commerce")
	_show_message(result.message)


func export_from_slider(city_id, resource_id, slider):
	export_to_city(city_id, resource_id, int(round(slider.value)))

func import_from_slider(city_id, resource_id, slider):
	import_from_city(city_id, resource_id, int(round(slider.value)))


func toggle_current_district(district_id):
	var key = str(district_id)
	var was_expanded = bool(current_district_expanded.get(key, false))
	for existing_key in current_district_expanded.keys():
		current_district_expanded[existing_key] = false
	current_district_expanded[key] = not was_expanded
	show_page("buildings")

func go_to_mission_target(mission_id):
	var target_page = "home"
	# Mission navigation must not inherit a stale construction group/category
	# from the last page the player visited.
	selected_building_group = ""
	selected_building_category = ""
	mission_target_building_id = ""
	mission_target_building_button = null
	match str(mission_id):
		"daily_build":
			target_page = "buildings"
		"daily_land":
			# Land purchases are managed in City Development.
			target_page = "city_development"
		"daily_hire", "daily_population", "daily_satisfaction":
			target_page = "citizens"
		"daily_export":
			target_page = "transport"
		"daily_profit":
			target_page = "buildings"
			selected_building_category = "کسب‌وکارها"
		"daily_day":
			target_page = "home"
		"buy_land_tutorial":
			# Land expansion belongs to City Development, not Transport/Roads.
			target_page = "city_development"
		"build_house_tutorial":
			target_page = "buildings"
			selected_building_category = "خانه‌ها"
		"build_farm_tutorial", "side_fishing_dock":
			target_page = "buildings"
			selected_building_category = "کشاورزی"
		"hire_worker_tutorial", "population_tutorial", "side_population":
			target_page = "citizens"
		"market_tutorial", "side_grocery", "side_bakery", "side_restaurant", "side_office", "side_fish_market":
			target_page = "buildings"
			selected_building_category = "کسب‌وکارها"
		"transport_tutorial":
			target_page = "buildings"
			selected_building_category = "حمل‌ونقل"
		"level_tutorial", "main_level_five":
			target_page = "home"
		"main_city_bank", "main_central_bank", "side_reserve", "side_loan_paid", "side_bank":
			target_page = "bank"
		"side_private_tax":
			target_page = "private_economy"
		"side_export_eight":
			target_page = "transport"
		"side_collect_profit":
			target_page = "buildings"
			selected_building_category = "کسب‌وکارها"
		"side_positive_cashflow":
			target_page = "report"
			report_filter_category = "finance"
		"side_high_satisfaction":
			target_page = "citizens"
		"side_expand_districts":
			target_page = "buildings"
		"main_storage":
			target_page = "buildings"
			selected_building_category = "انبارها"
		"main_water", "main_power", "main_school", "main_clinic", "side_water", "side_power", "side_school", "side_clinic", "side_sewage", "side_waste", "side_hospital", "side_police", "side_fire":
			target_page = "buildings"
			selected_building_category = "خدمات شهری"
		"main_wood", "main_sawmill", "main_carpenter", "side_wood", "side_sawmill", "side_carpenter", "side_fish_processing":
			target_page = "buildings"
			selected_building_category = "کارخانه‌ها"
		"main_stone", "side_stone_mine", "side_iron_mine":
			target_page = "buildings"
			selected_building_category = "معادن"
		"side_park", "side_playground", "side_sports", "side_cultural":
			target_page = "buildings"
			selected_building_category = "تفریح و فرهنگ"
		_:
			target_page = "home"

	# مأموریت‌های ساخت‌وساز را به کارت دقیق همان ساختمان هدایت کن.
	match str(mission_id):
		"build_house_tutorial": mission_target_building_id = "small_house"
		"main_storage": mission_target_building_id = "medium_warehouse"
		"transport_tutorial": mission_target_building_id = "transport_depot"
		"build_farm_tutorial": mission_target_building_id = "farm"
		"market_tutorial": mission_target_building_id = "mineral_market"
		"main_water", "side_water": mission_target_building_id = "water_tower"
		"main_power", "side_power": mission_target_building_id = "power_station"
		"main_school", "side_school": mission_target_building_id = "school"
		"main_clinic", "side_clinic": mission_target_building_id = "clinic"
		"main_wood", "side_wood": mission_target_building_id = "woodcutter"
		"main_stone", "side_stone_mine": mission_target_building_id = "stone_mine"
		"main_sawmill", "side_sawmill": mission_target_building_id = "sawmill"
		"main_carpenter", "side_carpenter": mission_target_building_id = "carpenter"
		"main_city_bank", "side_bank": mission_target_building_id = "municipal_bank"
		"main_central_bank": mission_target_building_id = "central_bank"
		"side_sewage": mission_target_building_id = "sewage_plant"
		"side_waste": mission_target_building_id = "waste_facility"
		"side_park": mission_target_building_id = "small_park"
		"side_playground": mission_target_building_id = "playground"
		"side_sports": mission_target_building_id = "sports_center"
		"side_hospital": mission_target_building_id = "hospital"
		"side_police": mission_target_building_id = "police_station"
		"side_fire": mission_target_building_id = "fire_station"
		"side_university": mission_target_building_id = "university"
		"side_cultural": mission_target_building_id = "cultural_center"
		"side_iron_mine": mission_target_building_id = "iron_mine"
		"side_fishing_dock": mission_target_building_id = "fishing_dock"
		"side_fish_market": mission_target_building_id = "fish_market"
		"side_fish_processing": mission_target_building_id = "fish_processing_plant"
		"side_grocery": mission_target_building_id = "grocery_store"
		"side_bakery": mission_target_building_id = "bakery"
		"side_restaurant": mission_target_building_id = "restaurant"
		"side_office": mission_target_building_id = "office"

	if mission_target_building_id != "":
		target_page = "buildings"
		var target_definition = game.get_building_definitions().get(mission_target_building_id, {})
		selected_building_category = "ماهیگیری" if mission_target_building_id in ["fish_lake", "fishing_dock", "fish_market", "fish_processing_plant"] else str(target_definition.get("category", ""))
	if target_page == "buildings":
		if selected_building_category == "خانه‌ها":
			selected_building_group = "مسکونی"
		elif selected_building_category == "انبارها":
			selected_building_group = "انبارها"
		elif selected_building_category in ["کشاورزی","ماهیگیری","معادن","کارخانه‌ها","کسب‌وکارها"]:
			selected_building_group = "اقتصادی"
		elif selected_building_category == "حمل‌ونقل":
			selected_building_group = "حمل‌ونقل"
		elif selected_building_category in ["خدمات شهری","تفریح و فرهنگ"]:
			selected_building_group = "عمومی"
		elif selected_building_category == "":
			selected_building_group = ""
	show_page(target_page)
	if game_scroll_container != null and is_instance_valid(game_scroll_container):
		game_scroll_container.scroll_vertical = 0
		if mission_target_building_id != "":
			call_deferred("_scroll_to_mission_target_building")
	_show_message("به ساختمان موردنیاز این مأموریت رفتی.")

func _scroll_to_mission_target_building():
	if game_scroll_container == null or not is_instance_valid(game_scroll_container):
		return
	if mission_target_building_button == null or not is_instance_valid(mission_target_building_button):
		return
	var target_y = mission_target_building_button.get_global_position().y - game_scroll_container.get_global_position().y + game_scroll_container.scroll_vertical
	game_scroll_container.scroll_vertical = max(0, int(target_y - 24))

func claim_login_reward():
	var result = game.claim_login_reward()
	if bool(result.get("ok", false)):
		audio_manager.play_sfx("reward")
	_close_daily_reward_calendar()
	show_page(current_page)
	_show_message(str(result.message))

func resolve_resident_request(request_id, accepted):
	var result = game.resolve_resident_request(int(request_id),bool(accepted))
	show_page("citizens")
	_show_message(str(result.message))

func go_to_report_solution(issue_key, service_need):
	var building_id = ""
	match str(issue_key):
		"unemployed", "low_wallet":
			building_id = "office"
	match str(service_need):
		"food": building_id = "grocery_store"
		"water": building_id = "water_tower"
		"power": building_id = "power_station"
		"health": building_id = "clinic"
		"education": building_id = "school"
		"safety": building_id = "police_station"
		"leisure": building_id = "small_park"
		"sanitation": building_id = "waste_facility"
	if building_id == "":
		_show_message("برای این گزارش هنوز ساختمان مشخصی تعریف نشده است.")
		return
	var definition = game.get_building_definitions().get(building_id, {})
	if definition.is_empty():
		_show_message("ساختمان پیشنهادی این گزارش در فهرست ساخت‌وساز پیدا نشد.")
		return
	mission_target_building_id = building_id
	selected_building_category = str(definition.get("category", ""))
	if selected_building_category == "خانه‌ها":
		selected_building_group = "مسکونی"
	elif selected_building_category == "انبارها":
		selected_building_group = "انبارها"
	elif selected_building_category in ["کشاورزی", "ماهیگیری", "معادن", "کارخانه‌ها", "کسب‌وکارها"]:
		selected_building_group = "اقتصادی"
	else:
		selected_building_group = "عمومی"
	show_page("buildings")
	if game_scroll_container != null and is_instance_valid(game_scroll_container):
		game_scroll_container.scroll_vertical = 0
		call_deferred("_scroll_to_mission_target_building")
	_show_message("ساختمان پیشنهادی برای حل مشکل شهروندان را باز کردم.")

func go_to_resident_request_building(building_id):
	var definition = game.get_building_definitions().get(str(building_id),{})
	selected_building_category = str(definition.get("category","خدمات شهری"))
	if selected_building_category == "خانه‌ها":
		selected_building_group = "مسکونی"
	elif selected_building_category == "انبارها":
		selected_building_group = "انبارها"
	elif selected_building_category in ["کشاورزی","ماهیگیری","معادن","کارخانه‌ها","کسب‌وکارها"]:
		selected_building_group = "اقتصادی"
	else:
		selected_building_group = "عمومی"
	show_page("buildings")
	_show_message("دسته ساختمان پیشنهادی شهروندان باز شد.")


func resolve_city_decision(option_id):
	var result = game.resolve_city_decision(str(option_id))
	show_page("home")
	_show_message(str(result.message))


func claim_weekly_challenge():
	var result = game.claim_weekly_challenge()
	if bool(result.get("ok", false)):
		audio_manager.play_sfx("reward")
	show_page("progress")
	_show_message(str(result.message))

func _add_daily_claim_button(parent, mission_id):
	var claim_button = Button.new()
	claim_button.text = PersianText.reshaper("🎁 دریافت جایزه")
	claim_button.custom_minimum_size = Vector2(0, 48 if get_viewport_rect().size.x < 900 else 42)
	claim_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_apply_font(claim_button, 17)
	_style_button(claim_button, false)
	claim_button.connect("pressed", Callable(self, "claim_daily_mission").bind(mission_id))
	parent.add_child(claim_button)

func claim_daily_mission(mission_id):
	var result = game.claim_daily_mission(str(mission_id))
	if bool(result.get("ok", false)):
		audio_manager.play_sfx("reward")
	show_page("missions")
	_show_message(result.message)

func claim_mission(index):
	var result = game.claim_mission(index)
	if bool(result.get("ok", false)):
		audio_manager.play_sfx("reward")
	show_page("missions")
	_show_message(result.message)

func speed_up_construction(construction_index):
	var result = game.speed_up_construction(int(construction_index))
	show_page("buildings")
	_show_message(str(result.get("message", "")))
	if bool(result.get("ok", false)):
		audio_manager.play_sfx("construction")


func save_now():
	var ok = game.save_game()
	_show_message("شهر ذخیره شد." if ok else "ذخیره‌سازی ناموفق بود.")

func select_map_district(district_id):
	selected_map_district_id = str(district_id)
	selected_map_building_data = {}
	show_page("map")
	call_deferred("_scroll_map_selection_into_view", "SelectedDistrictDetails")


func select_map_building(building_data):
	selected_map_building_data = building_data.duplicate(true) if building_data is Dictionary else {}
	selected_map_district_id = str(selected_map_building_data.get("district_id", selected_map_district_id))
	show_page("map")
	call_deferred("_scroll_map_selection_into_view", "SelectedMapBuildingDetails")


func clear_selected_map_building():
	selected_map_building_data = {}
	show_page("map")


func _scroll_map_selection_into_view(target_name):
	if game_scroll_container == null or not is_instance_valid(game_scroll_container):
		return
	await get_tree().process_frame
	await get_tree().process_frame
	var target = content.find_child(str(target_name), true, false)
	if target == null or not is_instance_valid(target):
		return
	var viewport_rect = game_scroll_container.get_global_rect()
	var target_rect = target.get_global_rect()
	var desired_scroll = game_scroll_container.scroll_vertical
	if target_rect.position.y < viewport_rect.position.y + 12.0:
		desired_scroll -= viewport_rect.position.y + 12.0 - target_rect.position.y
	elif target_rect.end.y > viewport_rect.end.y - 12.0:
		desired_scroll += target_rect.end.y - viewport_rect.end.y + 12.0
	var scroll_bar = game_scroll_container.get_v_scroll_bar()
	var max_scroll = max(0.0, scroll_bar.max_value - scroll_bar.page)
	game_scroll_container.scroll_vertical = int(clamp(desired_scroll, 0.0, max_scroll))
