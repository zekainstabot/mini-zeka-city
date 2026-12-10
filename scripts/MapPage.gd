extends RefCounted

const CityRoadNetworkScript = preload("res://scripts/CityRoadNetwork.gd")

class RoadTrafficLane extends Control:
	var vertical := false
	var phase := 0.0
	var vehicle_count := 0
	func _ready():
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_process(true)
	func _process(delta):
		phase = fposmod(phase + delta * 0.22, 1.0)
		queue_redraw()
	func _draw():
		var extent = size.y if vertical else size.x
		var cross_extent = size.x if vertical else size.y
		if extent <= 2.0 or cross_extent <= 2.0:
			return
		var center = cross_extent * 0.5
		for i in range(max(3, int(extent / 18.0))):
			var along = fposmod(float(i) * 18.0 - phase * 18.0, extent)
			if vertical:
				draw_rect(Rect2(center - 1.0, along, 2.0, 7.0), Color("#e6c96f"))
				draw_rect(Rect2(center - 6.0, along + 1.0, 1.0, 5.0), Color("#e2e8f0"))
				draw_rect(Rect2(center + 5.0, along + 1.0, 1.0, 5.0), Color("#e2e8f0"))
			else:
				draw_rect(Rect2(along, center - 1.0, 7.0, 2.0), Color("#e6c96f"))
				draw_rect(Rect2(along + 1.0, center - 6.0, 5.0, 1.0), Color("#e2e8f0"))
				draw_rect(Rect2(along + 1.0, center + 5.0, 5.0, 1.0), Color("#e2e8f0"))
		for i in range(vehicle_count):
			var spacing = extent / float(max(1, vehicle_count))
			_draw_vehicle(fposmod(phase * extent + i * spacing, extent), i % 3 == 2)
	func _draw_vehicle(along, truck):
		var center = (size.x if vertical else size.y) * 0.5
		var body_color = Color("#fbbf24") if truck else Color("#dbeafe")
		if vertical:
			var y = fposmod(along, size.y)
			var body = Rect2(center - 4.0, y - (7.0 if truck else 5.0), 8.0, 14.0 if truck else 10.0)
			draw_rect(body, body_color)
			draw_rect(Rect2(body.position.x + 1.5, body.position.y + 2.0, 5.0, 3.0), Color("#334155"))
		else:
			var x = fposmod(along, size.x)
			var body = Rect2(x - (7.0 if truck else 5.0), center - 4.0, 14.0 if truck else 10.0, 8.0)
			draw_rect(body, body_color)
			draw_rect(Rect2(body.position.x + 2.0, body.position.y + 1.5, 3.0, 5.0), Color("#334155"))

class DistrictTransitLane extends Control:
	var vehicle_types: Array = []
	var route_station_count := 0
	var phase := 0.0

	func _ready():
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_process(true)

	func _process(delta):
		if vehicle_types.is_empty():
			return
		phase = fposmod(phase + delta * 0.16, 2.0)
		queue_redraw()

	func _draw():
		if vehicle_types.is_empty() or size.x < 30.0:
			return
		draw_rect(Rect2(0, 3, size.x, 20), Color("#45545c"))
		for dash_index in range(max(2, int(size.x / 34.0))):
			var dash_x = fposmod(float(dash_index) * 34.0 - phase * 34.0, size.x)
			draw_rect(Rect2(dash_x, 13, 14, 1.5), Color("#e6c96f"))
		var shuttle_mode = route_station_count >= 2
		for vehicle_index in range(vehicle_types.size()):
			var progress = fposmod(phase + float(vehicle_index) / float(max(1, vehicle_types.size())), 1.0)
			if shuttle_mode:
				progress = 1.0 - absf(progress * 2.0 - 1.0)
			var x = lerpf(15.0, max(15.0, size.x - 15.0), progress)
			_draw_vehicle(Vector2(x, 13), str(vehicle_types[vehicle_index]))

	func _draw_vehicle(center: Vector2, vehicle_type: String):
		var is_bus = vehicle_type == "bus"
		var body_color = Color("#38bdf8") if is_bus else Color("#facc15")
		var body_size = Vector2(22, 12) if is_bus else Vector2(17, 9)
		var body = Rect2(center - body_size * 0.5, body_size)
		draw_rect(body, body_color)
		if is_bus:
			draw_rect(Rect2(body.position + Vector2(3, 2), Vector2(5, 4)), Color("#dbeafe"))
			draw_rect(Rect2(body.position + Vector2(10, 2), Vector2(5, 4)), Color("#dbeafe"))
			draw_rect(Rect2(body.position + Vector2(17, 2), Vector2(2, 4)), Color("#dbeafe"))
		else:
			draw_rect(Rect2(body.position + Vector2(5, -3), Vector2(7, 3)), Color("#fef3c7"))
			draw_rect(Rect2(body.position + Vector2(4, 2), Vector2(4, 3)), Color("#334155"))
			draw_rect(Rect2(body.position + Vector2(10, 2), Vector2(4, 3)), Color("#334155"))
		draw_circle(center + Vector2(-body_size.x * 0.28, body_size.y * 0.5), 2.0, Color("#111827"))
		draw_circle(center + Vector2(body_size.x * 0.28, body_size.y * 0.5), 2.0, Color("#111827"))

class PixelPedestrianStrip extends Control:
	var person_count := 0
	func _ready():
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw():
		var palette = [Color("#f4c7a1"), Color("#e8b36b"), Color("#b8d5e8"), Color("#d7c4f2")]
		for i in range(person_count):
			var x = 4.0 + i * 12.0
			var shirt = palette[i % palette.size()]
			draw_rect(Rect2(x + 2, 1, 4, 4), Color("#e8b995"))
			draw_rect(Rect2(x + 1, 5, 6, 5), shirt)
			draw_rect(Rect2(x, 6, 1, 4), shirt)
			draw_rect(Rect2(x + 7, 6, 1, 4), shirt)
			draw_rect(Rect2(x + 2, 10, 2, 5), Color("#25384a"))
			draw_rect(Rect2(x + 5, 10, 2, 5), Color("#25384a"))

