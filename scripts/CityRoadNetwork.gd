extends RefCounted
class_name CityRoadNetwork

# District plots match the 5-column by 10-row layout rendered in MapPage (50 plots total).
# Cell coordinates are stored as plain dictionaries so they survive JSON saves.
const DISTRICT_WIDTH := 5
const DISTRICT_HEIGHT := 10
const DISTRICT_PLOT_LIMIT := 50
const NEIGHBOURS := [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]

static func cell_key(cell: Dictionary) -> String:
	return "%d:%d" % [int(cell.get("x", -1)), int(cell.get("y", -1))]

static func cells_to_lookup(cells: Array) -> Dictionary:
	var lookup := {}
	for cell in cells:
		if cell is Dictionary:
			lookup[cell_key(cell)] = true
	return lookup

static func get_connected_road_keys(road_cells: Array, main_road_cells: Array) -> Dictionary:
	var roads := cells_to_lookup(road_cells)
	var connected := {}
	var frontier: Array[Vector2i] = []
	for cell in main_road_cells:
		if not (cell is Dictionary):
			continue
		var point := Vector2i(int(cell.get("x", -1)), int(cell.get("y", -1)))
		var key := "%d:%d" % [point.x, point.y]
		if roads.has(key) and not connected.has(key):
			connected[key] = true
			frontier.append(point)
	while not frontier.is_empty():
		var current: Vector2i = frontier.pop_front()
		for offset_value in NEIGHBOURS:
			var offset: Vector2i = offset_value
			var next: Vector2i = current + offset
			var key := "%d:%d" % [next.x, next.y]
			if roads.has(key) and not connected.has(key):
				connected[key] = true
				frontier.append(next)
	return connected

static func is_building_connected(building_cells: Array, connected_road_keys: Dictionary) -> bool:
	for cell in building_cells:
		if not (cell is Dictionary):
			continue
		var point := Vector2i(int(cell.get("x", -1)), int(cell.get("y", -1)))
		for offset_value in NEIGHBOURS:
			var offset: Vector2i = offset_value
			var neighbour: Vector2i = point + offset
			if connected_road_keys.has("%d:%d" % [neighbour.x, neighbour.y]):
				return true
	return false

static func get_used_plot_count(building_footprints: Array, road_cells: Array) -> int:
	var occupied := {}
	for footprint in building_footprints:
		if footprint is Array:
			for cell in footprint:
				if cell is Dictionary:
					occupied[cell_key(cell)] = true
	for cell in road_cells:
		if cell is Dictionary:
			occupied[cell_key(cell)] = true
	return occupied.size()

static func can_place_road(cell: Dictionary, building_footprints: Array, road_cells: Array) -> bool:
	var x := int(cell.get("x", -1))
	var y := int(cell.get("y", -1))
	if x < 0 or x >= DISTRICT_WIDTH or y < 0 or y >= DISTRICT_HEIGHT:
		return false
	var key := cell_key(cell)
	if cells_to_lookup(road_cells).has(key):
		return false
	for footprint in building_footprints:
		if not (footprint is Array):
			continue
		if cells_to_lookup(footprint).has(key):
			return false
	return get_used_plot_count(building_footprints, road_cells) < DISTRICT_PLOT_LIMIT


# District access connects to the central city avenue at the outer edge of each
# neighborhood block. Even-numbered blocks meet it on the right, odd-numbered
# blocks on the left, matching the two-block street rows drawn by MapPage.
static func get_district_connected_road_keys(road_indices: Array, district_index: int) -> Dictionary:
	var road_cells := []
	for raw_index in road_indices:
		var index := int(raw_index)
		if index < 0 or index >= DISTRICT_PLOT_LIMIT:
			continue
		road_cells.append({"x":index % DISTRICT_WIDTH,"y":int(index / DISTRICT_WIDTH)})
	var main_road_cells := []
	var entry_x := DISTRICT_WIDTH - 1 if int(district_index) % 2 == 0 else 0
	for y in range(DISTRICT_HEIGHT):
		main_road_cells.append({"x":entry_x,"y":y})
	return get_connected_road_keys(road_cells, main_road_cells)


