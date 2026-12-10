extends RefCounted

# Owns audio and device-orientation settings actions. Main.gd keeps thin
# callback adapters so existing pages and signal connections remain stable.

static func open_audio_settings(owner):
	owner.game_paused = true
	if owner.menu_overlay != null:
		owner.menu_overlay.visible = false
	if owner.menu_panel != null:
		owner.menu_panel.visible = false
	owner.show_page("audio")

static func open_game_settings(owner):
	owner.game_paused = true
	if owner.menu_overlay != null:
		owner.menu_overlay.visible = false
	if owner.menu_panel != null:
		owner.menu_panel.visible = false
	owner.show_page("settings")

static func apply_screen_orientation(_owner, mode):
	if OS.get_name() not in ["Android", "iOS"]:
		return
	match str(mode):
		"auto":
			DisplayServer.screen_set_orientation(DisplayServer.SCREEN_SENSOR)
		"portrait":
			DisplayServer.screen_set_orientation(DisplayServer.SCREEN_PORTRAIT)
		_:
			DisplayServer.screen_set_orientation(DisplayServer.SCREEN_LANDSCAPE)

static func set_screen_orientation(owner, mode):
	var selected_mode = str(mode)
	if selected_mode not in ["auto", "portrait", "landscape"]:
		selected_mode = "auto"
	owner.game.state["screen_orientation"] = selected_mode
	owner.game.save_game()
	apply_screen_orientation(owner, selected_mode)
	owner.show_page("settings")

static func toggle_music_enabled(owner):
	owner.audio_manager.set_music_enabled(not owner.audio_manager.is_music_enabled())
	owner.show_page("audio")

static func toggle_effects_enabled(owner):
	owner.audio_manager.set_effects_enabled(not owner.audio_manager.is_effects_enabled())
	owner.show_page("audio")

static func toggle_environment_enabled(owner):
	owner.audio_manager.set_environment_enabled(not owner.audio_manager.is_environment_enabled())
	owner.show_page("audio")

static func set_environment_mode(owner, mode):
	owner.audio_manager.set_environment_mode(str(mode))
	owner.show_page("audio")

static func preview_city_sound(owner, kind):
	owner.audio_manager.play_sfx(str(kind))

static func add_audio_slider(owner, kind):
	var slider = HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.05
	slider.custom_minimum_size = Vector2(0, 42)
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if kind == "music":
		slider.value = owner.audio_manager.get_music_volume()
		slider.connect("value_changed", Callable(owner, "_on_music_volume_changed"))
	elif kind == "environment":
		slider.value = owner.audio_manager.get_environment_volume()
		slider.connect("value_changed", Callable(owner, "_on_environment_volume_changed"))
	else:
		slider.value = owner.audio_manager.get_effects_volume()
		slider.connect("value_changed", Callable(owner, "_on_effects_volume_changed"))
	owner.content.add_child(slider)

static func on_music_volume_changed(owner, value):
	owner.audio_manager.set_music_volume(value)

static func on_effects_volume_changed(owner, value):
	owner.audio_manager.set_effects_volume(value)

static func on_environment_volume_changed(owner, value):
	owner.audio_manager.set_environment_volume(value)