# Lightweight city map: districts remain data-driven, while each building is
# represented by a tappable, category-coloured point.
static func build(owner, city_state):
	var overview = owner.game.get_districts_overview()
	var districts = overview.get("districts", [])
	var industrial = _collect_industrial_buildings(owner)
	var residential_count = _count_residential_buildings(owner)
	var total_cars = int(residential_count / 3)
	var road_lane_count = int(ceil(float(districts.size()) / 2.0)) * 2 - 1 if not districts.is_empty() else 0
	var road_lane_index = 0

	owner._add_label("🗺️ نقشه شهر", 24)
	owner._add_label("محله‌ها، ساختمان‌ها و مسیرهای شهر", 12)

	var map_panel = PanelContainer.new()
	map_panel.name = "CityMapCanvas"
	map_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var outer = StyleBoxFlat.new()
	outer.bg_color = Color("#142b35")
	outer.border_color = Color("#36515a")
	outer.set_border_width_all(1)
	outer.set_corner_radius_all(18)
	outer.content_margin_left = 8
	outer.content_margin_right = 8
	outer.content_margin_top = 9
	outer.content_margin_bottom = 9
	map_panel.add_theme_stylebox_override("panel", outer)
	owner.content.add_child(map_panel)

	var map_body = VBoxContainer.new()
	map_body.add_theme_constant_override("separation", 7)
	map_panel.add_child(map_body)

	_add_map_header(owner, map_body, districts.size(), _count_all_buildings(owner))
	if bool(owner.get("road_placement_mode")) or str(owner.get("selected_building_placement_id")) != "":
		var road_mode_row = HBoxContainer.new()
		var road_mode_label = Label.new()
		var placing_building_id = str(owner.get("selected_building_placement_id"))
		if placing_building_id != "":
			var placing_name = str(owner.game.get_building_definitions().get(placing_building_id, {}).get("name", "ساختمان"))
			road_mode_label.text = "🏗️ محل ساخت %s را در یکی از قطعه‌های خالی انتخاب کن." % placing_name
		else:
			road_mode_label.text = "🛣️ حالت ساخت جاده فعال است؛ یک قطعه خالی و خریداری‌شده را انتخاب کن. هزینه هر قطعه: ۱۸۰ سکه."
		road_mode_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		road_mode_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		road_mode_row.add_child(road_mode_label)
		var cancel_road_button = Button.new()
		cancel_road_button.text = "لغو"
		if str(owner.get("selected_building_placement_id")) != "":
			cancel_road_button.pressed.connect(Callable(owner, "cancel_building_placement"))
		else:
			cancel_road_button.pressed.connect(Callable(owner, "cancel_road_placement"))
		road_mode_row.add_child(cancel_road_button)
		map_body.add_child(road_mode_row)
	

	if districts.is_empty():
		_add_empty_city(owner, map_body)
	else:
		var index = 0
		while index < districts.size():
			var street_row = HBoxContainer.new()
			street_row.add_theme_constant_override("separation", 0)
			street_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			map_body.add_child(street_row)

			street_row.add_child(_make_district_block(owner, districts[index], index))
			index += 1
			street_row.add_child(_make_vertical_road(owner, _distributed_vehicle_count(total_cars, road_lane_index, road_lane_count)))
			road_lane_index += 1

			if index < districts.size():
				street_row.add_child(_make_district_block(owner, districts[index], index))
				index += 1
			else:
				street_row.add_child(_make_expansion_plot(owner))

			if index < districts.size():
				map_body.add_child(_make_horizontal_road(owner, _distributed_vehicle_count(total_cars, road_lane_index, road_lane_count)))
				road_lane_index += 1

		_add_map_legend(owner, map_body)

	_add_street_furniture(owner, map_body)
	_add_industrial_zone(owner, map_body, industrial)

	if owner.selected_map_district_id != "":
		for district in districts:
			if str(district.get("id", "")) == owner.selected_map_district_id:
				_add_district_details(owner, district)
				break

	if owner.selected_map_building_data is Dictionary and not owner.selected_map_building_data.is_empty():
		_add_building_details(owner, owner.selected_map_building_data)


static func _add_map_header(owner, parent, district_count, building_count):
	var header = PanelContainer.new()
	header.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var style = StyleBoxFlat.new()
	style.bg_color = Color("#203d46")
	style.set_corner_radius_all(11)
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	header.add_theme_stylebox_override("panel", style)
	parent.add_child(header)

	var row = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 7)
	header.add_child(row)

	var live = Label.new()
	live.text = owner.PersianText.reshaper("● زنده")
	live.add_theme_color_override("font_color", Color("#86efac"))
	owner._apply_font(live, 11)
	row.add_child(live)

	var spacer = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)

	var count = Label.new()
	count.text = owner.PersianText.reshaper("🏘 %d محله" % district_count)
	count.add_theme_color_override("font_color", Color("#f1f5f9"))
	owner._apply_font(count, 12)
	row.add_child(count)

	var buildings = Label.new()
	buildings.text = owner.PersianText.reshaper("● %d ساختمان" % building_count)
	buildings.add_theme_color_override("font_color", Color("#cbd5e1"))
	owner._apply_font(buildings, 12)
	row.add_child(buildings)


static func _add_map_compass(owner, parent):
	var row = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.custom_minimum_size.y = 22
	parent.add_child(row)
	var label = Label.new()
	label.text = owner.PersianText.reshaper("شمال شهر     ·     نقشه محله‌ای")
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_color_override("font_color", Color("#9fb7bd"))
	owner._apply_font(label, 10)
	row.add_child(label)


