extends RefCounted

# A compact, card-based transport dashboard. Gameplay rules remain in GameEngine.
static func _add_card(owner, title: String, subtitle: String = ""):
	var parent = owner.active_section_container if owner.active_section_container != null else owner.content
	var panel = PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var style = StyleBoxFlat.new()
	style.bg_color = Color("#1b3045")
	style.border_color = Color("#49657c")
	style.set_border_width_all(1)
	style.set_corner_radius_all(14)
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 12
	style.content_margin_bottom = 12
	panel.add_theme_stylebox_override("panel", style)
	var body = VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 7)
	panel.add_child(body)
	parent.add_child(panel)
	var previous = owner.active_section_container
	owner.active_section_container = body
	owner._add_label(title, 19)
	if not subtitle.is_empty():
		owner._add_label(subtitle, 14)
	return {"body": body, "previous": previous}

static func _finish_card(owner, card):
	owner.active_section_container = card.previous

static func _add_separator(owner):
	var parent = owner.active_section_container if owner.active_section_container != null else owner.content
	var line = HSeparator.new()
	line.add_theme_color_override("separator", Color("#526b80"))
	parent.add_child(line)

static func build(owner, s):
	var game = owner.game
	var previous_container = owner.active_section_container
	var road_level = clampi(int(s.get("road_level", 1)), 1, 3)
	var city_level = int(s.get("level", 1))
	var population = int(s.get("population", 0))
	var available_money = game.get_available_money()
	var depot_count = game.get_building_count("transport_depot")
	var truck_count = game.get_transport_truck_count()
	var daily_capacity = game.get_transport_daily_capacity()
	var used_today = int(s.get("transport_used_today", 0))
	var remaining_capacity = game.get_transport_capacity_remaining()
	var bus_count = game.get_building_count("bus_station")
	var taxi_count = game.get_building_count("taxi_station")

	owner._add_label("🚦 حمل‌ونقل شهر", 23)
	owner._add_label("وضعیت جاده‌ها، ایستگاه‌های شهری و ناوگان باربری را از اینجا مدیریت کن.", 15)

	var overview = _add_card(owner, "نمای کلی شبکه حمل‌ونقل", "خلاصه وضعیت فعلی شهر")
	owner._add_label("🛣️ سطح شبکه جاده‌ای: %d از ۳" % road_level, 16)
	owner._add_label("🚏 ایستگاه اتوبوس: %d    |    🚕 ایستگاه تاکسی: %d" % [bus_count, taxi_count], 15)
	owner._add_label("🚚 پایانه باربری: %d    |    کامیون فعال: %d" % [depot_count, truck_count], 15)
	if depot_count > 0:
		owner._add_label("ظرفیت امروز: %d واحد    |    مصرف‌شده: %d    |    باقی‌مانده: %d" % [daily_capacity, used_today, remaining_capacity], 15)
	else:
		owner._add_label("ناوگان باربری هنوز فعال نیست؛ برای شروع، یک پایانه حمل‌ونقل بساز.", 15)
	_finish_card(owner, overview)

	_add_separator(owner)
	var roads = _add_card(owner, "🛣️ جاده‌ها و مسیرهای بین‌شهری", "ارتقای شبکه جاده‌ای، ظرفیت جابه‌جایی هر کامیون را افزایش می‌دهد.")
	if road_level < 3:
		var next_level = road_level + 1
		var next_cost = 1500 if next_level == 2 else 3500
		var road_locked = city_level < next_level
		var can_afford_road = available_money >= next_cost
		owner._add_label("سطح فعلی: %d    ←    سطح بعدی: %d" % [road_level, next_level], 15)
		owner._add_label("هزینه ارتقا: %d سکه    |    سطح شهر لازم: %d" % [next_cost, next_level], 15)
		if road_locked:
			owner._add_label("🔒 با رسیدن شهر به سطح %d این ارتقا باز می‌شود." % next_level, 14)
		elif not can_afford_road:
			owner._add_label("برای ارتقا، %d سکه دیگر در خزانه آزاد لازم است." % (next_cost - available_money), 14)
		var road_button = owner._add_button(("ارتقای شبکه جاده‌ای به سطح %d" % next_level) + (" 🔒" if road_locked else ""), owner, "upgrade_road")
		# Locked actions stay in the shared button style; the lock is part of the caption.
		road_button.disabled = not can_afford_road
	else:
		owner._add_label("شبکه جاده‌ای به حداکثر سطح رسیده است.", 15)
	owner._add_label("هزینه نگهداری روزانه جاده: %d سکه" % game.get_road_maintenance(), 14)
	_finish_card(owner, roads)

	_add_separator(owner)
	var passenger = _add_card(owner, "🚏 حمل‌ونقل شهری", "ایستگاه‌ها را برای جابه‌جایی شهروندان در سطح شهر بساز.")
	for facility_id in ["bus_station", "taxi_station"]:
		var facility = game.get_building_definitions().get(facility_id, {})
		if facility.is_empty():
			continue
		var facility_name = str(facility.get("name", "ایستگاه"))
		var facility_cost = int(facility.get("cost", 0))
		var required_population = int(facility.get("unlock", 0))
		var required_level = int(facility.get("level_unlock", 1))
		var facility_locked = city_level < required_level or population < required_population
		var facility_affordable = available_money >= facility_cost
		owner._add_label("%s  |  ساخته‌شده: %d" % [facility_name, game.get_building_count(facility_id)], 16)
		owner._add_label("هزینه: %d سکه    |    زمین: %d قطعه    |    نیروی کار: %d نفر" % [facility_cost, game.get_land_size(facility_id), int(facility.get("jobs", 0))], 14)
		if facility_locked:
			owner._add_label("🔒 نیازمند سطح %d و جمعیت %d نفر" % [required_level, required_population], 14)
		elif not facility_affordable:
			owner._add_label("موجودی آزاد برای ساخت کافی نیست؛ کمبود: %d سکه" % (facility_cost - available_money), 14)
		var facility_button = owner._add_button("ساخت " + facility_name + (" 🔒" if facility_locked else ""), owner, "build_transport_facility", [facility_id])
		# Keep locked buttons visually identical and clickable so the game explains the unlock rule.
		facility_button.disabled = not facility_affordable
	_finish_card(owner, passenger)

	_add_separator(owner)
	var freight = _add_card(owner, "🚚 پایانه و ناوگان باربری", "کامیون‌ها ظرفیت مشترک واردات، قراردادهای تأمین و صادرات را مصرف می‌کنند.")
	var depot = game.get_building_definitions().get("transport_depot", {})
	if depot_count <= 0:
		owner._add_label("برای فعال‌شدن کامیون‌ها، ابتدا پایانه حمل‌ونقل بساز.", 15)
	else:
		owner._add_label("پایانه‌ها: %d    |    کامیون‌های فعال: %d" % [depot_count, truck_count], 16)
		owner._add_label("ظرفیت روزانه: %d واحد    |    باقی‌مانده امروز: %d واحد" % [daily_capacity, remaining_capacity], 15)
		owner._add_label("هر کامیون با ۲ کارمند فعال می‌شود؛ هر پایانه حداکثر ۲ کامیون پشتیبانی می‌کند.", 14)
		owner._add_label("مصرف امروز با آغاز روز جدید دوباره صفر می‌شود.", 14)
	owner._add_label("نگهداری روزانه ناوگان: %d سکه" % game.get_fleet_maintenance(), 14)
	if not depot.is_empty():
		var depot_cost = int(depot.get("cost", 0))
		var depot_population = int(depot.get("unlock", 0))
		var depot_level = int(depot.get("level_unlock", 1))
		var depot_locked = city_level < depot_level or population < depot_population
		var depot_affordable = available_money >= depot_cost
		owner._add_label("هزینه پایانه: %d سکه    |    زمین: %d قطعه    |    نیروی کار: %d نفر" % [depot_cost, game.get_land_size("transport_depot"), int(depot.get("jobs", 0))], 14)
		if depot_locked:
			owner._add_label("🔒 نیازمند سطح %d و جمعیت %d نفر" % [depot_level, depot_population], 14)
		elif not depot_affordable:
			owner._add_label("موجودی آزاد برای ساخت پایانه کافی نیست؛ کمبود: %d سکه" % (depot_cost - available_money), 14)
		var depot_button = owner._add_button("ساخت پایانه حمل‌ونقل" + (" 🔒" if depot_locked else ""), owner, "build_transport_facility", ["transport_depot"])
		depot_button.disabled = not depot_affordable

	_finish_card(owner, freight)
	owner.active_section_container = previous_container