static func get_building_cells_for_plot(plot_index: int, land_size: int) -> Array:
	var result := []
	var index := int(plot_index)
	if index < 0 or index >= DISTRICT_PLOT_LIMIT:
		return result
	var area: int = maxi(1, int(land_size))
	var footprint := Vector2i(1, 1)
	match area:
		1: footprint = Vector2i(1, 1)
		2: footprint = Vector2i(2, 1)
		3: footprint = Vector2i(3, 1)
		4: footprint = Vector2i(2, 2)
		5: footprint = Vector2i(3, 2)
		_: footprint = Vector2i(min(DISTRICT_WIDTH, area), int(ceil(float(area) / float(DISTRICT_WIDTH))))
	var anchor_x := index % DISTRICT_WIDTH
	var anchor_y := int(index / DISTRICT_WIDTH)
	if anchor_x + footprint.x > DISTRICT_WIDTH or anchor_y + footprint.y > DISTRICT_HEIGHT:
		return result
	var occupied := 0
	for dy in range(footprint.y):
		for dx in range(footprint.x):
			if occupied >= area:
				continue
			result.append({"x":anchor_x + dx,"y":anchor_y + dy})
			occupied += 1
	return result


static func get_building_road_guidance_path(building: Dictionary, district_index: int, road_indices: Array, occupied_plot_indices: Array, purchased_parcels: int, land_size: int) -> Array:
	var result: Array = []
	var plot_index := int(building.get("plot_index", -1))
	var purchased := clampi(int(purchased_parcels), 0, DISTRICT_PLOT_LIMIT)
	if plot_index < 0 or plot_index >= purchased:
		return result
	var building_cells := get_building_cells_for_plot(plot_index, land_size)
	if building_cells.is_empty():
		return result
	var occupied := {}
	for raw_index in occupied_plot_indices:
		var occupied_index := int(raw_index)
		if occupied_index >= 0 and occupied_index < DISTRICT_PLOT_LIMIT:
			occupied[occupied_index] = true
	var roads := {}
	for raw_index in road_indices:
		var road_index := int(raw_index)
		if road_index >= 0 and road_index < purchased:
			roads[road_index] = true
	var connected_roads := get_district_connected_road_keys(road_indices, district_index)
	var entry_x := DISTRICT_WIDTH - 1 if int(district_index) % 2 == 0 else 0
	var queue: Array[Vector2i] = []
	var parents := {}
	for cell in building_cells:
		var point := Vector2i(int(cell.get("x", -1)), int(cell.get("y", -1)))
		for offset_value in NEIGHBOURS:
			var offset: Vector2i = offset_value
			var next := point + offset
			if next.x < 0 or next.x >= DISTRICT_WIDTH or next.y < 0 or next.y >= DISTRICT_HEIGHT:
				continue
			var next_index := next.y * DISTRICT_WIDTH + next.x
			if next_index >= purchased or (occupied.has(next_index) and not roads.has(next_index)):
				continue
			var key := "%d:%d" % [next.x, next.y]
			if not parents.has(key):
				parents[key] = ""
				queue.append(next)
	var target_key := ""
	while not queue.is_empty():
		var current: Vector2i = queue.pop_front()
		var current_key := "%d:%d" % [current.x, current.y]
		if current.x == entry_x or connected_roads.has(current_key):
			target_key = current_key
			break
		for offset_value in NEIGHBOURS:
			var offset: Vector2i = offset_value
			var next := current + offset
			if next.x < 0 or next.x >= DISTRICT_WIDTH or next.y < 0 or next.y >= DISTRICT_HEIGHT:
				continue
			var next_index := next.y * DISTRICT_WIDTH + next.x
			if next_index >= purchased or (occupied.has(next_index) and not roads.has(next_index)):
				continue
			var next_key := "%d:%d" % [next.x, next.y]
			if parents.has(next_key):
				continue
			parents[next_key] = current_key
			queue.append(next)
	if target_key == "":
		return result
	var cursor := target_key
	while cursor != "":
		var parts := cursor.split(":")
		var index := int(parts[1]) * DISTRICT_WIDTH + int(parts[0])
		if not roads.has(index):
			result.append(index)
		cursor = str(parents.get(cursor, ""))
	result.reverse()
	return result


static func is_building_connected_to_district_roads(building: Dictionary, district_index: int, road_indices: Array, land_size: int) -> bool:
	var plot_index := int(building.get("plot_index", -1))
	# Older saves without a stable parcel anchor retain their previous activity
	# until the player relocates/rebuilds them; industrial sites use the shared
	# industrial access road shown on the map.
	if plot_index < 0 or str(building.get("zone", "district")) == "industrial":
		return true
	var building_cells := get_building_cells_for_plot(plot_index, land_size)
	if building_cells.is_empty():
		return false
	var connected_roads := get_district_connected_road_keys(road_indices, district_index)
	return is_building_connected(building_cells, connected_roads)