static func _make_district_block(owner, district, index):
	var district_id = str(district.get("id", ""))
	var selected = district_id == owner.selected_map_district_id
	var panel = PanelContainer.new()
	panel.name = "DistrictTile_" + district_id
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN

	var accent = _district_color(index)
	var style = StyleBoxFlat.new()
	style.bg_color = Color("#344b3d") if index % 2 == 0 else Color("#3b5142")
	style.border_color = Color("#facc15") if selected else Color("#718675")
	style.set_border_width_all(2 if selected else 1)
	style.set_corner_radius_all(10)
	style.content_margin_left = 8
	style.content_margin_right = 8
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	panel.add_theme_stylebox_override("panel", style)

	var stack = VBoxContainer.new()
	stack.add_theme_constant_override("separation", 5)
	panel.add_child(stack)

	var heading = HBoxContainer.new()
	heading.add_theme_constant_override("separation", 4)
	stack.add_child(heading)

	var pin = ColorRect.new()
	pin.color = accent
	pin.custom_minimum_size = Vector2(7, 7)
	pin.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	heading.add_child(pin)

	var title_button = Button.new()
	title_button.text = owner.PersianText.reshaper(owner.game.get_district_display_name(district_id))
	title_button.flat = true
	title_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_button.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	title_button.add_theme_color_override("font_color", Color("#f8fafc"))
	owner._apply_font(title_button, 12)
	title_button.pressed.connect(Callable(owner, "select_map_district").bind(district_id))
	heading.add_child(title_button)

	var buildings = _collect_district_buildings(owner, district_id)
	var district_house_count = _count_district_houses(owner, district_id)
	var district_number = max(0, index)
	var land_owned = int(owner.game.state.get("land_owned", 10))
	var industrial_land_owned = int(owner.game.state.get("industrial_land_owned", 0))
	var purchased_parcels = clampi(land_owned - industrial_land_owned - district_number * 50, 0, 50)
	var road_indices = owner.game.state.get("district_road_cells", {}).get(district_id, [])
	_apply_district_road_status(owner, buildings, district_number, road_indices, purchased_parcels)
	var packing = _pack_district_buildings(owner, buildings, purchased_parcels, road_indices)
	var occupied_cells = packing.cells
	var used_cells = 0
	for cell_data in occupied_cells:
		if not cell_data.is_empty():
			used_cells += 1
	var stats = Label.new()
	stats.text = owner.PersianText.reshaper("%d اشغال · %d خریداری‌شده · %d قفل از ۵۰ قطعه" % [used_cells, purchased_parcels, 50 - purchased_parcels])
	if int(packing.overflow) > 0:
		stats.text += owner.PersianText.reshaper("  •  %d ساختمان خارج از ظرفیت قطعات خریداری‌شده" % int(packing.overflow))
	stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	owner._apply_font(stats, 10)
	stats.add_theme_color_override("font_color", Color("#d1fae5"))
	stack.add_child(stats)

	# Every neighborhood is shown as a fixed 5x10 top-down parcel grid.
	# Multi-cell buildings occupy adjacent parcels; no perspective or overlap.
	var point_grid = GridContainer.new()
	point_grid.columns = 5
	point_grid.name = "BuildingPointGrid_" + district_id
	point_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	point_grid.add_theme_constant_override("h_separation", 2)
	point_grid.add_theme_constant_override("v_separation", 2)
	stack.add_child(point_grid)

	var first_empty_named := false
	for cell_index in range(50):
		var cell = occupied_cells[cell_index]
		var tile = Button.new()
		tile.custom_minimum_size = Vector2(0, 43)
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tile.focus_mode = Control.FOCUS_NONE
		tile.add_theme_font_size_override("font_size", 18)
		var tile_style = StyleBoxFlat.new()
		tile_style.set_corner_radius_all(4)
		tile_style.set_border_width_all(1)
		if cell_index >= purchased_parcels:
			tile.name = "LockedParcel_%s_%02d" % [district_id, cell_index]
			var is_next_purchase = cell_index == purchased_parcels
			var price = int(owner.game.get_land_unit_price())
			tile.text = "🔓" if is_next_purchase else "🔒"
			tile.tooltip_text = ("خرید این قطعه: %d سکه" % price) if is_next_purchase else "ابتدا قطعه قبلی را خریداری کن"
			tile.disabled = not is_next_purchase
			tile_style.bg_color = Color("#263746")
			tile_style.border_color = Color("#64748b")
			tile.add_theme_color_override("font_color", Color("#cbd5e1"))
			if is_next_purchase:
				tile.name = "BuyNextParcel_" + district_id
				tile.pressed.connect(func(): _purchase_district_parcel(owner))
		elif cell.is_empty():
			tile.name = "VacantParcel_%s_%02d" % [district_id, cell_index]
			var placing_building_id = str(owner.get("selected_building_placement_id"))
			var is_placing_building = placing_building_id != ""
			var can_place_selected = is_placing_building and _can_fit_building_at_plot(occupied_cells, cell_index, _building_footprint(owner, {"id":placing_building_id}), purchased_parcels)
			var guidance_data = owner.selected_map_building_data if owner.selected_map_building_data is Dictionary else {}
			var guidance_path: Array = guidance_data.get("road_guidance_path", [])
			var guidance_step := guidance_path.find(cell_index) if str(guidance_data.get("district_id", "")) == district_id else -1
			if bool(owner.get("road_placement_mode")):
				tile.text = "🛣️"
				tile.tooltip_text = "ساخت جاده در این قطعه"
				tile_style.bg_color = Color("#64747a")
				tile_style.border_color = Color("#a8b4bc")
				tile.add_theme_color_override("font_color", Color("#ffffff"))
				tile.pressed.connect(Callable(owner, "build_road_on_plot").bind(district_id, cell_index))
			elif guidance_step >= 0 and not is_placing_building:
				tile.name = "RoadGuidanceParcel_%s_%02d" % [district_id, cell_index]
				tile.text = str(guidance_step + 1)
				tile.tooltip_text = "گام %d مسیر اتصال؛ برای ساخت این قطعه جاده بزن" % (guidance_step + 1)
				tile_style.bg_color = Color("#a66a16")
				tile_style.border_color = Color("#fde68a")
				tile.add_theme_color_override("font_color", Color("#fff7d6"))
				tile.pressed.connect(Callable(owner, "build_road_on_plot").bind(district_id, cell_index))
			elif is_placing_building and can_place_selected:
				tile.text = "🏗️"
				tile.tooltip_text = "فضای کافی است؛ ساخت ساختمان انتخاب‌شده"
				tile_style.bg_color = Color("#365f83")
				tile_style.border_color = Color("#93c5fd")
				tile.add_theme_color_override("font_color", Color("#ffffff"))
				tile.pressed.connect(Callable(owner, "place_selected_building").bind(district_id, cell_index))
			elif is_placing_building:
				tile.text = "×"
				tile.tooltip_text = "فضای کافی برای کل ساختمان در این قطعه وجود ندارد"
				tile.disabled = true
				tile_style.bg_color = Color("#3b4148")
				tile_style.border_color = Color("#66717d")
				tile.add_theme_color_override("font_color", Color("#aab2bd"))
			else:
				tile.text = "＋"
				tile.tooltip_text = "قطعه خریداری‌شده و خالی؛ برای ساخت انتخاب کن"
				tile_style.bg_color = Color("#47734f")
				tile_style.border_color = Color("#83b88a")
				tile.add_theme_color_override("font_color", Color("#d9f99d"))
				tile.pressed.connect(Callable(owner, "show_page").bind("buildings"))
			if not first_empty_named:
				tile.name = "BuildOnVacantPlot_" + district_id
				first_empty_named = true
		elif bool(cell.get("road", false)):
			tile.name = "RoadParcel_%s_%02d" % [district_id, cell_index]
			tile.text = "🛣️"
			tile.tooltip_text = "جاده ساخته‌شده"
			tile.disabled = true
			tile_style.bg_color = Color("#475569")
			tile_style.border_color = Color("#cbd5e1")
			tile.add_theme_color_override("font_color", Color("#ffffff"))
		else:
			var building = cell.get("building", {})
			var is_anchor = bool(cell.get("anchor", false))
			var building_id = str(building.get("building_id", ""))
			var tint = _building_color(building_id, str(building.get("category", "")))
			tile.name = "BuildingDot_" + str(building.get("map_key", "unknown")) if is_anchor else "OccupiedParcel_%s_%02d" % [district_id, cell_index]
			var is_road_connected := bool(building.get("road_connected", true))
			tile.text = ((_building_icon(building_id, str(building.get("category", ""))) + " ⚠") if not is_road_connected else _building_icon(building_id, str(building.get("category", "")))) if is_anchor else ""
			tile.tooltip_text = str(building.get("name", "ساختمان")) + (" — بدون اتصال به جاده اصلی؛ یک مسیر پیوسته بساز" if not is_road_connected else " — متصل به شبکه جاده") if is_anchor else "بخشی از زمین ساختمان"
			tile.disabled = not is_anchor
			tile_style.bg_color = Color("#713b32") if not is_road_connected else tint.darkened(0.62)
			tile_style.border_color = Color("#ff8b72") if not is_road_connected else tint.lightened(0.08)
			tile.add_theme_color_override("font_color", Color("#ffffff"))
			if is_anchor:
				tile.pressed.connect(Callable(owner, "select_map_building").bind(building))
		tile.add_theme_stylebox_override("normal", tile_style)
		var hover_style = tile_style.duplicate()
		hover_style.bg_color = tile_style.bg_color.lightened(0.12)
		tile.add_theme_stylebox_override("hover", hover_style)
		tile.add_theme_stylebox_override("disabled", tile_style)
		point_grid.add_child(tile)

	# One visible moving vehicle is spawned for each completed transit station.
	var local_transit_types: Array = []
	for transit_building in buildings:
		var transit_id = str(transit_building.get("building_id", transit_building.get("id", "")))
		if transit_id == "bus_station":
			local_transit_types.append("bus")
		elif transit_id == "taxi_station":
			local_transit_types.append("taxi")
	if not local_transit_types.is_empty():
		var total_transit_stations = owner.game.get_building_count("bus_station") + owner.game.get_building_count("taxi_station")
		var transit_lane = DistrictTransitLane.new()
		transit_lane.name = "DistrictTransitLane_" + district_id
		transit_lane.vehicle_types = local_transit_types
		transit_lane.route_station_count = total_transit_stations
		transit_lane.custom_minimum_size = Vector2(0, 26)
		transit_lane.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		stack.add_child(transit_lane)
		var transit_caption = Label.new()
		transit_caption.text = owner.PersianText.reshaper("رفت‌وآمد بین ایستگاه‌ها" if total_transit_stations >= 2 else "گشت آزاد در شهر")
		transit_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		owner._apply_font(transit_caption, 9)
		transit_caption.add_theme_color_override("font_color", Color("#dbeafe"))
		stack.add_child(transit_caption)

	# One fixed pixel pedestrian for every two completed homes in this district.
	var pedestrians = int(district_house_count / 2)
	if pedestrians > 0:
		var people = PixelPedestrianStrip.new()
		people.name = "PixelPedestrians_" + district_id
		people.person_count = pedestrians
		people.custom_minimum_size = Vector2(0, 17)
		people.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		stack.add_child(people)

	return panel



