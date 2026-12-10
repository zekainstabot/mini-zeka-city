extends RefCounted

# Builds the city overview, status cards, and home actions.
static func build(owner, s):
	var game = owner.game
	owner._add_label("وضعیت کلی شهر", 22)
	owner._show_welcome_mission_hint()
	_add_city_overview_panel(owner, s)
	_add_city_story_panel(owner, s)
	var swipe_guide = owner._add_label("برای دیدن نقشه به راست بکشید و برای برگشت به منوی اصلی به چپ بکشید", 20)
	swipe_guide.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	swipe_guide.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	var pending_decision = game.get_pending_city_decision()
	if not pending_decision.is_empty():
		owner._add_label("⚖️ تصمیم مهم شهروندان",20)
		owner._add_label(str(pending_decision.get("title","تصمیم شهر")),18)
		owner._add_label(str(pending_decision.get("description","")),15)
		for decision_option in pending_decision.get("options", []):
			owner._add_button(str(decision_option.get("label","انتخاب")),owner,"resolve_city_decision",[str(decision_option.get("id",""))])
	var recent_city_events = s.get("city_event_history",[])
	if not recent_city_events.is_empty():
		var recent_event = recent_city_events[recent_city_events.size()-1]
		owner._add_label("🎲 آخرین اتفاق شهر | روز %d: %s" % [int(recent_event.get("day",s.day)),str(recent_event.get("title","رویداد"))],16)


	# Section details are rendered below the overview action cards.
	owner._add_home_services_panel(s)
	var brand_handle = owner._add_label("zekamediafa", 13)
	brand_handle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	brand_handle.add_theme_color_override("font_color", Color("#94a3b8"))

static func _add_city_overview_panel(owner, city_state):
	var panel = PanelContainer.new()
	panel.name = "HomeOverviewPanel"
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var style = StyleBoxFlat.new()
	style.bg_color = Color("#172b40")
	style.border_color = Color("#3b607d")
	style.set_border_width_all(1)
	style.set_corner_radius_all(14)
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	panel.add_theme_stylebox_override("panel", style)
	owner.content.add_child(panel)

	var body = VBoxContainer.new()
	body.add_theme_constant_override("separation", 10)
	panel.add_child(body)
	var heading = Label.new()
	heading.text = owner.PersianText.reshaper("نمای کلی شهر")
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	owner._apply_font(heading, 18)
	heading.add_theme_color_override("font_color", Color("#f8fafc"))
	body.add_child(heading)

	var grid = GridContainer.new()
	grid.name = "CityOverviewGrid"
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	body.add_child(grid)
	var employed = owner.game.get_employed_count()
	var unemployed = owner.game.get_unemployed_count()
	var satisfaction = int(city_state.get("satisfaction", 50))
	var municipal_daily_total = int(city_state.get("last_economy", {}).get("accepted_income", 0))
	_add_overview_metric(owner, grid, "👥 جمعیت", "%d نفر" % int(city_state.get("population", 0)), Color("#bfdbfe"))
	_add_workforce_metric(owner, grid, employed, unemployed)
	_add_satisfaction_metric(owner, grid, satisfaction)
	_add_reputation_metric(owner, grid, int(city_state.get("reputation", 50)))
	_add_municipal_income_metric(owner, grid, city_state.get("last_economy", {}), municipal_daily_total)
	_add_overview_action(owner, grid, "📋 گزارش‌ها و مشکلات شهر", "مشاهده گزارش‌ها و رسیدگی به مشکلات", "report", Color("#93c5fd"))
	_add_overview_action(owner, grid, "🏛️ شهرداری", "مدیریت خدمات و امور شهرداری", "municipality", Color("#fcd34d"))
	_add_overview_action(owner, grid, "🏢 اقتصاد خصوصی", "کسب‌وکارها و مشارکت شهروندان", "private_economy", Color("#86efac"))
	_add_overview_action(owner, grid, "🏙️ خدمات شهری", "وضعیت خدمات و زیرساخت‌های شهر", "toggle_home_city_details", Color("#fcd34d"))

	# Keep only the key weekly-event facts in the dashboard card; open the full details on tap.
	var weekly_event = owner.game.get_weekly_city_event()
	var event_days_left = int(weekly_event.get("days_remaining", 7))
	var event_countdown_text = "امروز آخرین روز" if event_days_left == 1 else "%d روز باقی‌مانده" % event_days_left
	var event_title = str(weekly_event.get("title", ""))
	var event_description = str(weekly_event.get("description", ""))
	var event_effect = str(weekly_event.get("effect", ""))
	var event_button = Button.new()
	event_button.name = "HomeWeeklyCityEvent"
	event_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	event_button.custom_minimum_size = Vector2(0, 82)
	event_button.text = owner.PersianText.reshaper("🌟 %s\n%s | ⏳ %s" % [event_title, event_effect, event_countdown_text])
	event_button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	event_button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	owner._apply_font(event_button, 14)
	owner._style_button(event_button, false)
	var event_button_style = StyleBoxFlat.new()
	event_button_style.bg_color = Color("#223b53")
	event_button_style.border_color = Color("#3b526a")
	event_button_style.set_border_width_all(1)
	event_button_style.set_corner_radius_all(10)
	event_button.add_theme_stylebox_override("normal", event_button_style)
	var event_hover_style = event_button_style.duplicate()
	event_hover_style.bg_color = Color("#2d4b68")
	event_button.add_theme_stylebox_override("hover", event_hover_style)
	event_button.add_theme_stylebox_override("focus", event_hover_style)
	event_button.pressed.connect(func():
		var details_dialog = AcceptDialog.new()
		details_dialog.name = "WeeklyCityEventDetails"
		details_dialog.title = owner.PersianText.reshaper("🌟 جزئیات رویداد هفته")
		details_dialog.dialog_text = owner.PersianText.reshaper("%s\n\nشرح رویداد: %s\n\nاثر رویداد: %s\n\n%s" % [
			event_title, event_description, event_effect, event_countdown_text
		])
		owner.add_child(details_dialog)
		details_dialog.confirmed.connect(details_dialog.queue_free)
		details_dialog.close_requested.connect(details_dialog.queue_free)
		details_dialog.popup_centered(Vector2i(440, 300))
	)
	grid.add_child(event_button)

