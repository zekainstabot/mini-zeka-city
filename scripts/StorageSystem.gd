extends RefCounted

# Storage capacity and player-controlled stock balancing.

static func get_storage_capacity(engine, ):
	var state = engine.state
	var total = 0
	for building in state.buildings:
		total += int(engine.BUILDINGS.get(building.id, {}).get("storage", 0))
	return total

static func get_storage_used(engine, ):
	var state = engine.state
	var total = 0
	for value in state.resources.values():
		total += int(value)
	return total

static func get_free_storage(engine, ):
	var state = engine.state
	return max(0, engine.get_storage_capacity() - engine.get_storage_used())