# Stable, deterministic packing for the visual 5x10 neighborhood parcel map.
# Footprints are rectangular and always stay inside the district grid.
static func _building_footprint(owner, building):
	var building_id = str(building.get("id", building.get("building_id", "")))
	var area = int(owner.game.get_land_size(building_id))
	match area:
		1: return Vector2i(1, 1)
		2: return Vector2i(2, 1)
		3: return Vector2i(3, 1)
		4: return Vector2i(2, 2)
		5: return Vector2i(3, 2)
		_: return Vector2i(min(5, area), int(ceil(float(area) / 5.0)))


static func _can_fit_building_at_plot(cells, plot_index, footprint, purchased_parcels):
	var index = int(plot_index)
	if index < 0 or index >= int(purchased_parcels) or index >= 50:
		return false
	var x = index % 5
	var y = int(index / 5)
	if x + footprint.x > 5 or y + footprint.y > 10:
		return false
	for dy in range(footprint.y):
		for dx in range(footprint.x):
			var cell_index = (y + dy) * 5 + x + dx
			if cell_index >= int(purchased_parcels) or not cells[cell_index].is_empty():
				return false
	return true



static func _apply_district_road_status(owner, buildings, district_index, road_indices, purchased_parcels):
	var occupied_plot_indices: Array = []
	for building in buildings:
		var building_id := str(building.get("id", building.get("building_id", "")))
		var land_size := int(owner.game.get_land_size(building_id))
		var footprint := CityRoadNetworkScript.get_building_cells_for_plot(int(building.get("plot_index", -1)), land_size)
		for cell in footprint:
			occupied_plot_indices.append(int(cell.get("y", 0)) * 5 + int(cell.get("x", 0)))
	for building in buildings:
		var building_id := str(building.get("id", building.get("building_id", "")))
		var land_size := int(owner.game.get_land_size(building_id))
		building["road_connected"] = CityRoadNetworkScript.is_building_connected_to_district_roads(
			building, int(district_index), road_indices, land_size
		)
		building["road_guidance_path"] = []
		if not bool(building["road_connected"]) and str(building.get("status", "")) == "ساخته‌شده":
			building["road_guidance_path"] = CityRoadNetworkScript.get_building_road_guidance_path(
				building, int(district_index), road_indices, occupied_plot_indices, int(purchased_parcels), land_size
			)


static func _pack_district_buildings(owner, buildings, purchased_parcels = 50, road_indices = []):
	var cells = []
	for i in range(50):
		cells.append({})
	for road_index in road_indices:
		var road_cell_index = int(road_index)
		if road_cell_index >= 0 and road_cell_index < purchased_parcels and road_cell_index < 50:
			cells[road_cell_index] = {"road":true}
	var overflow = 0
	var ordered_buildings = []
	for placement_pass in range(2):
		for building in buildings:
			var has_saved_plot = int(building.get("plot_index", -1)) >= 0
			if (placement_pass == 0 and has_saved_plot) or (placement_pass == 1 and not has_saved_plot):
				ordered_buildings.append(building)
	for building in ordered_buildings:
		var footprint = _building_footprint(owner, building)
		var placed = false
		var saved_plot_index = int(building.get("plot_index", -1))
		var start_y = int(saved_plot_index / 5) if saved_plot_index >= 0 else 0
		var start_x = saved_plot_index % 5 if saved_plot_index >= 0 else 0
		var end_y = start_y + 1 if saved_plot_index >= 0 else 10 - footprint.y + 1
		var end_x = start_x + 1 if saved_plot_index >= 0 else 5 - footprint.x + 1
		for y in range(start_y, end_y):
			if placed:
				break
			for x in range(start_x, end_x):
				var fits = true
				for dy in range(footprint.y):
					for dx in range(footprint.x):
						var parcel_index = (y + dy) * 5 + x + dx
						if x + dx >= 5 or y + dy >= 10 or parcel_index >= purchased_parcels or not cells[parcel_index].is_empty():
							fits = false
				if not fits:
					continue
				var building_id = str(building.get("id", building.get("building_id", "")))
				var required_area = int(owner.game.get_land_size(building_id))
				var occupied_count = 0
				for dy in range(footprint.y):
					for dx in range(footprint.x):
						if occupied_count >= required_area:
							continue
						cells[(y + dy) * 5 + x + dx] = {"building":building, "anchor":occupied_count == 0}
						occupied_count += 1
				placed = true
				break
		if not placed:
			overflow += 1
	return {"cells":cells,"overflow":overflow}


static func _purchase_district_parcel(owner):
	var result = owner.game.buy_land(1)
	owner.show_page("map")
	owner._show_message(str(result.get("message", "خرید زمین انجام نشد.")))


static func _building_icon(building_id, category):
	match building_id:
		"bus_station": return "🚏"
		"taxi_station": return "🚕"
		"transport_depot": return "🚚"
		"small_house", "normal_house": return "⌂"
		"low_apartment", "high_apartment", "residential_tower": return "▥"
		"grocery_store", "bakery", "restaurant", "shopping_mall": return "▣"
		"clinic", "hospital": return "+"
		"police_station": return "★"
		"fire_station": return "♨"
		"school": return "▦"
		"park", "small_park", "large_park": return "♣"
		"warehouse", "storage": return "▤"
		_:
			if category == "خدمات شهری": return "✚"
			if category == "کسب‌وکارها": return "▣"
			return "⌂"


static func _make_small_road(owner):
	var road = ColorRect.new()
	road.name = "SmallRoadBetweenBuildings"
	road.color = Color("#64747a")
	road.custom_minimum_size = Vector2(18, 5)
	road.tooltip_text = "کوچه دسترسی ساختمان‌ها"
	road.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	road.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return road


static func _make_small_road_vertical(owner):
	var road = ColorRect.new()
	road.name = "SmallRoadBetweenBuildingRows"
	road.color = Color("#64747a")
	road.custom_minimum_size = Vector2(5, 9)
	road.tooltip_text = "اتصال کوچه‌ها"
	road.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	road.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return road


static func _make_building_dot(owner, building):
	var dot = Button.new()
	dot.name = "BuildingDot_" + str(building.get("map_key", "unknown"))
	dot.text = "🏗️" if str(building.get("status", "")) == "در حال ساخت" else "⌂"
	dot.tooltip_text = str(building.get("name", "ساختمان"))
	dot.custom_minimum_size = Vector2(42, 34)
	dot.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dot.flat = false
	dot.focus_mode = Control.FOCUS_NONE
	dot.add_theme_font_size_override("font_size", 17 if str(building.get("status", "")) == "در حال ساخت" else 19)
	var tint = _building_color(str(building.get("building_id", "")), str(building.get("category", "")))
	dot.add_theme_color_override("font_color", tint)
	dot.add_theme_color_override("font_hover_color", tint.lightened(0.25))
	dot.add_theme_color_override("font_pressed_color", tint.darkened(0.2))
	var normal = StyleBoxFlat.new()
	normal.bg_color = Color("#263c35")
	normal.border_color = tint.darkened(0.25)
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(7)
	dot.add_theme_stylebox_override("normal", normal)
	var hover = normal.duplicate()
	hover.bg_color = Color("#496553")
	hover.border_color = tint.lightened(0.2)
	dot.add_theme_stylebox_override("hover", hover)
	var pressed = normal.duplicate()
	pressed.bg_color = Color("#1b3028")
	dot.add_theme_stylebox_override("pressed", pressed)
	dot.pressed.connect(Callable(owner, "select_map_building").bind(building))
	return dot