static func _add_overview_action(owner, parent, title_text, description_text, target_page, accent_color):
	var button = Button.new()
	button.name = "HomeAction_" + str(target_page)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.custom_minimum_size = Vector2(0, 82)
	button.text = owner.PersianText.reshaper(str(title_text) + "\n" + str(description_text))
	button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	owner._apply_font(button, 14)
	owner._style_button(button, false)
	var style = StyleBoxFlat.new()
	style.bg_color = Color("#223b53")
	style.border_color = Color("#3b526a")
	style.set_border_width_all(1)
	style.set_corner_radius_all(10)
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 9
	style.content_margin_bottom = 9
	button.add_theme_stylebox_override("normal", style)
	var hover_style = style.duplicate()
	hover_style.bg_color = Color("#2D4B65")
	hover_style.shadow_color = Color(0, 0, 0, 0.28)
	hover_style.shadow_size = 5
	button.add_theme_stylebox_override("hover", hover_style)
	var pressed_style = hover_style.duplicate()
	pressed_style.bg_color = Color("#355875")
	button.add_theme_stylebox_override("pressed", pressed_style)
	button.add_theme_stylebox_override("focus", hover_style)
	button.add_theme_stylebox_override("disabled", style)
	button.add_theme_color_override("font_color", Color("#f8fafc"))
	button.add_theme_color_override("font_hover_color", accent_color)
	button.add_theme_color_override("font_pressed_color", accent_color)
	# Management cards target toggle methods, while service shortcuts target pages.
	# Route each card to its actual action instead of passing every target to show_page().
	if str(target_page).begins_with("toggle_"):
		button.pressed.connect(Callable(owner, str(target_page)))
	else:
		button.pressed.connect(Callable(owner, "show_page").bind(str(target_page)))
	parent.add_child(button)
	return button

