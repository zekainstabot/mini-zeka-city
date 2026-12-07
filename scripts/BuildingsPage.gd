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
	return true

static func build(owner, s):
	var game = owner.game
	owner._add_label("ساخت‌وساز شهر", 22)
	var building_groups = {
		"مسکونی":["خانه‌ها"],
		"انبارها":["انبارها"],
		"اقتصادی":["کشاورزی","ماهیگیری","معادن","کارخانه‌ها","کسب‌وکارها"],
		"عمومی":["خدمات شهری","تفریح و فرهنگ"]
	}
	owner._add_label("گروه ساختمان‌ها | برای دیدن زیرگروه‌ها انتخاب کن", 19)
	var building_group_icons = {"مسکونی":"🏠", "انبارها":"📦", "اقتصادی":"🏭", "عمومی":"🏛️"}
	for group_name in ["مسکونی","انبارها","اقتصادی","عمومی"]:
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
	owner._add_label("ساختمان‌ها:", 18)
	var district_ids = []
	var district_names = {}
	for building in s.buildings:
		if not _building_matches_group(owner, game, building):
			continue
		var district_id = str(building.get("district_id", ""))
		var district_name = str(building.get("district_name", "منطقه صنعتی خارج شهر"))
		var group_id = district_id if district_id != "" else "industrial"
		if not district_ids.has(group_id):
			district_ids.append(group_id)
			district_names[group_id] = district_name
	for district_id in district_ids:
		var group_name = str(district_names.get(district_id, "منطقه صنعتی خارج شهر"))
		var expanded = bool(owner.current_district_expanded.get(district_id, false))
		var district_button = owner._add_button(("▼ " if expanded else "▶ ") + group_name, owner, "toggle_current_district", [district_id])
		owner._style_button(district_button, false)
		if expanded:
			if district_id == "industrial":
				owner._add_label("ساختمان‌های منطقه صنعتی خارج از ظرفیت محله‌ها محاسبه می‌شوند.", 14)
			else:
				var capacity_info = game.get_district_capacity_summary(district_id)
				owner._add_label("ظرفیت محله: %d/۵۰ ساختمان" % int(capacity_info.get("building_count", 0)), 16)
				owner._add_label("مسکونی: %d/۲۰  •  خدماتی: %d/۱۵  •  تجاری: %d/۱۵" % [int(capacity_info.get("residential_count", 0)), int(capacity_info.get("service_count", 0)), int(capacity_info.get("commercial_count", 0))], 14)
				owner._add_label("خدماتی: خدمات شهری، حمل‌ونقل، تفریح و انبارها | تجاری: فروشگاه‌ها، بازارها، کشاورزی و کسب‌وکارهای محلی.", 13)
			var district_building_counts = {}
			for building in s.buildings:
				if not _building_matches_group(owner, game, building):
					continue
				var count_district_id = str(building.get("district_id", ""))
				var count_group_id = count_district_id if count_district_id != "" else "industrial"
				if count_group_id != district_id:
					continue
				var count_building_id = str(building.get("id", ""))
				district_building_counts[count_building_id] = int(district_building_counts.get(count_building_id, 0)) + 1
			var district_building_labels = {}
			for i in range(s.buildings.size()):
				var building = s.buildings[i]
				if not _building_matches_group(owner, game, building):
					continue
				var building_district_id = str(building.get("district_id", ""))
				var building_group_id = building_district_id if building_district_id != "" else "industrial"
				if building_group_id != district_id:
					continue
				var building_id = str(building.get("id", ""))
				var building_definition = game.get_building_definitions().get(building_id, {})
				if not district_building_labels.has(building_id):
					var building_count = int(district_building_counts.get(building_id, 1))
					var building_name = str(building_definition.get("name", "ساختمان"))
					owner._add_label("%s ×%d" % [building_name, building_count], 16)
					district_building_labels[building_id] = true
				var production_output = str(building_definition.get("output", ""))
				if production_output != "":
					var assigned_workers = game._workers_for_building(i)
					var required_workers = int(building_definition.get("jobs", 0))
					var production_amount = int(building_definition.get("amount", 0))
					var production_status = "آماده تولید در نوبت اقتصادی بعدی"
					if assigned_workers <= 0:
						production_status = "متوقف — بدون کارگر"
					elif building_id == "woodcutter" and game.get_forest_tree_count() <= 0:
						production_status = "متوقف — درختی در جنگل باقی نمانده"
					elif str(building_definition.get("input", "")) != "" and int(s.resources.get(str(building_definition.get("input", "")), 0)) < int(building_definition.get("input_amount", 0)):
						production_status = "متوقف — مواد اولیه کافی نیست"
					elif game.get_free_storage() < production_amount:
						production_status = "متوقف — انبار جا ندارد"
					owner._add_label("وضعیت تولید: %s" % production_status, 15)
					owner._add_label("نیروی کار: %d از %d نفر | محصول: %s" % [assigned_workers, required_workers, str(game.get_resource_definitions().get(production_output, {}).get("name", production_output))], 14)
				if int(building.get("balance", 0)) > 0:
					owner._add_label("سود در انتظار انتقال خودکار %s: %d سکه" % [str(building_definition.get("name", "ساختمان")), int(building.get("balance", 0))], 15)
	if district_ids.size() == 0:
		owner._add_label("هنوز ساختمانی در محله‌ای ساخته نشده است.", 15)