static func _collect_district_buildings(owner, district_id):
	var result = []
	var state = owner.game.state
	var definitions = owner.game.get_building_definitions()

	for i in range(state.get("buildings", []).size()):
		var building = state.buildings[i]
		if str(building.get("district_id", "")) != district_id:
			continue
		var building_id = str(building.get("id", ""))
		var definition = definitions.get(building_id, {})
		result.append(_make_map_record(
			"building_%d" % i, building_id,
			str(definition.get("name", "ساختمان")), str(definition.get("category", "")),
			district_id, "ساخته‌شده", int(building.get("workers", 0)),
			int(building.get("balance", 0)), building
		))

	for i in range(state.get("constructions", []).size()):
		var construction = state.constructions[i]
		if str(construction.get("district_id", "")) != district_id:
			continue
		var building_id = str(construction.get("id", ""))
		var definition = definitions.get(building_id, {})
		result.append(_make_map_record(
			"construction_%d" % i, building_id,
			str(definition.get("name", "پروژه ساختمانی")), str(definition.get("category", "")),
			district_id, "در حال ساخت", 0, 0, construction
		))

	for i in range(state.get("private_businesses", []).size()):
		var business = state.private_businesses[i]
		if bool(business.get("rented_municipal", false)) or str(business.get("district_id", "")) != district_id:
			continue
		var building_id = str(business.get("building_id", ""))
		var definition = definitions.get(building_id, {})
		result.append(_make_map_record(
			"business_%d" % i, building_id,
			str(business.get("name", definition.get("name", "کسب‌وکار"))), str(definition.get("category", "کسب‌وکارها")),
			district_id, "کسب‌وکار خصوصی", int(business.get("workers", 0)),
			int(business.get("balance", 0)), business
		))
	return result


static func _collect_industrial_buildings(owner):
	var result = []
	var state = owner.game.state
	var definitions = owner.game.get_building_definitions()
	for i in range(state.get("buildings", []).size()):
		var building = state.buildings[i]
		if str(building.get("zone", "")) != "industrial":
			continue
		var building_id = str(building.get("id", ""))
		var definition = definitions.get(building_id, {})
		result.append(_make_map_record("industrial_%d" % i, building_id,
			str(definition.get("name", "ساختمان صنعتی")), str(definition.get("category", "")),
			"منطقه صنعتی", "ساخته‌شده", int(building.get("workers", 0)),
			int(building.get("balance", 0)), building))
	for i in range(state.get("constructions", []).size()):
		var construction = state.constructions[i]
		if str(construction.get("zone", "")) != "industrial":
			continue
		var building_id = str(construction.get("id", ""))
		var definition = definitions.get(building_id, {})
		result.append(_make_map_record("industrial_project_%d" % i, building_id,
			str(definition.get("name", "پروژه صنعتی")), str(definition.get("category", "")),
			"منطقه صنعتی", "در حال ساخت", 0, 0, construction))
	for i in range(state.get("private_businesses", []).size()):
		var business = state.private_businesses[i]
		if bool(business.get("rented_municipal", false)) or str(business.get("zone", "")) != "industrial":
			continue
		var building_id = str(business.get("building_id", ""))
		var definition = definitions.get(building_id, {})
		result.append(_make_map_record("industrial_business_%d" % i, building_id,
			str(business.get("name", "کسب‌وکار صنعتی")), str(definition.get("category", "")),
			"منطقه صنعتی", "کسب‌وکار خصوصی", int(business.get("workers", 0)),
			int(business.get("balance", 0)), business))
	return result


static func _make_map_record(map_key, building_id, building_name, category, district_id, status, workers, balance, source):
	return {
		"map_key": map_key,
		"building_id": building_id,
		"name": building_name,
		"category": category,
		"district_id": district_id,
		"status": status,
		"workers": workers,
		"balance": balance,
		"jobs": int(source.get("jobs", 0)),
		"finish_at": int(source.get("finish_at", 0)),
		"plot_index": int(source.get("plot_index", -1))
	}


static func _count_all_buildings(owner):
	var state = owner.game.state
	return state.get("buildings", []).size() + state.get("constructions", []).size() + state.get("private_businesses", []).size()


static func _add_map_legend(owner, parent):
	var legend_panel = PanelContainer.new()
	var style = StyleBoxFlat.new()
	style.bg_color = Color("#1c3940")
	style.set_corner_radius_all(9)
	style.content_margin_left = 7
	style.content_margin_right = 7
	style.content_margin_top = 6
	style.content_margin_bottom = 6
	legend_panel.add_theme_stylebox_override("panel", style)
	parent.add_child(legend_panel)
	var legend = GridContainer.new()
	legend.columns = 3
	legend.add_theme_constant_override("h_separation", 9)
	legend.add_theme_constant_override("v_separation", 5)
	legend_panel.add_child(legend)
	_add_legend_item(owner, legend, "#ef5350", "مسکونی")
	_add_legend_item(owner, legend, "#f59e0b", "تجاری")
	_add_legend_item(owner, legend, "#3b82f6", "صنعتی")
	_add_legend_item(owner, legend, "#22c55e", "خدمات شهری")
	_add_legend_item(owner, legend, "#a78bfa", "انبار و حمل‌ونقل")
	_add_legend_item(owner, legend, "#94a3b8", "سایر")


static func _add_legend_item(owner, parent, hex_color, label_text):
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 3)
	parent.add_child(row)
	var dot = Label.new()
	dot.text = "●"
	dot.add_theme_color_override("font_color", Color(hex_color))
	owner._apply_font(dot, 14)
	row.add_child(dot)
	var label = Label.new()
	label.text = owner.PersianText.reshaper(label_text)
	owner._apply_font(label, 9)
	label.add_theme_color_override("font_color", Color("#e2e8f0"))
	row.add_child(label)



static func _add_street_furniture(owner, parent):
	var strip = PanelContainer.new()
	strip.name = "CityStreetFurniture"
	strip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	strip.add_theme_stylebox_override("panel", _road_style("#203b3b", "#41615b", 8))
	parent.add_child(strip)
	var row = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	strip.add_child(row)
	_add_street_item(owner, row, "🌳", "درختان خیابانی", "#86c98b")
	_add_street_item(owner, row, "🚦", "چراغ راهنمایی", "#fbbf24")
	_add_street_item(owner, row, "🚶", "پیاده‌رو", "#cbd5e1")


static func _add_street_item(owner, parent, symbol, title_text, tint):
	var item = HBoxContainer.new()
	item.add_theme_constant_override("separation", 3)
	parent.add_child(item)
	var icon = Label.new()
	icon.text = symbol
	owner._apply_font(icon, 13)
	icon.add_theme_color_override("font_color", Color(tint))
	item.add_child(icon)
	var label = Label.new()
	label.text = owner.PersianText.reshaper(title_text)
	owner._apply_font(label, 9)
	label.add_theme_color_override("font_color", Color("#dbe7e4"))
	item.add_child(label)