static func _add_workforce_metric(owner, parent, employed, unemployed):
	var card = PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var style = StyleBoxFlat.new()
	style.bg_color = Color("#223b53")
	style.border_color = Color("#3b526a")
	style.set_border_width_all(1)
	style.set_corner_radius_all(10)
	style.content_margin_left = 7
	style.content_margin_right = 7
	style.content_margin_top = 7
	style.content_margin_bottom = 7
	card.add_theme_stylebox_override("panel", style)
	parent.add_child(card)
	var stack = VBoxContainer.new()
	stack.add_theme_constant_override("separation", 3)
	card.add_child(stack)
	var title = Label.new()
	title.text = owner.PersianText.reshaper("🧑‍🏭 نیروی کار")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	owner._apply_font(title, 13)
	title.add_theme_color_override("font_color", Color("#cbd5e1"))
	stack.add_child(title)
	var amount = RichTextLabel.new()
	amount.bbcode_enabled = true
	amount.fit_content = true
	amount.scroll_active = false
	amount.text = owner.PersianText.reshaper("[color=#a7f3d0]%d شاغل[/color]  •  [color=#fbbf24]%d بیکار[/color]" % [int(employed), int(unemployed)])
	amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	owner._apply_font(amount, 15)
	stack.add_child(amount)

static func _add_satisfaction_metric(owner, parent, satisfaction):
	var button = Button.new()
	button.name = "SatisfactionDetailsButton"
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.custom_minimum_size = Vector2(0, 76)
	var satisfaction_unlocked = int(owner.game.state.get("population", 0)) >= 15
	var population = int(owner.game.state.get("population", 0))
	button.text = owner._display_text("😊 رضایت شهروندان\n%d از ۱۰۰\nدلیل نارضایتی را ببین 🔍" % int(satisfaction) if satisfaction_unlocked else ("😊 رضایت شهروندان\nاز جمعیت ۱۵ نفر فعال می‌شود" if population > 0 else "😊 رضایت شهروندان\nهنوز جمعیتی در شهر نیست"))
	button.disabled = not satisfaction_unlocked
	button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	owner._apply_font(button, 14)
	owner._style_button(button, false)
	var border = Color("#7A1C1C") if int(satisfaction) < 30 else Color("#3b526a")
	var background = Color("#3D252B") if int(satisfaction) < 30 else Color("#223b53")
	var style = owner._button_style(background, border)
	button.add_theme_stylebox_override("normal", style)
	var hover_style = style.duplicate()
	hover_style.bg_color = Color("#563039") if int(satisfaction) < 30 else Color("#2D4B65")
	hover_style.shadow_color = Color(0, 0, 0, 0.28)
	hover_style.shadow_size = 5
	button.add_theme_stylebox_override("hover", hover_style)
	var pressed_style = hover_style.duplicate()
	pressed_style.bg_color = Color("#633640") if int(satisfaction) < 30 else Color("#355875")
	button.add_theme_stylebox_override("pressed", pressed_style)
	button.add_theme_stylebox_override("focus", hover_style)
	button.add_theme_stylebox_override("disabled", style)
	button.add_theme_color_override("font_color", Color("#fee2e2") if int(satisfaction) < 30 else Color("#c4b5fd"))
	button.pressed.connect(Callable(owner, "show_satisfaction_details"))
	parent.add_child(button)
	return button

static func _add_reputation_metric(owner, parent, reputation):
	var button = Button.new()
	button.name = "MunicipalReputationDetails"
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.custom_minimum_size = Vector2(0, 76)
	button.text = owner.PersianText.reshaper("🏛️ اعتبار شهرداری\n%d از ۱۰۰\nبرای مشاهده دلیل امتیاز کلیک کن" % int(reputation))
	button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	owner._apply_font(button, 14)
	owner._style_button(button, false)
	var style = owner._button_style(Color("#223b53"), Color("#3b526a"))
	button.add_theme_stylebox_override("normal", style)
	var hover_style = style.duplicate()
	hover_style.bg_color = Color("#2D4B65")
	button.add_theme_stylebox_override("hover", hover_style)
	button.add_theme_stylebox_override("focus", hover_style)
	button.add_theme_color_override("font_color", Color("#fcd34d"))
	button.pressed.connect(Callable(owner, "show_reputation_details"))
	parent.add_child(button)
	return button


