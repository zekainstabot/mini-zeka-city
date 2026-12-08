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
		if owner.selected_building_group != "حمل‌ونقل":
			owner._add_button("← بازگشت به توسعه شهر", owner, "show_page", ["development"])
		if owner.selected_building_group == "حمل‌ونقل":
			owner._add_label("ایستگاه‌ها در قطعه‌های محله ساخته می‌شوند؛ جاده را هم روی قطعه خالی نقشه بساز.", 14)
			owner._add_button("🛣️ ساخت قطعه جاده | ۱۸۰ سکه", owner, "start_road_placement")
			owner._add_button("🚚 مدیریت ناوگان باربری و ارتقای جاده", owner, "show_page", ["transport"])
		for category in direct_categories[owner.selected_building_group]:
			owner._add_label("── " + category + " ──", 18)
			owner._add_building_category_items(category)
		return
	# The old nested construction-group selector is retired.
	# Show the actual building categories directly, without the extra group-selection layer.
	owner._add_label("ساخت‌وساز شهر", 22)
	var direct_building_categories = [
		"خانه‌ها",
		"انبارها",
		"کشاورزی",
		"ماهیگیری",
		"معادن",
		"کارخانه‌ها",
		"کسب‌وکارها",
		"خدمات شهری",
		"تفریح و فرهنگ",
		"حمل‌ونقل"
	]
	for category in direct_building_categories:
		owner._add_label("── " + category + " ──", 18)
		owner._add_building_category_items(category)
		if category == "حمل‌ونقل":
			owner._add_label("ایستگاه‌ها در قطعه‌های محله ساخته می‌شوند؛ جاده را هم روی قطعه خالی نقشه بساز.", 14)
			owner._add_button("🛣️ ساخت قطعه جاده | ۱۸۰ سکه", owner, "start_road_placement")
			owner._add_button("🚚 مدیریت ناوگان باربری و ارتقای جاده", owner, "show_page", ["transport"])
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