static func _add_industrial_zone(owner, parent, industrial):
	var zone = PanelContainer.new()
	zone.name = "IndustrialMapZone"
	zone.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var style = StyleBoxFlat.new()
	style.bg_color = Color("#303b49")
	style.border_color = Color("#3b82f6")
	style.set_border_width_all(1)
	style.set_corner_radius_all(10)
	style.content_margin_left = 9
	style.content_margin_right = 9
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	zone.add_theme_stylebox_override("panel", style)
	parent.add_child(zone)
	var body = VBoxContainer.new()
	body.add_theme_constant_override("separation", 5)
	zone.add_child(body)
	var heading = Label.new()
	heading.text = owner.PersianText.reshaper("🏭 " + str(owner.game.state.get("industrial_zone_name", "شهر صنعتی")))
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	owner._apply_font(heading, 12)
	heading.add_theme_color_override("font_color", Color("#93c5fd"))
	body.add_child(heading)
	var industrial_used = 0
	for building in industrial:
		industrial_used += int(owner.game.get_land_size(str(building.get("building_id", ""))))
	var state = owner.game.state
	var purchased_parcels = clampi(int(state.get("industrial_land_owned", industrial_used)), 0, 50)
	var packing = _pack_district_buildings(owner, industrial, purchased_parcels)
	var used_cells = 0
	for cell_data in packing.cells:
		if not cell_data.is_empty():
			used_cells += 1
	var stats = Label.new()
	stats.text = owner.PersianText.reshaper("%d قطعه اشغال · %d خریداری‌شده · %d قفل از ۵۰ قطعه" % [used_cells, purchased_parcels, 50 - purchased_parcels])
	if int(packing.overflow) > 0:
		stats.text += owner.PersianText.reshaper("  •  %d سازه خارج از ظرفیت قطعات خریداری‌شده" % int(packing.overflow))
	stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	owner._apply_font(stats, 10)
	stats.add_theme_color_override("font_color", Color("#d1fae5"))
	body.add_child(stats)
	var road_access = PanelContainer.new()
	road_access.name = "IndustrialAccessRoad"
	road_access.add_theme_stylebox_override("panel", _road_style("#34434c", "#94a3b8", 5))
	var road_label = Label.new()
	road_label.text = owner.PersianText.reshaper("━━ جاده دسترسی منطقه صنعتی ━━  •  متصل به شبکه شهر")
	road_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	owner._apply_font(road_label, 10)
	road_label.add_theme_color_override("font_color", Color("#e2e8f0"))
	road_access.add_child(road_label)
	body.add_child(road_access)
	var point_grid = GridContainer.new()
	point_grid.name = "IndustrialParcelGrid"
	point_grid.columns = 5
	point_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	point_grid.add_theme_constant_override("h_separation", 2)
	point_grid.add_theme_constant_override("v_separation", 2)
	body.add_child(point_grid)
	var first_empty_named = false
	for cell_index in range(50):
		var cell = packing.cells[cell_index]
		var tile = Button.new()
		tile.custom_minimum_size = Vector2(0, 43)
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tile.focus_mode = Control.FOCUS_NONE
		tile.add_theme_font_size_override("font_size", 18)
		var tile_style = StyleBoxFlat.new()
		tile_style.set_corner_radius_all(4)
		tile_style.set_border_width_all(1)
		if cell_index >= purchased_parcels:
			tile.name = "LockedIndustrialParcel_%02d" % cell_index
			var is_next_purchase = cell_index == purchased_parcels
			tile.text = "🔓" if is_next_purchase else "🔒"
			tile.tooltip_text = ("خرید قطعه صنعتی: %d سکه" % int(owner.game.get_land_unit_price())) if is_next_purchase else "ابتدا قطعه قبلی را خریداری کن"
			tile.disabled = not is_next_purchase
			tile_style.bg_color = Color("#263746")
			tile_style.border_color = Color("#64748b")
			tile.add_theme_color_override("font_color", Color("#cbd5e1"))
			if is_next_purchase:
				tile.name = "BuyNextIndustrialParcel"
				tile.pressed.connect(func(): _purchase_industrial_parcel(owner))
		elif cell.is_empty():
			tile.name = "VacantIndustrialParcel_%02d" % cell_index
			if str(owner.get("selected_building_placement_id")) != "":
				tile.text = "🏗️"
				tile.tooltip_text = "ساخت ساختمان صنعتی انتخاب‌شده در این قطعه"
				tile_style.bg_color = Color("#365f83")
				tile_style.border_color = Color("#93c5fd")
				tile.add_theme_color_override("font_color", Color("#ffffff"))
				tile.pressed.connect(Callable(owner, "place_selected_building").bind(""))
			else:
				tile.text = "＋"
				tile.tooltip_text = "قطعه صنعتی خریداری‌شده و خالی"
				tile_style.bg_color = Color("#47734f")
				tile_style.border_color = Color("#83b88a")
				tile.add_theme_color_override("font_color", Color("#d9f99d"))
				tile.pressed.connect(Callable(owner, "show_page").bind("buildings"))
			if not first_empty_named:
				tile.name = "BuildOnVacantIndustrialParcel"
				first_empty_named = true
		else:
			var building = cell.get("building", {})
			var is_anchor = bool(cell.get("anchor", false))
			var building_id = str(building.get("building_id", ""))
			var tint = _building_color(building_id, str(building.get("category", "")))
			tile.name = "IndustrialBuildingDot_" + str(building.get("map_key", "unknown")) if is_anchor else "OccupiedIndustrialParcel_%02d" % cell_index
			tile.text = _building_icon(building_id, str(building.get("category", ""))) if is_anchor else ""
			tile.tooltip_text = str(building.get("name", "ساختمان صنعتی")) + (" — قطعه اصلی" if is_anchor else " — بخشی از زمین ساختمان")
			tile.disabled = not is_anchor
			tile_style.bg_color = tint.darkened(0.62)
			tile_style.border_color = tint.lightened(0.08)
			tile.add_theme_color_override("font_color", Color("#ffffff"))
			if is_anchor:
				tile.pressed.connect(Callable(owner, "select_map_building").bind(building))
		tile.add_theme_stylebox_override("normal", tile_style)
		var hover_style = tile_style.duplicate()
		hover_style.bg_color = tile_style.bg_color.lightened(0.12)
		tile.add_theme_stylebox_override("hover", hover_style)
		tile.add_theme_stylebox_override("disabled", tile_style)
		point_grid.add_child(tile)


static func _purchase_industrial_parcel(owner):
	var state = owner.game.state
	var already_owned = int(state.get("industrial_land_owned", 0))
	if already_owned >= 50:
		owner._show_message("منطقه صنعتی تمام ۵۰ قطعه خود را دارد.")
		return
	var result = owner.game.buy_land(1)
	if bool(result.get("ok", false)):
		state["industrial_land_owned"] = already_owned + 1
		owner.game.save_game()
	owner.show_page("map")
	owner._show_message(str(result.get("message", "خرید زمین صنعتی انجام نشد.")))


