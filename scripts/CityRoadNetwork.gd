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
