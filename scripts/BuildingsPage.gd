extends RefCounted

# Builds construction categories, building options, districts, and mines.
static func _building_matches_group(owner, game, building):
	var selected_group = str(owner.selected_building_group)
	if selected_group == "":
		return true
	var building_id = str(building.get("id", ""))
	var definition = game.get_building_definitions().get(building_id, {})
	var category = str(definition.get("category", ""))
	match selected_group:
		"مسکونی":
			return category == "خانه‌ها"
		"انبارها":
			return category == "انبارها"
		"اقتصادی":
			return category in ["کشاورزی", "ماهیگیری", "معادن", "کارخانه‌ها", "کسب‌وکارها"]
		"عمومی":
			return category in ["خدمات شهری", "تفریح و فرهنگ"]
		"حمل‌ونقل":
			return category == "حمل‌ونقل"
	return true

static func build(owner, s):
	var game = owner.game
	# Residential and warehouse shortcuts should open their actual item lists,
	# not the legacy group-selection menu.
	if owner.selected_building_group == "مسکونی":
		owner._add_label("ساختمان‌های مسکونی", 22)
		owner._add_button("← بازگشت به توسعه شهر", owner, "show_page", ["development"])
		owner._add_building_category_items("خانه‌ها")
		return
	if owner.selected_building_group == "انبارها":
		owner._add_label("ساختمان‌های انبار", 22)
		owner._add_button("← بازگشت به توسعه شهر", owner, "show_page", ["development"])
		owner._add_building_category_items("انبارها")
		return
	if owner.selected_building_group in ["اقتصادی", "عمومی", "حمل‌ونقل"]:
		var direct_categories = {
			"اقتصادی": ["کشاورزی", "ماهیگیری", "معادن", "کارخانه‌ها", "کسب‌وکارها"],
			"عمومی": ["خدمات شهری", "تفریح و فرهنگ"],
			"حمل‌ونقل": ["حمل‌ونقل"]
		}
		var group_title = "اقتصادی و تولید" if owner.selected_building_group == "اقتصادی" else ("خدمات و امکانات عمومی" if owner.selected_building_group == "عمومی" else "حمل‌ونقل شهری")
		owner._add_label(group_title, 22)
		owner._add_button("← بازگشت به توسعه شهر", owner, "show_page", ["development"])
		if owner.selected_building_group == "حمل‌ونقل":
			owner._add_label("ایستگاه‌ها در قطعه‌های محله ساخته می‌شوند؛ جاده را هم روی قطعه خالی نقشه بساز.", 14)
			owner._add_button("🛣️ ساخت قطعه جاده | ۱۸۰ سکه", owner, "start_road_placement")
			owner._add_button("🚚 مدیریت ناوگان باربری و ارتقای جاده", owner, "show_page", ["transport"])
		for category in direct_categories[owner.selected_building_group]:
			owner._add_label("── " + category + " ──", 18)
			owner._add_building_category_items(category)
		return
	owner._add_label("ساخت‌وساز شهر", 22)
	var building_groups = {
		"مسکونی":["خانه‌ها"],
		"انبارها":["انبارها"],
		"اقتصادی":["کشاورزی","ماهیگیری","معادن","کارخانه‌ها","کسب‌وکارها"],
		"عمومی":["خدمات شهری","تفریح و فرهنگ"],
		"حمل‌ونقل":["حمل‌ونقل"]
	}
	owner._add_label("گروه ساختمان‌ها | برای دیدن زیرگروه‌ها انتخاب کن", 19)
	var building_group_icons = {"مسکونی":"🏠", "انبارها":"📦", "اقتصادی":"🏭", "عمومی":"🏛️", "حمل‌ونقل":"🛣️"}
	for group_name in ["مسکونی","انبارها","اقتصادی","عمومی","حمل‌ونقل"]:
		var group_expanded = owner.selected_building_group == group_name
		var group_button = owner._add_button(("▼  " if group_expanded else "＋  ") + building_group_icons[group_name] + "  " + group_name + ("  |  انتخاب‌شده" if group_expanded else ""), owner, "select_building_group", [group_name])
		group_button.custom_minimum_size.y = 76 if owner.get_viewport_rect().size.x < 900 else 66
		var group_normal = Color("#263b52") if group_expanded else Color("#30343a")
		var group_hover = Color("#345574") if group_expanded else Color("#454b53")
		var group_pressed = Color("#1d3043") if group_expanded else Color("#20252b")
		group_button.add_theme_stylebox_override("normal", owner._button_style(group_normal, Color("#fbbf24") if group_expanded else Color("#7b8794")))
		group_button.add_theme_stylebox_override("hover", owner._button_style(group_hover, Color("#fcd34d") if group_expanded else Color("#cbd5e1")))
		group_button.add_theme_stylebox_override("focus", owner._button_style(group_hover, Color("#fcd34d") if group_expanded else Color("#cbd5e1")))
		group_button.add_theme_stylebox_override("pressed", owner._button_style(group_pressed, Color("#fbbf24")))
		group_button.add_theme_color_override("font_color", Color("#ffffff"))
		group_button.add_theme_color_override("font_color_hover", Color("#ffffff"))
		if group_expanded:
			var subgroup_panel = PanelContainer.new()
			subgroup_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var subgroup_style = StyleBoxFlat.new()
			subgroup_style.bg_color = Color("#172536")
			subgroup_style.border_color = Color("#60a5fa")
			subgroup_style.set_border_width_all(2)
			subgroup_style.set_corner_radius_all(12)
			subgroup_style.content_margin_left = 12
			subgroup_style.content_margin_right = 12
			subgroup_style.content_margin_top = 12
			subgroup_style.content_margin_bottom = 12
			subgroup_panel.add_theme_stylebox_override("panel", subgroup_style)
			owner.content.add_child(subgroup_panel)
			var subgroup_list = VBoxContainer.new()
			subgroup_list.add_theme_constant_override("separation", 12)
			subgroup_panel.add_child(subgroup_list)
			var previous_section_container = owner.active_section_container
			owner.active_section_container = subgroup_list
			if group_name == "مسکونی":
				# Residential has only one category, so show its buildings immediately.
				owner._add_label("ساختمان‌های مسکونی", 18)
				owner._add_building_category_items("خانه‌ها")
			elif group_name == "انبارها":
				# Warehouses also have a single category; skip the redundant submenu.
				owner._add_label("ساختمان‌های انبار", 18)
				owner._add_building_category_items("انبارها")
			else:
				owner._add_label("زیرگروه‌های " + group_name, 18)
				for category in building_groups[group_name]:
					var category_expanded = owner.selected_building_category == category
					var category_button = owner._add_button(("▼  " if category_expanded else "›  ") + category, owner, "select_building_category", [category])
					category_button.custom_minimum_size.y = 64 if owner.get_viewport_rect().size.x < 900 else 54
					if category_expanded:
						owner._add_building_category_items(category)
			owner.active_section_container = previous_section_container
	if owner.selected_building_category == "معادن":
		owner._add_label("مدیریت معادن:", 18)
		for mine_index in range(game.get_mines().size()):
			var mine = game.get_mines()[mine_index]
			var mine_status = ("فعال" if bool(mine.get("active",false)) else "متوقف")
			if str(mine.get("resource","")) == "iron_ore":
				mine_status += " | ذخیره: %d" % int(mine.get("remaining",0))
				if int(mine.get("remaining",0)) <= 0:
					owner._add_button("شارژ معدن آهن — ۱۰۰۰ سکه", owner, "refill_mine", [mine_index])
			owner._add_label("%s — %s" % [game.get_resource_definitions()[str(mine.get("resource","stone"))].name,mine_status])