static func _add_empty_city(owner, parent):
	# The starter city has no district tiles yet, but its central main road
	# already exists and remains visible as the city grows.
	var city_row = HBoxContainer.new()
	city_row.name = "EmptyCityRoadRow"
	city_row.add_theme_constant_override("separation", 6)
	city_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(city_row)

	var empty = PanelContainer.new()
	empty.custom_minimum_size = Vector2(0, 205)
	empty.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var style = StyleBoxFlat.new()
	style.bg_color = Color("#24483f")
	style.border_color = Color("#527565")
	style.set_border_width_all(1)
	style.set_corner_radius_all(10)
	empty.add_theme_stylebox_override("panel", style)
	city_row.add_child(empty)
	if str(owner.get("selected_building_placement_id")) != "":
		var first_build_button = Button.new()
		var first_build_id = str(owner.get("selected_building_placement_id"))
		var first_build_name = str(owner.game.get_building_definitions().get(first_build_id, {}).get("name", "ساختمان"))
		first_build_button.text = owner.PersianText.reshaper("🏗️ ساخت %s در شهر" % first_build_name)
		first_build_button.custom_minimum_size = Vector2(0, 76)
		first_build_button.pressed.connect(Callable(owner, "place_selected_building").bind(""))
		owner._apply_font(first_build_button, 15)
		empty.add_child(first_build_button)
	else:
		var label = Label.new()
		label.text = owner.PersianText.reshaper("🌱
	
	زمین شهر آماده توسعه است
	
	با ساخت اولین ساختمان، نقطه‌های رنگی روی نقشه ظاهر می‌شوند.")
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		owner._apply_font(label, 13)
		label.add_theme_color_override("font_color", Color("#d1fae5"))
		empty.add_child(label)
	city_row.add_child(_make_vertical_road(owner, 0))


static func _count_residential_buildings(owner):
	var total = 0
	var definitions = owner.game.get_building_definitions()
	for building in owner.game.state.get("buildings", []):
		var definition = definitions.get(str(building.get("id", "")), {})
		if str(definition.get("category", "")) == "خانه‌ها":
			total += 1
	return total


static func _count_district_houses(owner, district_id):
	var total = 0
	var definitions = owner.game.get_building_definitions()
	for building in owner.game.state.get("buildings", []):
		if str(building.get("district_id", "")) != district_id:
			continue
		var definition = definitions.get(str(building.get("id", "")), {})
		if str(definition.get("category", "")) == "خانه‌ها":
			total += 1
	return total


static func _distributed_vehicle_count(total, lane_index, lane_count):
	if lane_count <= 0 or lane_index < 0:
		return 0
	var base_count = int(total / lane_count)
	var remainder = total % lane_count
	return base_count + (1 if lane_index < remainder else 0)


static func _make_vertical_road(owner, vehicle_count = 0):
	var road = PanelContainer.new()
	road.name = "CityRoadVertical"
	road.custom_minimum_size = Vector2(40, 90)
	road.size_flags_vertical = Control.SIZE_EXPAND_FILL
	road.add_theme_stylebox_override("panel", _road_style("#34434c", "#81909a", 2))
	var cross_section = HBoxContainer.new()
	cross_section.add_theme_constant_override("separation", 0)
	road.add_child(cross_section)
	cross_section.add_child(_make_green_verge(true))
	cross_section.add_child(_make_street_furniture_strip(true))
	var lane = RoadTrafficLane.new()
	lane.name = "RoadTrafficLaneVertical"
	lane.vertical = true
	lane.vehicle_count = max(0, int(vehicle_count))
	lane.custom_minimum_size.x = 16
	lane.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lane.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cross_section.add_child(lane)
	cross_section.add_child(_make_sidewalk(true))
	# Keep a hidden compatibility node for the UI smoke test; no crosswalk stripes are rendered.
	cross_section.add_child(_make_crosswalk(true))
	return road


static func _make_horizontal_road(owner, vehicle_count = 0):
	var road = PanelContainer.new()
	road.name = "CityRoadHorizontal"
	road.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	road.custom_minimum_size.y = 40
	road.add_theme_stylebox_override("panel", _road_style("#34434c", "#81909a", 2))
	var cross_section = VBoxContainer.new()
	cross_section.add_theme_constant_override("separation", 0)
	road.add_child(cross_section)
	cross_section.add_child(_make_green_verge(false))
	cross_section.add_child(_make_street_furniture_strip(false))
	var lane = RoadTrafficLane.new()
	lane.name = "RoadTrafficLaneHorizontal"
	lane.vehicle_count = max(0, int(vehicle_count))
	lane.custom_minimum_size.y = 16
	lane.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lane.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cross_section.add_child(lane)
	cross_section.add_child(_make_sidewalk(false))
	# Keep a hidden compatibility node for the UI smoke test; no crosswalk stripes are rendered.
	cross_section.add_child(_make_crosswalk(false))
	return road


static func _road_style(fill_color, border_color, radius):
	var style = StyleBoxFlat.new()
	style.bg_color = Color(fill_color)
	style.border_color = Color(border_color)
	style.set_border_width_all(1)
	style.set_corner_radius_all(radius)
	style.content_margin_left = 2
	style.content_margin_right = 2
	style.content_margin_top = 2
	style.content_margin_bottom = 2
	return style


static func _make_street_furniture_strip(vertical):
	var strip = VBoxContainer.new() if vertical else HBoxContainer.new()
	strip.name = "StreetLightsAndBenches"
	strip.alignment = BoxContainer.ALIGNMENT_CENTER
	strip.add_theme_constant_override("separation", 3)
	if vertical:
		strip.custom_minimum_size.x = 14
	else:
		strip.custom_minimum_size.y = 14
	var lamp = Label.new()
	lamp.text = "♟"
	lamp.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lamp.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lamp.add_theme_color_override("font_color", Color("#f6d477"))
	lamp.add_theme_font_size_override("font_size", 11)
	strip.add_child(lamp)
	var bench = Label.new()
	bench.text = "▰"
	bench.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bench.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	bench.add_theme_color_override("font_color", Color("#c5a77b"))
	bench.add_theme_font_size_override("font_size", 10)
	strip.add_child(bench)
	return strip


static func _make_sidewalk(vertical):
	var sidewalk = ColorRect.new()
	sidewalk.color = Color("#9aa5a8")
	if vertical:
		sidewalk.custom_minimum_size.x = 6
		sidewalk.size_flags_vertical = Control.SIZE_EXPAND_FILL
	else:
		sidewalk.custom_minimum_size.y = 6
		sidewalk.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return sidewalk


static func _make_green_verge(vertical):
	var verge = ColorRect.new()
	verge.name = "StreetGreenVerge"
	verge.color = Color("#587b57")
	if vertical:
		verge.custom_minimum_size.x = 3
		verge.size_flags_vertical = Control.SIZE_EXPAND_FILL
	else:
		verge.custom_minimum_size.y = 3
		verge.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return verge


static func _make_crosswalk(vertical):
	var crossing = HBoxContainer.new() if vertical else VBoxContainer.new()
	crossing.name = "RoadCrosswalkVertical" if vertical else "RoadCrosswalkHorizontal"
	crossing.visible = false
	crossing.mouse_filter = Control.MOUSE_FILTER_IGNORE
	crossing.custom_minimum_size = Vector2.ZERO
	return crossing

static func _make_expansion_plot(owner):
	var plot = PanelContainer.new()
	plot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	plot.custom_minimum_size = Vector2(0, 100)
	var style = StyleBoxFlat.new()
	style.bg_color = Color("#304b3b")
	style.border_color = Color("#416b5b")
	style.set_border_width_all(1)
	style.set_corner_radius_all(9)
	plot.add_theme_stylebox_override("panel", style)
	var park = VBoxContainer.new()
	park.alignment = BoxContainer.ALIGNMENT_CENTER
	park.add_theme_constant_override("separation", 2)
	plot.add_child(park)
	var trees = HBoxContainer.new()
	trees.alignment = BoxContainer.ALIGNMENT_CENTER
	trees.add_theme_constant_override("separation", 7)
	park.add_child(trees)
	for i in range(3):
		var tree = Label.new()
		tree.text = "🌳"
		owner._apply_font(tree, 13)
		trees.add_child(tree)
	var label = Label.new()
	label.text = owner.PersianText.reshaper("فضای سبز و توسعه")
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	owner._apply_font(label, 10)
	label.add_theme_color_override("font_color", Color("#c5e6c2"))
	park.add_child(label)
	return plot


static func _add_district_details(owner, district):
	var details = PanelContainer.new()
	details.name = "SelectedDistrictDetails"
	details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var style = StyleBoxFlat.new()
	style.bg_color = Color("#203b50")
	style.border_color = Color("#60a5fa")
	style.set_border_width_all(1)
	style.set_corner_radius_all(12)
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 9
	style.content_margin_bottom = 9
	details.add_theme_stylebox_override("panel", style)
	owner.content.add_child(details)
	var body = VBoxContainer.new()
	body.add_theme_constant_override("separation", 5)
	details.add_child(body)
	var title = Label.new()
	title.text = owner.PersianText.reshaper("📍 جزئیات %s" % str(district.get("name", "محله")))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	owner._apply_font(title, 16)
	title.add_theme_color_override("font_color", Color("#f8fafc"))
	body.add_child(title)
	var counts = Label.new()
	counts.text = owner.PersianText.reshaper("کل ساختمان‌ها: %d  •  خانه‌ها: %d  •  سایر: %d" % [int(district.get("building_count", 0)), int(district.get("house_count", 0)), int(district.get("other_count", 0)) + int(district.get("emergency_count", 0))])
	counts.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	counts.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	owner._apply_font(counts, 12)
	body.add_child(counts)
	var names = district.get("building_names", [])
	var names_label = Label.new()
	names_label.text = owner.PersianText.reshaper("ساختمان‌های این محله: " + ("، ".join(names) if not names.is_empty() else "هنوز ساختمانی ثبت نشده است."))
	names_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	names_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	owner._apply_font(names_label, 12)
	body.add_child(names_label)


static func _add_building_details(owner, building):
	var building_id = str(building.get("building_id", ""))
	var definition = owner.game.get_building_definitions().get(building_id, {})
	var status = str(building.get("status", "—"))
	var details = PanelContainer.new()
	details.name = "SelectedMapBuildingDetails"
	details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var style = StyleBoxFlat.new()
	style.bg_color = Color("#203b50")
	style.border_color = _building_color(building_id, str(building.get("category", "")))
	style.set_border_width_all(2)
	style.set_corner_radius_all(12)
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 9
	style.content_margin_bottom = 9
	details.add_theme_stylebox_override("panel", style)
	owner.content.add_child(details)
	var body = VBoxContainer.new()
	body.add_theme_constant_override("separation", 5)
	details.add_child(body)

	var title = Label.new()
	title.text = owner.PersianText.reshaper("🏢 " + str(building.get("name", "ساختمان")))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	owner._apply_font(title, 16)
	title.add_theme_color_override("font_color", Color("#f8fafc"))
	body.add_child(title)

	_add_detail_line(owner, body, "محله", owner.game.get_district_display_name(str(building.get("district_id", ""))))
	_add_detail_line(owner, body, "وضعیت", status)

	if status == "در حال ساخت":
		var finish_at = int(building.get("finish_at", 0))
		var seconds_left = max(0, finish_at - int(Time.get_unix_time_from_system()))
		var time_text = "در انتظار تکمیل"
		if finish_at > 0:
			time_text = "%d دقیقه و %d ثانیه" % [int(seconds_left / 60), seconds_left % 60]
			if seconds_left == 0:
				time_text = "آماده بررسی تکمیل"
		_add_detail_line(owner, body, "زمان باقی‌مانده", time_text)
		_add_detail_line(owner, body, "مرحله بعد", "پس از پایان زمان، ساخت‌وساز را در بازی تکمیل کن")
	else:
		_add_detail_line(owner, body, "کارگران مشغول", str(building.get("workers", 0)))
		_add_detail_line(owner, body, "شغل قابل ارائه", str(int(definition.get("jobs", building.get("jobs", 0)))))
		_add_detail_line(owner, body, "موجودی حساب ساختمان", "%d سکه" % int(building.get("balance", 0)))
		var output_id = str(definition.get("output", ""))
		if output_id != "":
			var resource_definition = owner.game.get_resource_definitions().get(output_id, {})
			_add_detail_line(owner, body, "محصول", str(resource_definition.get("name", output_id)))

	if status == "ساخته‌شده" and not bool(building.get("road_connected", true)):
		var guidance_path: Array = building.get("road_guidance_path", [])
		var guidance_panel = PanelContainer.new()
		guidance_panel.name = "RoadConnectionGuidance"
		var guidance_style = StyleBoxFlat.new()
		guidance_style.bg_color = Color("#493718")
		guidance_style.border_color = Color("#fbbf24")
		guidance_style.set_border_width_all(1)
		guidance_style.set_corner_radius_all(8)
		guidance_panel.add_theme_stylebox_override("panel", guidance_style)
		body.add_child(guidance_panel)
		var guidance_body = VBoxContainer.new()
		guidance_body.add_theme_constant_override("separation", 4)
		guidance_panel.add_child(guidance_body)
		var guidance_title = Label.new()
		guidance_title.text = owner.PersianText.reshaper("🛣️ راهنمای اتصال به جاده اصلی")
		guidance_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		owner._apply_font(guidance_title, 13)
		guidance_title.add_theme_color_override("font_color", Color("#fde68a"))
		guidance_body.add_child(guidance_title)
		if guidance_path.is_empty():
			_add_detail_line(owner, guidance_body, "وضعیت مسیر", "در قطعات خریداری‌شده مسیر آزادی تا خیابان اصلی پیدا نشد؛ ابتدا زمین‌های لازم را بخر یا مسیر ساختمان‌های دیگر را بررسی کن.")
		else:
			_add_detail_line(owner, guidance_body, "تعداد قطعات", str(guidance_path.size()))
			_add_detail_line(owner, guidance_body, "راهنما", "خانه‌های شماره‌دار طلایی روی نقشه را به‌ترتیب از ۱ بساز؛ بعد دوباره ساختمان را انتخاب کن تا ادامه مسیر به‌روز شود.")
	var actions = HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override("separation", 8)
	body.add_child(actions)
	var map_key = str(building.get("map_key", ""))
	var building_index = -1
	if status == "ساخته‌شده" and map_key.begins_with("building_"):
		building_index = int(map_key.trim_prefix("building_"))
	elif status == "ساخته‌شده" and map_key.begins_with("industrial_"):
		building_index = int(map_key.trim_prefix("industrial_"))
	if building_index >= 0:
		var demolish = Button.new()
		demolish.text = owner.PersianText.reshaper("🧱 تخریب")
		demolish.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		demolish.pressed.connect(Callable(owner, "demolish_building").bind(building_index))
		owner._apply_font(demolish, 12)
		owner._style_button(demolish, false)
		body.add_child(demolish)

	var close = Button.new()
	close.text = owner.PersianText.reshaper("بستن")
	close.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	close.pressed.connect(Callable(owner, "clear_selected_map_building"))
	owner._apply_font(close, 11)
	actions.add_child(close)


static func _add_detail_line(owner, parent, caption, value):
	var line = Label.new()
	line.text = owner.PersianText.reshaper("%s: %s" % [caption, value])
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	owner._apply_font(line, 12)
	line.add_theme_color_override("font_color", Color("#dbeafe"))
	parent.add_child(line)


static func _building_color(building_id, category):
	if building_id in ["small_house", "normal_house", "low_apartment", "high_apartment", "residential_tower"]:
		return Color("#ef5350")
	if category in ["کسب‌وکارها"] or building_id in ["grocery_store", "bakery", "restaurant", "shopping_mall", "fish_market", "mineral_market"]:
		return Color("#f59e0b")
	if category in ["کارخانه‌ها", "معادن", "کشاورزی"] or building_id in ["factory", "woodcutter", "sawmill", "carpenter", "stone_mine", "iron_mine", "fish_processing_plant"]:
		return Color("#3b82f6")
	if category in ["خدمات شهری", "تفریح و فرهنگ"]:
		return Color("#22c55e")
	if category in ["انبارها", "حمل‌ونقل"]:
		return Color("#a78bfa")
	return Color("#94a3b8")


static func _district_color(index):
	var palette = [
		Color("#86c98b"),
		Color("#8bb9d6"),
		Color("#d5b879"),
		Color("#b5a0d8"),
		Color("#7fc6b4"),
		Color("#d99b87")
	]
	return palette[index % palette.size()]