static func _add_overview_metric(owner, parent, caption, value, value_color):
	var card = PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var style = StyleBoxFlat.new()
	style.bg_color = Color("#223b53")
	style.border_color = Color("#3b526a")
	style.set_border_width_all(1)
	style.set_corner_radius_all(10)
	style.content_margin_left = 7
	style.content_margin_right = 7
	style.content_margin_top = 7
	style.content_margin_bottom = 7
	card.add_theme_stylebox_override("panel", style)
	parent.add_child(card)
	var stack = VBoxContainer.new()
	stack.add_theme_constant_override("separation", 3)
	card.add_child(stack)
	var title = Label.new()
	title.text = owner.PersianText.reshaper(caption)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	owner._apply_font(title, 13)
	title.add_theme_color_override("font_color", Color("#cbd5e1"))
	stack.add_child(title)
	var amount = Label.new()
	amount.text = owner.PersianText.reshaper(value)
	amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	amount.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	owner._apply_font(amount, 15)
	amount.add_theme_color_override("font_color", value_color)
	stack.add_child(amount)
	if caption == "👥 جمعیت":
		var homeless = owner.game.get_homeless_count()
		var housing_status = Label.new()
		housing_status.text = owner.PersianText.reshaper("بی‌خانمان: %d نفر" % homeless)
		housing_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		owner._apply_font(housing_status, 13)
		housing_status.add_theme_color_override("font_color", Color("#fca5a5") if homeless > 0 else Color("#a7f3d0"))
		stack.add_child(housing_status)


static func _add_municipal_income_metric(owner, parent, economy, total):
	var button = Button.new()
	button.name = "MunicipalDailyIncomeDetails"
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.custom_minimum_size = Vector2(0, 76)
	button.text = ""
	var income_stack = VBoxContainer.new()
	income_stack.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	income_stack.alignment = BoxContainer.ALIGNMENT_CENTER
	income_stack.add_theme_constant_override("separation", 2)
	income_stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(income_stack)
	var income_title = Label.new()
	income_title.text = owner.PersianText.reshaper("💰 درآمد روزانه شهرداری")
	income_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	income_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	owner._apply_font(income_title, 13)
	income_stack.add_child(income_title)
	var income_amount = Label.new()
	income_amount.text = owner.PersianText.reshaper("%d سکه" % int(total))
	income_amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	income_amount.mouse_filter = Control.MOUSE_FILTER_IGNORE
	owner._apply_font(income_amount, 15)
	income_stack.add_child(income_amount)
	owner._style_button(button, false)
	var style = owner._button_style(Color("#223b53"), Color("#3b526a"))
	button.add_theme_stylebox_override("normal", style)
	var hover_style = style.duplicate()
	hover_style.bg_color = Color("#2D4B65")
	button.add_theme_stylebox_override("hover", hover_style)
	button.add_theme_stylebox_override("focus", hover_style)
	button.add_theme_color_override("font_color", Color("#86efac"))
	button.pressed.connect(func():
		var details = [
			"مالیات شهروندان: %d سکه" % int(economy.get("tax_income", 0)),
			"مالیات خرید شهروندان: %d سکه" % int(economy.get("consumer_tax_income", 0)),
			"درآمد کسب‌وکارهای شهری: %d سکه" % int(economy.get("business_income", 0)),
			"سود منتقل‌شده از حساب کسب‌وکارها: %d سکه" % int(economy.get("automatic_business_profit", 0)),
			"درآمد ایستگاه‌های حمل‌ونقل: %d سکه" % int(economy.get("station_income", 0)),
			"درآمد جاده‌ها: %d سکه" % int(economy.get("road_income", 0)),
			"کمک‌هزینه توسعه: %d سکه" % int(economy.get("development_support", 0))
		]
		var dialog = AcceptDialog.new()
		dialog.name = "MunicipalDailyIncomeBreakdown"
		dialog.title = owner.PersianText.reshaper("💰 منابع درآمد روزانه شهرداری")
		dialog.dialog_text = owner.PersianText.reshaper("درآمد ثبت‌شده امروز: %d سکه\n\n%s\n\nاین مبالغ از مالیات‌ها، فعالیت کسب‌وکارها، حمل‌ونقل و کمک‌هزینه‌های شهری تأمین می‌شوند." % [int(total), "\n".join(details)])
		owner.add_child(dialog)
		dialog.confirmed.connect(dialog.queue_free)
		dialog.close_requested.connect(dialog.queue_free)
		dialog.popup_centered(Vector2i(460, 360))
	)
	parent.add_child(button)
	return button


