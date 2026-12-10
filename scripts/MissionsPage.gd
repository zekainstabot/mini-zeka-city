extends RefCounted

# Gives mission actions a distinct green treatment so they stand apart from blue navigation tabs.
static func _style_mission_action_button(owner, button):
	# Navigation means "continue", not "completed": use blue.
	owner._style_button(button, false)
	var normal = StyleBoxFlat.new()
	normal.bg_color = Color("#1e40af")
	normal.border_color = Color("#60a5fa")
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(12)
	var hover = StyleBoxFlat.new()
	hover.bg_color = Color("#1d4ed8")
	hover.border_color = Color("#93c5fd")
	hover.set_border_width_all(1)
	hover.set_corner_radius_all(12)
	var pressed = StyleBoxFlat.new()
	pressed.bg_color = Color("#1e3a8a")
	pressed.border_color = Color("#3b82f6")
	pressed.set_border_width_all(1)
	pressed.set_corner_radius_all(12)
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("focus", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_color_override("font_color", Color("#ffffff"))
	button.add_theme_color_override("font_color_hover", Color("#ffffff"))
	button.add_theme_color_override("font_color_pressed", Color("#ffffff"))

static func _style_mission_claim_button(owner, button):
	# Gold clearly marks a reward that is ready to collect.
	owner._style_button(button, false)
	var normal = StyleBoxFlat.new()
	normal.bg_color = Color("#92400e")
	normal.border_color = Color("#fbbf24")
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(12)
	var hover = StyleBoxFlat.new()
	hover.bg_color = Color("#b45309")
	hover.border_color = Color("#fde68a")
	hover.set_border_width_all(1)
	hover.set_corner_radius_all(12)
	var pressed = StyleBoxFlat.new()
	pressed.bg_color = Color("#78350f")
	pressed.border_color = Color("#f59e0b")
	pressed.set_border_width_all(1)
	pressed.set_corner_radius_all(12)
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("focus", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_color_override("font_color", Color("#ffffff"))
	button.add_theme_color_override("font_color_hover", Color("#ffffff"))
	button.add_theme_color_override("font_color_pressed", Color("#ffffff"))

# Builds daily, main, and side missions plus city service overview.
static func build(owner, s):
	var game = owner.game
	owner._add_progress_missions_tabs("missions")
	var mission_section_divider = HSeparator.new()
	mission_section_divider.add_theme_constant_override("separation", 8)
	owner.content.add_child(mission_section_divider)
	var mission_list = game.get_missions()
	var main_total = 0
	var main_claimed = 0
	var side_total = 0
	var side_claimed = 0
	for definition in game.MISSION_DEFINITIONS:
		if bool(definition.get("legacy", false)):
			continue
		if str(definition.get("type","main")) == "side":
			side_total += 1
		else:
			main_total += 1
	for saved_mission in mission_list:
		var saved_type = "main"
		var saved_legacy = false
		for definition in game.MISSION_DEFINITIONS:
			if str(definition.id) == str(saved_mission.get("id","")):
				saved_type = str(definition.get("type","main"))
				saved_legacy = bool(definition.get("legacy", false))
				break
		if bool(saved_mission.get("claimed",false)) and not saved_legacy:
			if saved_type == "side":
				side_claimed += 1
			else:
				main_claimed += 1
	owner._add_label("🎯 مأموریت‌های شهر", 23)
	owner._add_label("اصلی: %d از %d تکمیل‌شده   |   فرعی: %d از %d تکمیل‌شده" % [main_claimed,main_total,side_claimed,side_total],17)
	var summary_panel = PanelContainer.new()
	var summary_style = StyleBoxFlat.new()
	summary_style.bg_color = Color("#172b3f")
	summary_style.border_color = Color("#38bdf8")
	summary_style.set_border_width_all(2)
	summary_style.set_corner_radius_all(12)
	summary_style.content_margin_left = 14
	summary_style.content_margin_right = 14
	summary_style.content_margin_top = 10
	summary_style.content_margin_bottom = 10
	summary_panel.add_theme_stylebox_override("panel", summary_style)
	summary_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	owner.content.add_child(summary_panel)
	var summary_body = VBoxContainer.new()
	summary_body.add_theme_constant_override("separation", 8)
	summary_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	summary_panel.add_child(summary_body)
	var total_claimed = main_claimed + side_claimed
	var total_missions = main_total + side_total
	var summary_label = Label.new()
	summary_label.text = owner.PersianText.reshaper("%d مأموریت انجام شده" % total_claimed)
	summary_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	summary_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	summary_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	owner._apply_font(summary_label, 19)
	summary_label.add_theme_color_override("font_color", Color("#ffffff"))
	summary_body.add_child(summary_label)
	var summary_detail = Label.new()
	summary_detail.text = owner.PersianText.reshaper("از مجموع %d مأموریت بازی، شامل مراحل آینده" % total_missions)
	summary_detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	summary_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	summary_detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	owner._apply_font(summary_detail, 14)
	summary_detail.add_theme_color_override("font_color", Color("#bfdbfe"))
	summary_body.add_child(summary_detail)
	var overall_progress = ProgressBar.new()
	overall_progress.min_value = 0
	overall_progress.max_value = max(1, total_missions)
	overall_progress.value = clamp(total_claimed, 0, total_missions)
	overall_progress.show_percentage = false
	overall_progress.custom_minimum_size = Vector2(0, 16)
	overall_progress.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var overall_fill = StyleBoxFlat.new()
	overall_fill.bg_color = Color("#22c55e")
	overall_fill.set_corner_radius_all(8)
	overall_progress.add_theme_stylebox_override("fill", overall_fill)
	var overall_bg = StyleBoxFlat.new()
	overall_bg.bg_color = Color("#405b78")
	overall_bg.set_corner_radius_all(8)
	overall_progress.add_theme_stylebox_override("background", overall_bg)
	summary_body.add_child(overall_progress)
	var visible_missions = 0
	var visible_side_missions = 0
	var visible_legacy_missions = 0
	var last_mission_type = ""
	for mission_index in range(mission_list.size()):
		var mission = mission_list[mission_index]
		var definition = {}
		for item in game.MISSION_DEFINITIONS:
			if str(item.id) == str(mission.get("id", "")):
				definition = item
				break
		if definition.is_empty():
			continue
		var is_legacy_mission = bool(definition.get("legacy", false))
		var mission_is_claimed = bool(mission.get("claimed", false))
		var mission_is_unlocked = bool(mission.get("unlocked", false))
		# Claimed missions disappear; future locked missions stay hidden.
		# Only pending legacy rewards remain visible for old save files.
		if is_legacy_mission:
			if mission_is_claimed or not bool(mission.get("completed", false)):
				continue
		elif mission_is_claimed or not mission_is_unlocked:
			continue
		var mission_type = "legacy" if is_legacy_mission else str(definition.get("type","main"))
		# Show exactly one currently eligible mission in each track. Once it is
		# claimed, the next unlocked mission becomes the visible one.
		if mission_type == "main":
			if visible_missions >= 1:
				continue
			visible_missions += 1
		elif mission_type == "side":
			if visible_side_missions >= 1:
				continue
			visible_side_missions += 1
		elif mission_type == "legacy":
			if visible_legacy_missions >= 1:
				continue
			visible_legacy_missions += 1
		if mission_type != last_mission_type:
			last_mission_type = mission_type
			if mission_type == "legacy":
				owner._add_label("🎁 پاداش‌های باقی‌مانده از نسخه قبلی", 21)
				owner._add_label("اگر در نسخه قبلی مأموریتی را کامل کرده بودی اما جایزه‌اش را نگرفته بودی، اینجا هنوز قابل دریافت است.",15)
			elif mission_type == "main":
				owner._add_label("📘 مأموریت‌های اصلی", 21)
			else:
				owner._add_label("⭐ مأموریت‌های فرعی", 21)
		var is_claimed = bool(mission.get("claimed", false))
		var is_completed = bool(mission.get("completed", false))
		var card = PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.custom_minimum_size = Vector2(0, 0)
		card.clip_contents = false
		var card_style = StyleBoxFlat.new()
		card_style.bg_color = Color("#173b32") if is_claimed else (Color("#493719") if is_completed else Color("#202b3b"))
		card_style.border_color = Color("#4ade80") if is_claimed else (Color("#fbbf24") if is_completed else Color("#64748b"))
		card_style.set_border_width_all(2)
		card_style.set_corner_radius_all(12)
		card_style.content_margin_left = 0
		card_style.content_margin_right = 0
		card_style.content_margin_top = 0
		card_style.content_margin_bottom = 0
		card.add_theme_stylebox_override("panel", card_style)
		owner.content.add_child(card)
		var card_margin = MarginContainer.new()
		card_margin.add_theme_constant_override("margin_left", 14)
		card_margin.add_theme_constant_override("margin_right", 14)
		card_margin.add_theme_constant_override("margin_top", 12)
		card_margin.add_theme_constant_override("margin_bottom", 12)
		card_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_child(card_margin)
		var card_body = VBoxContainer.new()
		card_body.add_theme_constant_override("separation", 7)
		card_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card_body.clip_contents = false
		card_margin.add_child(card_body)
		var is_unlocked = bool(mission.get("unlocked", false))
		var status_text = "✓ جایزه دریافت شده" if is_claimed else ("🎁 جایزه آماده دریافت" if is_completed else ("● در حال انجام" if is_unlocked else "🔒 پس از تکمیل مرحله قبلی باز می‌شود"))
		var title_row = HBoxContainer.new()
		title_row.add_theme_constant_override("separation", 8)
		card_body.add_child(title_row)
		var title_label = Label.new()
		title_label.text = owner.PersianText.reshaper(str(definition.title))
		title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		title_label.clip_text = false
		title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		title_label.custom_minimum_size = Vector2.ZERO
		title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		owner._apply_font(title_label, 19)
		title_label.add_theme_color_override("font_color", Color("#86efac") if is_claimed else (Color("#fde68a") if is_completed else Color("#ffffff")))
		title_row.add_child(title_label)
		var status_label = Label.new()
		status_label.text = owner.PersianText.reshaper(status_text)
		status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		status_label.clip_text = false
		status_label.custom_minimum_size = Vector2.ZERO
		status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		owner._apply_font(status_label, 16)
		status_label.add_theme_color_override("font_color", Color("#86efac") if is_claimed else (Color("#fde68a") if is_completed else Color("#cbd5e1")))
		card_body.add_child(status_label)
		var description_label = Label.new()
		description_label.text = owner.PersianText.reshaper(str(definition.description))
		description_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		description_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		description_label.clip_text = false
		description_label.custom_minimum_size = Vector2.ZERO
		description_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		owner._apply_font(description_label, 17)
		description_label.add_theme_color_override("font_color", Color("#f8fafc"))
		card_body.add_child(description_label)
		if str(mission.get("id", "")) == "side_reserve":
			var reserve_goal = max(0, int(definition.get("goal", 15000)))
			var reserve_balance = max(0, int(game.state.get("money", 0)))
			var reserve_remaining = max(0, reserve_goal - reserve_balance)
			var reserve_hint = Label.new()
			if reserve_remaining > 0:
				reserve_hint.text = owner.PersianText.reshaper("(نیاز به %s سکه دیگر)" % [str(reserve_remaining)])
			else:
				reserve_hint.text = owner.PersianText.reshaper("✓ موجودی هدف تأمین شده است")
			reserve_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			reserve_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			reserve_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			owner._apply_font(reserve_hint, 14)
			reserve_hint.add_theme_color_override("font_color", Color("#fbbf24") if reserve_remaining > 0 else Color("#86efac"))
			card_body.add_child(reserve_hint)
		var current_progress = int(mission.get("progress", 0))
		var target_progress = max(1, int(definition.goal))
		var progress_label = Label.new()
		progress_label.text = owner.PersianText.reshaper("پیشرفت: %d از %d     |     پاداش: %d سکه + %d تجربه" % [current_progress, target_progress, int(definition.reward), int(definition.get("xp",0))])
		progress_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		progress_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		progress_label.clip_text = false
		progress_label.custom_minimum_size = Vector2.ZERO
		progress_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		owner._apply_font(progress_label, 16)
		progress_label.add_theme_color_override("font_color", Color("#bae6fd"))
		card_body.add_child(progress_label)
		var mission_progress = ProgressBar.new()
		mission_progress.min_value = 0
		mission_progress.max_value = target_progress
		mission_progress.value = clamp(current_progress, 0, target_progress)
		mission_progress.show_percentage = false
		mission_progress.custom_minimum_size = Vector2(0, 12)
		mission_progress.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var mission_fill = StyleBoxFlat.new()
		mission_fill.bg_color = Color("#22c55e") if is_completed else Color("#38bdf8")
		mission_fill.set_corner_radius_all(6)
		mission_progress.add_theme_stylebox_override("fill", mission_fill)
		var mission_bg = StyleBoxFlat.new()
		# Keep zero-progress missions visibly active: use a soft blue track instead of flat grey.
		mission_bg.bg_color = Color("#405b78")
		mission_bg.set_corner_radius_all(7)
		mission_progress.custom_minimum_size = Vector2(0, 14)
		mission_progress.add_theme_stylebox_override("background", mission_bg)
		card_body.add_child(mission_progress)
		if not is_claimed:
			var hint_label = Label.new()
			hint_label.text = owner.PersianText.reshaper("راهنما: " + str(definition.get("hint", "از بخش‌های شهر هدف را دنبال کن.")))
			hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			hint_label.clip_text = false
			hint_label.custom_minimum_size = Vector2.ZERO
			hint_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			owner._apply_font(hint_label, 16)
			hint_label.add_theme_color_override("font_color", Color("#cbd5e1"))
			card_body.add_child(hint_label)
		if is_completed and not is_claimed:
			# Once the mission is complete, replace navigation with the reward action.
			var claim_button = Button.new()
			claim_button.text = owner.PersianText.reshaper("🎁 دریافت")
			claim_button.custom_minimum_size = Vector2(0, 42 if owner.get_viewport_rect().size.x < 900 else 36)
			claim_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			claim_button.alignment = HORIZONTAL_ALIGNMENT_CENTER
			claim_button.text_direction = Control.TEXT_DIRECTION_RTL
			owner._apply_font(claim_button, 16)
			_style_mission_claim_button(owner, claim_button)
			claim_button.connect("pressed", Callable(owner, "claim_mission").bind(mission_index))
			card_body.add_child(claim_button)
		else:
			# Keep the navigation action available only while the mission is in progress.
			var go_button = Button.new()
			var navigation_label = "رفتن به بخش مربوط ←"
			match str(mission.get("id", "")):
				"side_export_eight":
					navigation_label = "رفتن به پایانه تجارت ←"
				"side_reserve":
					navigation_label = "رفتن به بانک ←"
			go_button.text = owner.PersianText.reshaper(navigation_label)
			go_button.custom_minimum_size = Vector2(0, 50 if owner.get_viewport_rect().size.x < 900 else 44)
			go_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			go_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			go_button.autowrap_mode = TextServer.AUTOWRAP_OFF
			owner._apply_font(go_button, 17 if owner.get_viewport_rect().size.x < 900 else 16)
			go_button.alignment = HORIZONTAL_ALIGNMENT_CENTER
			go_button.text_direction = Control.TEXT_DIRECTION_RTL
			_style_mission_action_button(owner, go_button)
			go_button.connect("pressed", Callable(owner, "go_to_mission_target").bind(str(mission.get("id", ""))))
			card_body.add_child(go_button)
	if visible_missions == 0:
		owner._add_label("آموزش هنوز شروع نشده است؛ بازی را ادامه بده.", 17)

	# Daily missions follow the main and side mission tracks.
	owner._add_label("📅 مأموریت‌های روزانه", 23)
	owner._add_label("هر روز سه هدف تازه برای توسعه شهر؛ پیشرفت و جایزه‌ها جدا از مأموریت‌های اصلی ذخیره می‌شوند.", 16)
	var shown_daily_mission = false
	for daily_mission in game.get_daily_missions():
		if bool(daily_mission.get("claimed", false)):
			continue
		# Display only the first unclaimed daily mission, whether active or ready.
		if shown_daily_mission:
			continue
		shown_daily_mission = true
		var daily_card = PanelContainer.new()
		daily_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var daily_style = StyleBoxFlat.new()
		var daily_done = int(daily_mission.progress) >= int(daily_mission.goal)
		daily_style.bg_color = Color("#493719") if daily_done and not bool(daily_mission.claimed) else Color("#202b3b")
		daily_style.border_color = Color("#fbbf24") if daily_done and not bool(daily_mission.claimed) else Color("#64748b")
		daily_style.set_border_width_all(2)
		daily_style.set_corner_radius_all(10)
		daily_style.content_margin_left = 12
		daily_style.content_margin_right = 12
		daily_style.content_margin_top = 10
		daily_style.content_margin_bottom = 10
		daily_card.add_theme_stylebox_override("panel", daily_style)
		owner.content.add_child(daily_card)
		var daily_body = VBoxContainer.new()
		daily_body.add_theme_constant_override("separation", 5)
		daily_card.add_child(daily_body)
		var daily_title = Label.new()
		daily_title.text = owner.PersianText.reshaper(str(daily_mission.title))
		daily_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		daily_title.text_direction = Control.TEXT_DIRECTION_RTL
		daily_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		owner._apply_font(daily_title, 18)
		daily_title.add_theme_color_override("font_color", Color("#fde68a") if daily_done else Color("#ffffff"))
		daily_body.add_child(daily_title)
		var daily_desc = Label.new()
		daily_desc.text = owner.PersianText.reshaper(str(daily_mission.description))
		daily_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		daily_desc.text_direction = Control.TEXT_DIRECTION_RTL
		daily_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		owner._apply_font(daily_desc, 16)
		daily_desc.add_theme_color_override("font_color", Color("#dbeafe"))
		daily_body.add_child(daily_desc)
		var daily_progress = Label.new()
		daily_progress.text = owner.PersianText.reshaper("پیشرفت: %d از %d  |  جایزه: %d سکه + %d تجربه" % [int(daily_mission.progress), int(daily_mission.goal), int(daily_mission.reward), int(daily_mission.xp)])
		daily_progress.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		daily_progress.text_direction = Control.TEXT_DIRECTION_RTL
		daily_progress.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		owner._apply_font(daily_progress, 15)
		daily_body.add_child(daily_progress)
		if bool(daily_mission.claimed):
			var daily_status = Label.new()
			daily_status.text = owner.PersianText.reshaper("✓ جایزه امروز دریافت شده")
			daily_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			owner._apply_font(daily_status, 16)
			daily_status.add_theme_color_override("font_color", Color("#86efac"))
			daily_body.add_child(daily_status)
		elif daily_done:
			owner._add_daily_claim_button(daily_body, str(daily_mission.id))
		else:
			var daily_go_button = Button.new()
			daily_go_button.text = owner.PersianText.reshaper("رفتن به شهر ←")
			daily_go_button.custom_minimum_size = Vector2(132 if owner.get_viewport_rect().size.x < 900 else 144, 42 if owner.get_viewport_rect().size.x < 900 else 38)
			daily_go_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			owner._apply_font(daily_go_button, 17)
			_style_mission_action_button(owner, daily_go_button)
			daily_go_button.connect("pressed", Callable(owner, "go_to_mission_target").bind(str(daily_mission.id)))
			daily_body.add_child(daily_go_button)
			var daily_waiting = Label.new()
			daily_waiting.text = owner.PersianText.reshaper("● در حال انجام")
			daily_waiting.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			owner._apply_font(daily_waiting, 15)
			daily_waiting.add_theme_color_override("font_color", Color("#cbd5e1"))
			daily_body.add_child(daily_waiting)

