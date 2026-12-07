extends RefCounted

# Builds storage capacity and production information.
static func build(owner, s):
	var game = owner.game
	owner._add_label("مدیریت انبار", 22)
	var production_toggle = owner._add_button(("▼ " if owner.storage_production_expanded else "▶ ") + "تولید روزانه شهر", owner, "toggle_storage_production")
	owner._style_button(production_toggle, false)
	if owner.storage_production_expanded:
		owner._add_label("فقط کالاهایی که ساختمان‌های تولیدی شهر می‌سازند؛ مقدار بر اساس کارگران و مواد اولیه فعلی محاسبه می‌شود.", 14)
		var production_totals = owner._get_daily_production_totals()
		if production_totals.is_empty():
			owner._add_label("در حال حاضر تولید فعالی نداری. برای شروع، یک ساختمان تولیدی بساز و نیروی کار آن را تأمین کن.", 16)
		else:
			for resource_id in production_totals.keys():
				owner._add_label("%s : %d در روز" % [str(game.get_resource_definitions()[resource_id].name), int(production_totals[resource_id])], 18)
	owner._add_label("ظرفیت: %d | مصرف‌شده: %d | فضای خالی: %d" % [game.get_storage_capacity(), game.get_storage_used(), game.get_free_storage()])
	owner._add_label("موجودی منابع انبار", 19)
	var resource_icons = {
		"stone": "🪨",
		"iron_ore": "⛏️",
		"wood": "🪵",
		"lumber": "🪚",
		"furniture": "🪑",
		"food": "🌾",
		"fish": "🐟",
		"processed_fish": "🥫"
	}
	var inventory_grid = GridContainer.new()
	inventory_grid.columns = 2
	inventory_grid.add_theme_constant_override("h_separation", 8)
	inventory_grid.add_theme_constant_override("v_separation", 8)
	inventory_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var inventory_parent = owner.active_section_container if owner.active_section_container != null else owner.content
	inventory_parent.add_child(inventory_grid)
	var resource_definitions = game.get_resource_definitions()
	var daily_production_totals = owner._get_daily_production_totals()
	for resource_id in resource_definitions.keys():
		var definition = resource_definitions[resource_id]
		var amount = int(s.resources.get(resource_id, 0))
		var producer_count = 0
		var assigned_workers = 0
		var required_workers_total = 0
		for building_index in range(s.get("buildings", []).size()):
			var building = s.buildings[building_index]
			var building_id = str(building.get("id", ""))
			var building_definition = game.get_building_definitions().get(building_id, {})
			if str(building_definition.get("output", "")) != str(resource_id):
				continue
			producer_count += 1
			var required_workers = int(building_definition.get("jobs", 0))
			required_workers_total += required_workers
			assigned_workers += int(game._workers_for_building(building_index))
		var card = PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.custom_minimum_size = Vector2(0, 142)
		var card_content = HBoxContainer.new()
		card_content.add_theme_constant_override("separation", 9)
		var icon_label = Label.new()
		icon_label.text = str(resource_icons.get(str(resource_id), "📦"))
		icon_label.add_theme_font_size_override("font_size", 29)
		icon_label.custom_minimum_size = Vector2(42, 0)
		icon_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		icon_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		card_content.add_child(icon_label)
		var details = VBoxContainer.new()
		details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		details.add_theme_constant_override("separation", 3)
		var name_label = Label.new()
		name_label.text = str(definition.get("name", "منبع"))
		name_label.add_theme_font_size_override("font_size", 15)
		name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		details.add_child(name_label)
		var amount_label = Label.new()
		amount_label.text = "موجودی: %d واحد" % amount
		amount_label.add_theme_font_size_override("font_size", 18)
		amount_label.add_theme_color_override("font_color", Color("#0f766e"))
		details.add_child(amount_label)
		var producer_label = Label.new()
		var status_text = "بدون تولیدکننده"
		var status_color = Color("#64748b")
		if producer_count > 0:
			producer_label.text = "واحد تولیدی: %d | نیروی کار: %d از %d" % [producer_count, assigned_workers, required_workers_total]
			var daily_output = int(daily_production_totals.get(resource_id, 0))
			if daily_output <= 0:
				status_text = "متوقف"
				status_color = Color("#dc2626")
			elif assigned_workers < required_workers_total:
				status_text = "تولید محدود"
				status_color = Color("#d97706")
			else:
				status_text = "فعال"
				status_color = Color("#15803d")
		else:
			producer_label.text = "واحد تولیدی: ندارد"
		producer_label.add_theme_font_size_override("font_size", 12)
		producer_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		details.add_child(producer_label)
		var status_label = Label.new()
		status_label.text = "وضعیت: " + status_text
		status_label.add_theme_font_size_override("font_size", 13)
		status_label.add_theme_color_override("font_color", status_color)
		details.add_child(status_label)
		var daily_production_label = Label.new()
		daily_production_label.text = "تولید روزانه: %d واحد" % int(daily_production_totals.get(resource_id, 0))
		daily_production_label.add_theme_font_size_override("font_size", 13)
		daily_production_label.add_theme_color_override("font_color", Color("#475569"))
		details.add_child(daily_production_label)
		card_content.add_child(details)
		card.add_child(card_content)
		inventory_grid.add_child(card)
	owner._add_label("خرید و فروش منابع فقط با اقدام مستقیم تو انجام می‌شود.", 15)
	owner._add_label("ذخیره درختان جنگل: %d / ۱۰۰" % game.get_forest_tree_count())