static func _add_city_story_panel(owner, city_state):
	var panel = PanelContainer.new()
	panel.name = "HomeCityStoryPanel"
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.custom_minimum_size = Vector2(0, 220)
	var panel_style = StyleBoxFlat.new()
	panel_style.bg_color = Color("#172b40")
	panel_style.border_color = Color("#3b607d")
	panel_style.set_border_width_all(1)
	panel_style.set_corner_radius_all(14)
	panel_style.content_margin_left = 12
	panel_style.content_margin_right = 12
	panel_style.content_margin_top = 12
	panel_style.content_margin_bottom = 12
	panel.add_theme_stylebox_override("panel", panel_style)
	owner.content.add_child(panel)

	var body = VBoxContainer.new()
	body.add_theme_constant_override("separation", 8)
	panel.add_child(body)

	var heading = Label.new()
	heading.text = owner.PersianText.reshaper("📖 داستان شهر من")
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	owner._apply_font(heading, 19)
	heading.add_theme_color_override("font_color", Color("#f8fafc"))
	body.add_child(heading)

	var day_label = Label.new()
	day_label.text = owner.PersianText.reshaper("روایت روز %d" % int(city_state.get("day", 1)))
	day_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	owner._apply_font(day_label, 13)
	day_label.add_theme_color_override("font_color", Color("#93c5fd"))
	body.add_child(day_label)

	var population = int(city_state.get("population", 0))
	var buildings = city_state.get("buildings", [])
	var story_text = ""
	var history = city_state.get("city_event_history", [])
	if not history.is_empty():
		var latest = history[history.size() - 1]
		var event_title = str(latest.get("title", "اتفاق تازه"))
		var event_message = str(latest.get("message", latest.get("description", "")))
		story_text = "%s\n%s" % [event_title, event_message]
	else:
		if population <= 0 and buildings.is_empty():
			story_text = "امروز آغاز راه ماست. هنوز کسی در این شهر زندگی نمی‌کند و زمینی خالی پیش روی ماست. اولین تصمیم‌های شهردار، آینده این شهر را می‌سازند."
		elif population < 15:
			story_text = "شهر آرام‌آرام جان می‌گیرد. %d نفر در اینجا زندگی می‌کنند و %d ساختمان ساخته شده است. با فراهم کردن امکانات اولیه، راه برای ورود خانواده‌های بیشتر باز می‌شود." % [population, buildings.size()]
		else:
			story_text = "شهر در حال رشد است؛ %d نفر اینجا زندگی می‌کنند و تاکنون %d ساختمان ساخته شده است. تصمیم‌های امروز شهردار، مسیر فردای شهر را مشخص می‌کند." % [population, buildings.size()]

	var narrative = Label.new()
	narrative.name = "CityStoryNarrative"
	narrative.text = owner.PersianText.reshaper(story_text)
	narrative.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	narrative.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	narrative.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	owner._apply_font(narrative, 15)
	narrative.add_theme_color_override("font_color", Color("#e2e8f0"))
	body.add_child(narrative)

	var requests = city_state.get("resident_requests", [])
	if not requests.is_empty():
		var request = requests[0]
		var request_label = Label.new()
		request_label.name = "CityStoryCitizenRequest"
		request_label.text = owner.PersianText.reshaper("🗣️ صدای شهروندان: %s" % str(request.get("title", request.get("description", "درخواستی ثبت شده است."))))
		request_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		request_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		owner._apply_font(request_label, 14)
		request_label.add_theme_color_override("font_color", Color("#fcd34d"))
		body.add_child(request_label)

	if history.size() > 1:
		var previous = history[history.size() - 2]
		var previous_label = Label.new()
		previous_label.name = "CityStoryPreviousEvent"
		previous_label.text = owner.PersianText.reshaper("خبر قبلی | روز %d: %s" % [int(previous.get("day", 1)), str(previous.get("title", "رویداد شهر"))])
		previous_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		previous_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		owner._apply_font(previous_label, 12)
		previous_label.add_theme_color_override("font_color", Color("#94a3b8"))
		body.add_child(previous_label)

	_add_city_tutorial_guide(owner, body)

static func _add_city_tutorial_guide(owner, parent):
	var guide_panel = PanelContainer.new()
	guide_panel.name = "HomeCityTutorialGuide"
	guide_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var guide_style = StyleBoxFlat.new()
	guide_style.bg_color = Color("#20364b")
	guide_style.border_color = Color("#d69e36")
	guide_style.set_border_width_all(1)
	guide_style.set_corner_radius_all(10)
	guide_style.content_margin_left = 10
	guide_style.content_margin_right = 10
	guide_style.content_margin_top = 9
	guide_style.content_margin_bottom = 9
	guide_panel.add_theme_stylebox_override("panel", guide_style)
	parent.add_child(guide_panel)

	var guide_body = VBoxContainer.new()
	guide_body.add_theme_constant_override("separation", 6)
	guide_panel.add_child(guide_body)

	var title = Label.new()
	title.text = owner.PersianText.reshaper("🎓 راهنمای قدم‌به‌قدم بازی")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	owner._apply_font(title, 17)
	title.add_theme_color_override("font_color", Color("#fcd34d"))
	guide_body.add_child(title)

	var guide_text = ""
	var button_text = "رفتن به مأموریت‌ها ←"
	var target_mission_id = ""
	var first_visit = not bool(owner.game.state.get("tutorial_missions_intro_seen", false))
	if first_visit:
		guide_text = "برای شروع آموزش، الان برو به بخش «مأموریت‌ها». مأموریت‌های اصلی بازی مرحله‌به‌مرحله خرید زمین، ساخت خانه و مزرعه و مدیریت شهر را به تو یاد می‌دهند."
	else:
		var active_mission = {}
		var active_definition = {}
		for saved_mission in owner.game.get_missions():
			if bool(saved_mission.get("claimed", false)) or not bool(saved_mission.get("unlocked", false)):
				continue
			for definition in owner.game.MISSION_DEFINITIONS:
				if str(definition.get("id", "")) == str(saved_mission.get("id", "")) and str(definition.get("type", "main")) == "main" and not bool(definition.get("legacy", false)):
					active_mission = saved_mission
					active_definition = definition
					break
			if not active_definition.is_empty():
				break
		if active_definition.is_empty():
			guide_text = "آفرین! فعلاً همه مراحل اصلی آموزش را پشت سر گذاشته‌ای. مأموریت‌های جدید شهر را دنبال کن و شهرت را گسترش بده."
			button_text = "مشاهده مأموریت‌ها ←"
		else:
			target_mission_id = str(active_definition.get("id", ""))
			if bool(active_mission.get("completed", false)):
				guide_text = "مرحله «%s» کامل شده! برای دریافت جایزه و باز شدن قدم بعدی، وارد مأموریت‌ها شو و دکمه دریافت را بزن." % str(active_definition.get("title", "مأموریت"))
				button_text = "دریافت جایزه در مأموریت‌ها ←"
				target_mission_id = ""
			else:
				guide_text = "قدم بعدی: %s\n%s\nراهنما: %s" % [
					str(active_definition.get("title", "مأموریت بعدی")),
					str(active_definition.get("description", "")),
					str(active_definition.get("hint", "طبق توضیحات مأموریت پیش برو."))
				]
				button_text = "رفتن به محل انجام این مرحله ←"

	var description = Label.new()
	description.name = "CityTutorialInstruction"
	description.text = owner.PersianText.reshaper(guide_text)
	description.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	owner._apply_font(description, 14)
	description.add_theme_color_override("font_color", Color("#e2e8f0"))
	guide_body.add_child(description)

	var action = Button.new()
	action.name = "CityTutorialAction"
	action.text = owner.PersianText.reshaper(button_text)
	action.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	action.custom_minimum_size = Vector2(0, 42)
	action.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	owner._apply_font(action, 15)
	owner._style_button(action, true)
	if target_mission_id.is_empty():
		action.pressed.connect(Callable(owner, "show_page").bind("missions"))
	else:
		action.pressed.connect(Callable(owner, "go_to_mission_target").bind(target_mission_id))
	guide_body.add_child(action)
