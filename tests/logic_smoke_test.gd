extends SceneTree

const EngineScript = preload("res://scripts/GameEngine.gd")
const CitizenSocietyScript = preload("res://scripts/CitizenSociety.gd")
const PersianTextScript = preload("res://scripts/PersianText.gd")
const TradeSystemScript = preload("res://scripts/TradeSystem.gd")
const CityEconomySystemScript = preload("res://scripts/CityEconomySystem.gd")
const CityRoadNetworkScript = preload("res://scripts/CityRoadNetwork.gd")
const MapPageScript = preload("res://scripts/MapPage.gd")
const CityConstructionSystemScript = preload("res://scripts/CityConstructionSystem.gd")
const CityServicesSystemScript = preload("res://scripts/CityServicesSystem.gd")
const CityPopulationSystemScript = preload("res://scripts/CityPopulationSystem.gd")

class DummyMapOwner extends RefCounted:
	var game

class DummyOfflineIncomeEngine extends RefCounted:
	var state = {"pending_offline_income":0,"pending_offline_days":0,"money":0}
	var capacity = 10000
	var save_calls = 0
	func _add_money(amount):
		var accepted = min(int(amount), max(0, capacity - int(state.money)))
		state.money = int(state.money) + accepted
		return accepted
	func save_game():
		save_calls += 1
		return true
const MissionSystemScript = preload("res://scripts/MissionSystem.gd")

func _init():
	var game = EngineScript.new()
	game.new_game()
	game.state["districts"] = [{"id":"A1","name":"نیاوران"},{"id":"A2","name":"محله A2"}]
	assert(game.get_district_display_name("A1") == "نیاوران", "District IDs must resolve to their player-facing names")
	assert(game.get_district_display_name("A2") == "محله بدون نام", "Legacy placeholder district labels must never expose internal IDs")
	assert(game.get_district_display_name("missing") == "محله ثبت‌نشده", "Unknown district IDs must use a safe display label")
	game.state["constructions"] = [{"id":"small_house","finish_at":Time.get_unix_time_from_system()+3600,"zone":"district","district_id":"A1","district_name":"محله A1"}]
	var visible_construction = CityConstructionSystemScript.get_construction_status(game)
	assert(visible_construction.size() == 1 and str(visible_construction[0].district_name) == "نیاوران", "Construction status must resolve legacy district IDs to the real neighborhood name")
	# Offline income claims must be partial-safe, retryable, and idempotent.
	var offline_claim = DummyOfflineIncomeEngine.new()
	offline_claim.state.pending_offline_income = 1000
	offline_claim.state.pending_offline_days = 4
	offline_claim.capacity = 10300
	offline_claim.state.money = 10000
	var partial_claim = CityEconomySystemScript.collect_offline_income(offline_claim)
	assert(bool(partial_claim.ok) and int(partial_claim.amount) == 300, "Offline income should accept only available treasury capacity")
	assert(int(offline_claim.state.pending_offline_income) == 700, "Unaccepted offline income must remain claimable")
	assert(int(offline_claim.state.pending_offline_days) == 4, "Offline days must remain until all income is collected")
	var full_claim = CityEconomySystemScript.collect_offline_income(offline_claim)
	assert(not bool(full_claim.ok) and int(offline_claim.state.pending_offline_income) == 700, "A full treasury must not erase pending offline income")
	offline_claim.capacity = 11000
	var retry_claim = CityEconomySystemScript.collect_offline_income(offline_claim)
	assert(bool(retry_claim.ok) and int(retry_claim.amount) == 700, "Remaining offline income must be collectable after capacity is added")
	assert(int(offline_claim.state.pending_offline_income) == 0 and int(offline_claim.state.pending_offline_days) == 0, "A completed claim must clear its pending balance and days")
	var duplicate_claim = CityEconomySystemScript.collect_offline_income(offline_claim)
	assert(not bool(duplicate_claim.ok) and int(offline_claim.state.money) == 11000, "A repeated claim must never credit the same income twice")
	assert(offline_claim.save_calls == 3, "Only actual claim attempts with pending income should persist")
	assert(int(game.state.version) == 20)
	# A corrupt primary save must fall back to a valid backup snapshot.
	var save_recovery_game = EngineScript.new()
	var recovery_primary = "user://zeka_save_recovery_primary_test.json"
	var recovery_backup = "user://zeka_save_recovery_backup_test.json"
	var corrupt_save = FileAccess.open(recovery_primary, FileAccess.WRITE)
	corrupt_save.store_string("{corrupt json")
	corrupt_save.close()
	var valid_backup = FileAccess.open(recovery_backup, FileAccess.WRITE)
	valid_backup.store_string(JSON.stringify({"version":20,"city_name":"بازیابی آزمایشی"}))
	valid_backup.close()
	var recovered_save = save_recovery_game._read_save_data(recovery_primary, recovery_backup)
	assert(bool(recovered_save.recovered), "A damaged primary save should recover from its backup")
	assert(str(recovered_save.state.city_name) == "بازیابی آزمایشی")
	# If both snapshots are invalid (including a future schema), recovery must
	# fail safely and must not silently rewrite either source file.
	var unsupported_backup = FileAccess.open(recovery_backup, FileAccess.WRITE)
	unsupported_backup.store_string(JSON.stringify({"version":21,"city_name":"نسخهٔ ناشناخته"}))
	unsupported_backup.close()
	var unrecoverable_save = save_recovery_game._read_save_data(recovery_primary, recovery_backup)
	assert(unrecoverable_save.state.is_empty(), "Two invalid save snapshots must not be treated as a new/valid city")
	assert(bool(unrecoverable_save.get("unsupported_version", false)), "A future backup schema must be detected instead of silently starting a new city")
	var still_corrupt_primary = FileAccess.get_file_as_string(recovery_primary)
	var still_unsupported_backup = FileAccess.get_file_as_string(recovery_backup)
	assert(still_corrupt_primary == "{corrupt json", "Failed recovery must preserve the original primary for manual recovery")
	assert(JSON.parse_string(still_unsupported_backup).version == 21, "Failed recovery must preserve the unsupported backup")
	# A future-version primary must take precedence over a valid older backup.
	var future_primary = FileAccess.open(recovery_primary, FileAccess.WRITE)
	future_primary.store_string(JSON.stringify({"version":21,"city_name":"شهر نسخهٔ جدید"}))
	future_primary.close()
	var older_backup = FileAccess.open(recovery_backup, FileAccess.WRITE)
	older_backup.store_string(JSON.stringify({"version":20,"city_name":"نسخهٔ قدیمی"}))
	older_backup.close()
	var future_primary_result = save_recovery_game._read_save_data(recovery_primary, recovery_backup)
	assert(future_primary_result.state.is_empty() and bool(future_primary_result.unsupported_version), "A future primary must never be downgraded from an older backup")
	assert(JSON.parse_string(FileAccess.get_file_as_string(recovery_primary)).version == 21, "Future primary save must remain untouched")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(recovery_primary))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(recovery_backup))
	# Old or partially damaged saves may contain non-dictionary entries in
	# citizen/building arrays. Normalize them before any .get() access.
	var malformed_legacy_game = EngineScript.new()
	malformed_legacy_game.state = {
		"version": 1,
		"buildings": ["broken-building", {"id":"small_house","balance":25}],
		"citizens": [42, {"id":7,"wallet":125}],
		"resources": {},
		"market_stock": {}
	}
	malformed_legacy_game._normalize_state()
	assert(malformed_legacy_game.state.buildings.size() == 1, "Malformed building entries must be discarded without losing valid buildings")
	assert(malformed_legacy_game.state.citizens.size() == 1, "Malformed citizen entries must be discarded without losing valid citizens")
	assert(int(malformed_legacy_game.state.citizens[0].wallet) == 125, "Valid legacy citizen data must survive normalization")
	assert(int(malformed_legacy_game.state.version) == 20, "Legacy saves must migrate to the current schema")
	malformed_legacy_game.state["citizen_requests"] = [false, {"id":1}]
	malformed_legacy_game.state["constructions"] = ["bad", {"id":"small_house"}]
	malformed_legacy_game.state["trade_shipments"] = [null, {"id":2}]
	malformed_legacy_game.state["bank_loans"] = [7, {"id":3}]
	malformed_legacy_game.state["missions"] = ["bad-mission", {"id":"buy_land_tutorial"}]
	malformed_legacy_game._normalize_state()
	assert(malformed_legacy_game.state.citizen_requests.size() == 1)
	assert(malformed_legacy_game.state.constructions.size() == 1)
	assert(malformed_legacy_game.state.trade_shipments.size() == 1)
	assert(malformed_legacy_game.state.bank_loans.size() == 1)
	assert(malformed_legacy_game.state.missions.size() == 1)
	assert(game.state.resources.has("food"))
	assert(game.get_resource_definitions().has("food"))
	# Transport roads are saved on purchased district plots and consume one land cell.
	var road_build_game = EngineScript.new()
	road_build_game.new_game()
	road_build_game.state.districts = [{"id":"A1","name":"آزمایش","residential_count":0,"service_count":0,"commercial_count":0}]
	var road_build_result = road_build_game.build_district_road("A1", 3)
	assert(bool(road_build_result.get("ok", false)))
	assert(road_build_game.state.district_road_cells["A1"].has(3))
	assert(road_build_game.get_land_free() == 9)
	assert(not bool(road_build_game.build_district_road("A1", 3).get("ok", false)))
	assert(not bool(road_build_game.build_district_road("A1", 10).get("ok", false)))
	# Newly placed buildings retain their selected parcel instead of being repacked into the first vacancy.
	var map_owner = DummyMapOwner.new()
	map_owner.game = game
	var fixed_plot = MapPageScript._pack_district_buildings(map_owner, [{"id":"small_house","plot_index":7}], 10, [])
	assert(bool(fixed_plot.cells[7].get("anchor", false)))
	assert(fixed_plot.cells[0].is_empty())
	var fixed_plot_with_road = MapPageScript._pack_district_buildings(map_owner, [{"id":"small_house","plot_index":7}], 10, [7])
	assert(fixed_plot_with_road.cells[7].get("road", false) == true)
	assert(int(fixed_plot_with_road.overflow) == 1)
	var guidance_path = CityRoadNetworkScript.get_building_road_guidance_path(
		{"plot_index":6}, 0, [], [6], 10, 1
	)
	assert(guidance_path == [7, 8, 9], "Road guidance should return the shortest free path from the building to the main road edge")
	var detour_guidance = CityRoadNetworkScript.get_building_road_guidance_path(
		{"plot_index":6}, 0, [], [6, 7, 8, 9], 10, 1
	)
	assert(not detour_guidance.is_empty(), "Road guidance should find a valid detour around occupied plots when one exists")
	for guided_plot in detour_guidance:
		assert(not [6, 7, 8, 9].has(guided_plot), "Road guidance must not route through occupied building plots")
	var blocked_guidance = CityRoadNetworkScript.get_building_road_guidance_path(
		{"plot_index":6}, 0, [], [0, 1, 2, 3, 4, 5, 6, 7, 8, 9], 10, 1
	)
	assert(blocked_guidance.is_empty(), "Road guidance must report when all purchased routes are blocked")
	var guidance_building = {"id":"small_house","building_id":"small_house","plot_index":6,"status":"ساخته‌شده"}
	MapPageScript._apply_district_road_status(map_owner, [guidance_building], 0, [], 10)
	assert(not bool(guidance_building.get("road_connected", true)), "Disconnected building should be marked as not road-connected")
	assert(guidance_building.get("road_guidance_path", []) == [7, 8, 9], "Map status should attach the exact road guidance route to the building record")
	assert(not MapPageScript._can_fit_building_at_plot(fixed_plot.cells, 9, Vector2i(2, 2), 10))
	assert(not MapPageScript._can_fit_building_at_plot(fixed_plot_with_road.cells, 7, Vector2i(1, 1), 10))
	assert(MapPageScript._can_fit_building_at_plot(fixed_plot.cells, 8, Vector2i(2, 1), 10))
	# Placement validation rejects roads, occupied anchors, and footprints crossing the purchased edge.
	road_build_game.state.districts = [{"id":"A1","name":"آزمایش","residential_count":0,"service_count":0,"commercial_count":0}]
	var blocked_road_plot = CityConstructionSystemScript._validate_district_plot(road_build_game, "A1", "small_house", 3)
	assert(not bool(blocked_road_plot.get("ok", false)))
	road_build_game.state.buildings = [{"id":"small_house","workers":0,"balance":0,"zone":"district","district_id":"A1","plot_index":7}]
	var blocked_building_plot = CityConstructionSystemScript._validate_district_plot(road_build_game, "A1", "small_house", 7)
	assert(not bool(blocked_building_plot.get("ok", false)))
	var open_plot = CityConstructionSystemScript._validate_district_plot(road_build_game, "A1", "small_house", 8)
	assert(bool(open_plot.get("ok", false)))
	var edge_plot = CityConstructionSystemScript._validate_district_plot(road_build_game, "A1", "high_apartment", 9)
	assert(not bool(edge_plot.get("ok", false)))
	assert(PersianTextScript.reshaper("بازی Godot").find("Godot") >= 0)
	assert(PersianTextScript.reshaper("دانلود YouTube").find("YouTube") >= 0)

	# Report classification keeps actionable events and drops the repetitive daily summary.
	assert(game.get_report_event_category("ظرفیت خزانه پر است") == "finance")
	assert(game.get_report_event_category("محموله شماره ۲ به شهر رسید") == "trade")
	assert(game.get_report_event_category("تبریک! شهر ۱ سطح ارتقا یافت") == "progress")
	assert(game.get_report_event_category("شهروند شماره ۴: هنوز شغلی پیدا نکرده‌ام") == "citizens")
	assert(game.get_report_event_category("🎲 رویداد شهر: جشن محلی") == "events")
	assert(game.get_report_event_category("ذخیره غذا تمام شده") == "issues")
	assert(game.get_report_event_category("خلاصه مالی: درآمد ثبت‌شده ۱۰۰ سکه") == "")

	var report_cleanup_game = EngineScript.new()
	report_cleanup_game.new_game()
	report_cleanup_game.state.report_events = [
		{"id":1,"message":"خلاصه مالی: درآمد ثبت‌شده ۱۰۰ سکه"},
		{"id":2,"message":"ظرفیت خزانه پر است"},
		{"id":3,"message":"گزارش قدیمی شهروند","citizen_id":7}
	]
	report_cleanup_game._normalize_state()
	assert(report_cleanup_game.state.report_events.size() == 2)
	assert(str(report_cleanup_game.state.report_events[0].category) == "finance")
	assert(str(report_cleanup_game.state.report_events[1].category) == "citizens")

	# A partial daily loan installment must reduce principal without consuming a full repayment day.
	var partial_loan_game = EngineScript.new()
	partial_loan_game.new_game()
	partial_loan_game.state.money = 100
	partial_loan_game.state.bank_loans = [{
		"id":1,"principal":1000,"interest":0,"total_due":1000,
		"remaining":1000,"daily_installment":500,"duration":2,
		"days_left":2,"status":"active","missed_days":0
	}]
	var partial_loan_report = []
	partial_loan_game._process_bank_day(partial_loan_report)
	assert(int(partial_loan_game.state.bank_loans[0].remaining) == 900)
	assert(int(partial_loan_game.state.bank_loans[0].days_left) == 3)
	assert(int(partial_loan_game.state.bank_loans[0].missed_days) == 1)
	assert(str(partial_loan_report[0]).contains("پرداخت ناقص"))

	# No more than two construction projects may run at the same time.
	var construction_limit_game = EngineScript.new()
	construction_limit_game.new_game()
	construction_limit_game.state.constructions = [
		{"id":"small_park","finish_at":Time.get_unix_time_from_system()+120},
		{"id":"bakery","finish_at":Time.get_unix_time_from_system()+180}
	]
	assert(construction_limit_game.get_active_construction_count() == 2)
	var construction_money_before = int(construction_limit_game.state.money)
	var blocked_construction = construction_limit_game.build("farm")
	assert(not bool(blocked_construction.ok))
	assert(construction_limit_game.state.constructions.size() == 2)
	assert(int(construction_limit_game.state.money) == construction_money_before)
	construction_limit_game.state.constructions.pop_back()
	assert(construction_limit_game.get_active_construction_count() == 1)

	# Main missions are ordered; side missions unlock independently.
	var mission_game = EngineScript.new()
	mission_game.new_game()
	assert(mission_game.state.missions.size() == 60)
	assert(bool(mission_game.state.missions[0].unlocked))
	assert(not bool(mission_game.state.missions[1].unlocked))
	assert(bool(mission_game.state.missions[20].unlocked))
	mission_game.state.land_owned = 11
	mission_game.state.money = 8000
	mission_game._update_missions()
	assert(bool(mission_game.state.missions[0].completed))
	var mission_money_before = int(mission_game.state.money)
	var blocked_reward_game = EngineScript.new()
	blocked_reward_game.new_game()
	blocked_reward_game.state.land_owned = 11
	blocked_reward_game._update_missions()
	var blocked_reward = blocked_reward_game.claim_mission(0)
	assert(not bool(blocked_reward.ok))
	assert(not bool(blocked_reward_game.state.missions[0].claimed))
	blocked_reward_game.state.money -= 300
	assert(bool(blocked_reward_game.claim_mission(0).ok))
	var main_claim = mission_game.claim_mission(0)
	assert(bool(main_claim.ok))
	assert(int(mission_game.state.xp) == 25)
	assert(int(mission_game.state.money) == mission_money_before + 300)
	assert(bool(mission_game.state.missions[1].unlocked))
	assert(not bool(mission_game.state.missions[1].completed))
	assert(bool(mission_game.state.missions[0].claimed))
	assert(int(mission_game._get_mission_progress("build_house_tutorial")) == 0)
	mission_game.state.buildings.append({"id":"small_house","workers":0,"balance":0})
	assert(int(mission_game._get_mission_progress("build_house_tutorial")) == 1)
	mission_game._update_missions()
	assert(bool(mission_game.state.missions[1].completed))
	assert(bool(mission_game.claim_mission(1).ok), "Claiming the house mission should advance the main tutorial chain")
	assert(not bool(mission_game.state.missions[2].unlocked))
	mission_game.state.population = 1
	mission_game._update_missions()
	assert(not bool(mission_game.state.missions[2].unlocked), "Farm mission must wait until the farm population requirement is met")
	mission_game.state.population = 2
	mission_game._update_missions()
	assert(bool(mission_game.state.missions[2].unlocked), "Farm mission should unlock at its actual population requirement")
	assert(bool(mission_game.state.missions[20].unlocked))
	# Satisfaction-based missions must not be claimable before the city has a meaningful resident base.
	var satisfaction_gate_game = EngineScript.new()
	satisfaction_gate_game.new_game()
	satisfaction_gate_game.state.satisfaction = 100
	assert(not MissionSystemScript._has_satisfaction_threshold(satisfaction_gate_game, 70), "Zero-population satisfaction must not complete a daily mission")
	satisfaction_gate_game.state.population = 14
	assert(not MissionSystemScript._has_satisfaction_threshold(satisfaction_gate_game, 70), "Satisfaction missions must wait until 15 residents")
	satisfaction_gate_game.state.population = 15
	assert(MissionSystemScript._has_satisfaction_threshold(satisfaction_gate_game, 70), "Satisfaction mission should evaluate from 15 residents")
	# Building missions must respect both population and level unlock requirements.
	var mission_gate_game = EngineScript.new()
	mission_gate_game.new_game()
	mission_gate_game.state.level = 5
	mission_gate_game.state.population = 99
	assert(not mission_gate_game._is_side_mission_available("side_hospital"), "Hospital mission must wait for 100 residents")
	mission_gate_game.state.population = 100
	assert(not mission_gate_game._is_side_mission_available("side_hospital"), "Hospital mission must wait for level 6")
	mission_gate_game.state.level = 6
	assert(mission_gate_game._is_side_mission_available("side_hospital"), "Hospital mission should unlock at level 6 and 100 residents")
	# Side missions should not appear before their economy systems can actually satisfy them.
	var side_gate_game = EngineScript.new()
	side_gate_game.new_game()
	assert(not side_gate_game._is_side_mission_available("side_reserve"), "15,000 reserve mission must wait for treasury capacity")
	assert(not side_gate_game._is_side_mission_available("side_loan_paid"), "Loan repayment mission must wait for an active loan")
	assert(not side_gate_game._is_side_mission_available("side_export_eight"), "Export mission must wait for staffed transport capacity")
	assert(not side_gate_game._is_side_mission_available("side_collect_profit"), "Profit transfer mission must wait for a staffed revenue business")
	assert(not side_gate_game._is_side_mission_available("side_private_tax"), "Private tax mission must wait for a private business")
	# Food shops earn stored profit through citizen purchases even without fixed daily_revenue.
	side_gate_game.state.buildings.append({"id":"grocery_store","workers":0,"balance":0})
	side_gate_game.state.citizens = [{"id":1,"job":"grocery_store","job_building_index":0}]
	assert(side_gate_game._workers_for_building(0) == 1, "The test shop should have one explicitly assigned worker")
	assert(side_gate_game._is_side_mission_available("side_collect_profit"), "Profit mission should unlock for a staffed food shop that earns from citizen purchases")
	side_gate_game.state.bank_loans.append({"status":"active"})
	assert(side_gate_game._is_side_mission_available("side_loan_paid"), "Loan mission should unlock when an active loan exists")
	side_gate_game.state.bank_loans.clear()
	side_gate_game.state.buildings.append({"id":"municipal_bank","workers":0,"balance":0})
	assert(side_gate_game._is_side_mission_available("side_reserve"), "Reserve mission should unlock when the bank raises treasury capacity")
	side_gate_game.state.private_businesses.append({"tax_paid_total":0})
	assert(side_gate_game._is_side_mission_available("side_private_tax"), "Private tax mission should unlock after a private business exists")
	# Side missions are available independently while main missions keep their sequence.
	mission_game._update_missions()
	assert(bool(mission_game.state.missions[20].unlocked))
	assert(not bool(mission_game.state.missions[21].unlocked), "Reserve mission must remain hidden before treasury capacity is expanded")
	assert(bool(mission_game.state.missions[2].unlocked), "Farm mission remains available after reaching its population requirement")
	mission_game.state.population = 12
	mission_game.state.buildings.append({"id":"water_tower","workers":0,"balance":0})
	mission_game._update_missions()
	assert(bool(mission_game.state.missions[20].completed))
	var xp_before_side_claim = _total_lifetime_xp(mission_game)
	var expected_side_xp = 0
	var claimed_side_id = str(mission_game.state.missions[20].get("id", ""))
	for mission_definition in mission_game.MISSION_DEFINITIONS:
		if str(mission_definition.id) == claimed_side_id:
			expected_side_xp = int(mission_definition.get("xp", 0))
			break
	var side_claim = mission_game.claim_mission(20)
	assert(bool(side_claim.ok))
	assert(_total_lifetime_xp(mission_game) == xp_before_side_claim + expected_side_xp, "Side mission should award its configured XP exactly once")
	assert(int(mission_game.state.money) == mission_money_before + 1300)
	assert(not bool(mission_game.claim_mission(20).ok))
	assert(not bool(mission_game.state.missions[21].unlocked))
	mission_game.state.buildings.append({"id":"municipal_bank","workers":0,"balance":0})
	mission_game._update_missions()
	assert(bool(mission_game.state.missions[21].unlocked), "Reserve mission should unlock after a municipal bank expands capacity")
	var mission_ids = []
	for mission_definition in mission_game.MISSION_DEFINITIONS:
		mission_ids.append(str(mission_definition.id))
	assert(mission_ids.size() == 60)
	var active_mission_count = 0
	for mission_definition in mission_game.MISSION_DEFINITIONS:
		if not bool(mission_definition.get("legacy", false)):
			active_mission_count += 1
	assert(active_mission_count == 51)
	for required_id in ["main_water","main_power","main_storage","main_school","main_clinic","main_wood","main_stone","main_sawmill","main_carpenter","main_city_bank","main_central_bank","main_level_five","side_sewage","side_waste","side_hospital","side_police","side_fire","side_university","side_cultural","side_iron_mine","side_fishing_dock","side_fish_market","side_fish_processing","side_grocery","side_bakery","side_restaurant","side_office","side_loan_paid","side_export_eight","side_collect_profit","side_positive_cashflow","side_high_satisfaction","side_expand_districts","side_private_tax"]:
		assert(required_id in mission_ids)
	var legacy_mission_game = EngineScript.new()
	legacy_mission_game.state = {"version":16,"money":9700,"missions":[{"id":"side_population","claimed":true,"completed":true},{"id":"side_water","claimed":false,"completed":true,"progress":1},{"id":"buy_land_tutorial","claimed":true,"completed":true}],"buildings":[],"citizens":[],"resources":{},"market_stock":{}}
	legacy_mission_game._normalize_state()
	legacy_mission_game._sync_missions()
	assert(str(legacy_mission_game.state.missions[0].id) == "buy_land_tutorial")
	assert(bool(legacy_mission_game.state.missions[0].claimed))
	assert(str(legacy_mission_game.state.missions[20].id) == "side_population")
	assert(bool(legacy_mission_game.state.missions[20].claimed))
	var legacy_water_index = -1
	for legacy_index in range(legacy_mission_game.state.missions.size()):
		if str(legacy_mission_game.state.missions[legacy_index].id) == "side_water":
			legacy_water_index = legacy_index
			break
	assert(legacy_water_index >= 0)
	assert(bool(legacy_mission_game.state.missions[legacy_water_index].unlocked))
	var legacy_reward = legacy_mission_game.claim_mission(legacy_water_index)
	assert(bool(legacy_reward.ok))
	assert(int(legacy_mission_game.state.money) == 9920)
	# Login streaks count unique consecutive local calendar days only.
	var time_game = EngineScript.new()
	time_game.new_game()
	assert(time_game.register_login_day_serial(20000))
	assert(not time_game.register_login_day_serial(20000))
	assert(int(time_game.state.login_streak) == 1)
	assert(time_game.register_login_day_serial(20001))
	assert(int(time_game.state.login_streak) == 2)
	assert(time_game.register_login_day_serial(20003))
	assert(int(time_game.state.login_streak) == 1)
	assert(int(time_game._get_mission_progress("time_login_five")) == 1)
	# Active play streak requires five active minutes in each game day.
	for second in range(299):
		time_game.record_active_play_seconds(1.0)
	time_game.end_day()
	assert(int(time_game.state.consecutive_active_game_days) == 0)
	for active_day in range(3):
		for second in range(300):
			time_game.record_active_play_seconds(1.0)
		time_game.end_day()
	assert(int(time_game._get_mission_progress("time_play_three")) == 3)
	assert(int(time_game._get_mission_progress("time_play_five")) == 3)
	assert(int(time_game.state.get("high_satisfaction_day_streak", 0)) == 0, "A city with no residents must not build a satisfaction streak")
	# Offline simulation must not count as active play or break a valid streak.
	for second in range(300):
		time_game.record_active_play_seconds(1.0)
	time_game.end_day(true)
	assert(int(time_game.state.consecutive_active_game_days) == 0)
	assert(int(time_game.state.active_play_seconds_today) == 0)

	# New economic and civic side-mission counters are tied to real game actions.
	time_game.state.bank_loans = [{"status":"paid"}]
	assert(int(time_game._get_mission_progress("side_loan_paid")) == 1)
	time_game.state.trade_exported_units_total = 8
	assert(int(time_game._get_mission_progress("side_export_eight")) == 8)
	time_game.state.business_profit_collections_total = 1
	assert(int(time_game._get_mission_progress("side_collect_profit")) == 1)
	time_game.state.profitable_day_streak = 3
	assert(int(time_game._get_mission_progress("side_positive_cashflow")) == 3)
	time_game.state.high_satisfaction_day_streak = 3
	assert(int(time_game._get_mission_progress("side_high_satisfaction")) == 3)
	time_game.state.private_businesses = [{"tax_paid_total":100}]
	assert(int(time_game._get_mission_progress("side_private_tax")) == 100)
	var district_game = EngineScript.new()
	district_game.new_game()
	for district_building in range(21):
		district_game.state.buildings.append({"id":"small_park","workers":0,"balance":0})
	district_game._ensure_building_locations()
	var district_overview = district_game.get_districts_overview()
	print("District smoke count: ", district_overview.get("district_count", 0))
	assert(int(district_overview.get("district_count", 0)) >= 2)
	assert(int(district_game._get_mission_progress("side_expand_districts")) >= 2)

	var patrol_game = EngineScript.new()
	patrol_game.new_game()
	patrol_game.state.population = 1
	patrol_game.state.citizens = [{"id":1,"job":"","job_building_index":-1,"wallet":100,"savings":0,"civic_profile_initialized":true}]
	patrol_game.state.needs = {"food":60,"water":60,"power":60,"health":60,"education":63,"safety":60,"leisure":60,"sanitation":60}
	patrol_game.state.buildings.append({"id":"police_station","workers":0,"balance":0})
	patrol_game._ensure_building_locations()
	# Force the station onto a known non-road plot; generated placement can otherwise
	# land beside a default connected segment and make this test nondeterministic.
	patrol_game.state.buildings[0]["district_id"] = str(patrol_game.state.districts[0].get("id", "A1"))
	patrol_game.state.buildings[0]["plot_index"] = 8
	patrol_game.state["district_road_cells"] = {}
	patrol_game.assign_jobs()
	var patrol_satisfaction_before = int(patrol_game.state.satisfaction)
	patrol_game._update_city_services([])
	# A police station without connected roads or a staffed workforce must not provide safety coverage.
	assert(int(patrol_game._workers_for_building(0)) == 0)
	assert(int(patrol_game.state.needs.safety) == 58)
	assert(int(patrol_game.state.satisfaction) == patrol_satisfaction_before)

	# An empty city must not accumulate fictional citizen complaints or lose reputation.
	var empty_city_game = EngineScript.new()
	empty_city_game.new_game()
	empty_city_game.state.population = 0
	empty_city_game.state.citizens.clear()
	empty_city_game.state.buildings.clear()
	empty_city_game.state.districts = [{"id":"A1","name":"آزمایش"}]
	empty_city_game.state.needs = {"food":21,"water":22,"power":23,"health":24,"education":25,"safety":26,"leisure":27,"sanitation":28}
	empty_city_game.state.satisfaction = 88
	empty_city_game.state.reputation = 43
	var empty_city_report = []
	empty_city_game._update_city_services(empty_city_report)
	assert(int(empty_city_game.state.satisfaction) == 88, "An empty city must preserve its starting satisfaction")
	assert(int(empty_city_game.state.reputation) == 43, "An empty city must not lose reputation for needs no residents experience")
	assert(int(empty_city_game.state.needs.food) == 21 and int(empty_city_game.state.needs.water) == 22, "An empty city must not decay citizen needs")
	assert(empty_city_report.size() == 1 and str(empty_city_report[0]).contains("هنوز شهروندی ندارد"), "An empty city should receive one neutral status report")
	assert(not str(empty_city_report).contains("مردم از این مشکلات"), "An empty city must not generate citizen complaints")
	assert(int(empty_city_game.state.services.food) == 100, "Service coverage should be neutral when there are no residents")

	# Satisfaction remains unchanged below 15 residents, then starts reflecting service quality.
	var satisfaction_threshold_game = EngineScript.new()
	satisfaction_threshold_game.new_game()
	satisfaction_threshold_game.state.population = 14
	satisfaction_threshold_game.state.citizens.resize(14)
	satisfaction_threshold_game.state.satisfaction = 77
	satisfaction_threshold_game._update_city_services([])
	assert(int(satisfaction_threshold_game.state.satisfaction) == 77)
	satisfaction_threshold_game.state.population = 15
	satisfaction_threshold_game.state.citizens.resize(15)
	satisfaction_threshold_game._update_city_services([])
	assert(int(satisfaction_threshold_game.state.satisfaction) != 77)
	assert(CityServicesSystemScript._get_homeless_satisfaction_penalty(14, 14) == 0, "Housing pressure must not alter tutorial-phase satisfaction before 15 residents")
	assert(CityServicesSystemScript._get_homeless_satisfaction_penalty(15, 0) == 0, "A fully housed city must have no homelessness penalty")
	assert(CityServicesSystemScript._get_homeless_satisfaction_penalty(15, 5) == 5, "Homeless residents must proportionally reduce effective satisfaction")
	assert(CityServicesSystemScript._get_homeless_satisfaction_penalty(15, 15) == 15, "The homelessness penalty must be bounded at 15 points")
	assert(CityServicesSystemScript._get_homeless_satisfaction_penalty(100, 100) == 15, "Large housing crises must not apply an unbounded satisfaction penalty")

	var profit_game = EngineScript.new()
	profit_game.new_game()
	profit_game.state.money = 1000 # Leave treasury room so the accumulated profit can actually be accepted.
	# A business with accumulated balance can transfer profit even when it has no active workers today.
	profit_game.state.buildings.append({"id":"grocery_store","workers":0,"balance":100})
	profit_game.state.resources.food = 10
	profit_game.assign_jobs()
	profit_game.end_day()
	assert(int(profit_game._get_mission_progress("side_collect_profit")) == 1)


	# Private business revenue responds to population, satisfaction and same-sector competition.
	var market_test_society = CitizenSocietyScript.new()
	var market_state = {"population":20,"satisfaction":80,"private_businesses":[
		{"id":1,"building_id":"grocery_store"},
		{"id":2,"building_id":"bakery"},
		{"id":3,"building_id":"restaurant"}
	]}
	var grocery_market = market_test_society._get_business_market_multiplier(market_state, market_state.private_businesses[0])
	market_state.private_businesses = [{"id":1,"building_id":"grocery_store"}]
	var monopoly_market = market_test_society._get_business_market_multiplier(market_state, market_state.private_businesses[0])
	assert(grocery_market < monopoly_market)
	market_state.population = 4
	var small_city_market = market_test_society._get_business_market_multiplier(market_state, market_state.private_businesses[0])
	market_state.population = 20
	assert(monopoly_market > small_city_market)
	market_state.satisfaction = 20
	var low_satisfaction_market = market_test_society._get_business_market_multiplier(market_state, market_state.private_businesses[0])
	market_state.satisfaction = 80
	assert(monopoly_market > low_satisfaction_market)

	# Engagement systems: rival cities, weekly city events and civic choices.
	var engagement_game = EngineScript.new()
	engagement_game.new_game()
	var standings = engagement_game.get_rival_standings()
	assert(standings.size() == 10)
	var player_found = false
	for standing in standings:
		if bool(standing.get("is_player", false)):
			player_found = true
			assert(int(standing.get("rank", 0)) >= 1 and int(standing.get("rank", 0)) <= 10)
	assert(player_found)
	assert(engagement_game.state.get("rival_cities", []).size() == 9)
	for standing in standings:
		assert(not str(standing.get("geographic_rank", "")).is_empty())
		assert(int(standing.get("district_count", 0)) >= 1)
	# Geographic city rank always wins first; XP breaks ties within the same rank.
	var settlement_rank = engagement_game.get_geographic_rank_for_district_count(6)
	var village_rank = engagement_game.get_geographic_rank_for_district_count(13)
	assert(str(settlement_rank.name) == "آبادی")
	assert(str(village_rank.name) == "روستا")
	assert(int(village_rank.tier) > int(settlement_rank.tier))
	var ranking_tiebreakers = [
		{"id":"lower_geo_rank","geographic_tier":1,"xp":99,"score":999},
		{"id":"same_rank_low_xp","geographic_tier":2,"xp":10,"score":800},
		{"id":"same_rank_high_xp","geographic_tier":2,"xp":90,"score":700}
	]
	ranking_tiebreakers.sort_custom(Callable(engagement_game, "_sort_rival_standings"))
	assert(str(ranking_tiebreakers[0].id) == "same_rank_high_xp")
	assert(str(ranking_tiebreakers[1].id) == "same_rank_low_xp")
	assert(str(ranking_tiebreakers[2].id) == "lower_geo_rank")

	# The rival news leader must follow the same geographic/XP/score priority as the ranking.
	var leader_priority_game = EngineScript.new()
	leader_priority_game.new_game()
	leader_priority_game.state["districts"] = [{"id":"A1"}]
	leader_priority_game.state["rival_cities"] = [
		{"id":"high_score_low_rank","name":"رقیب با امتیاز زیاد","district_count":4,"buildings":12,"level":1,"xp":99,"score":99999,"wealth":0,"ai_style_index":0},
		{"id":"high_rank_low_score","name":"رقیب با رتبه بالاتر","district_count":10,"buildings":30,"level":1,"xp":1,"score":1,"wealth":0,"ai_style_index":0}
	]
	var leader_priority_report = []
	leader_priority_game._advance_rival_cities(leader_priority_report)
	assert(leader_priority_report.size() == 1)
	assert(str(leader_priority_report[0]).find("رقیب با رتبه بالاتر") >= 0)

	var rival_ai_report = []
	engagement_game._advance_rival_cities(rival_ai_report)
	var saved_ai_profiles = {}
	for rival_city in engagement_game.state.get("rival_cities", []):
		assert(str(rival_city.get("ai_style", "")) in ["housing", "economy", "services", "innovation"])
		assert(int(rival_city.get("ai_style_index", -1)) >= 0 and int(rival_city.get("ai_style_index", -1)) <= 3)
		assert(int(rival_city.get("ai_actions", -1)) >= 0)
		saved_ai_profiles[str(rival_city.get("id", ""))] = int(rival_city.get("ai_style_index", -1))
	engagement_game._sync_rival_cities()
	for rival_city in engagement_game.state.get("rival_cities", []):
		assert(int(rival_city.get("ai_style_index", -1)) == int(saved_ai_profiles.get(str(rival_city.get("id", "")), -2)))
	# Rival progression must never exceed the configured level cap.
	var capped_rival = engagement_game.state.rival_cities[0]
	capped_rival["level"] = 15
	capped_rival["xp"] = 1490
	engagement_game.state.rival_cities[0] = capped_rival
	engagement_game._advance_rival_cities(rival_ai_report)
	capped_rival = engagement_game.state.rival_cities[0]
	assert(int(capped_rival.get("level", 0)) == 15)
	assert(int(capped_rival.get("xp", 99999)) < 1500)
	assert(int(capped_rival.get("district_count", 0)) >= 1)
	var weekly_city_event = engagement_game.get_weekly_city_event()
	assert(str(weekly_city_event.get("id", "")) in ["market_boom","festival_week","energy_saving","development_week"])

	# Resident decisions are enabled only after the city reaches 15 residents.
	engagement_game.state.population = 15
	var decision_satisfaction_before = int(engagement_game.state.satisfaction)
	engagement_game.state["pending_city_decision"] = {"id":"test_decision","options":[{"id":"volunteer","effect":"festival_volunteer"}]}
	var decision_result = engagement_game.resolve_city_decision("volunteer")
	assert(bool(decision_result.get("ok", false)))
	assert(int(engagement_game.state.satisfaction) == decision_satisfaction_before + 2)
	# Emergency decisions must charge the selected cost and apply consequences.
	engagement_game.state["money"] = 1800
	engagement_game.state["pending_city_decision"] = {"id":"test_fire","options":[{"id":"respond","effect":"fire_paid","cost":400}]}
	var fire_money_before = int(engagement_game.state.money)
	var fire_result = engagement_game.resolve_city_decision("respond")
	assert(bool(fire_result.get("ok", false)))
	assert(int(engagement_game.state.money) == fire_money_before - 400)
	assert(int(engagement_game.state.reputation) >= 52)
	engagement_game.state["pending_city_decision"] = {"id":"test_illness","options":[{"id":"treat","effect":"health_paid","cost":350}]}
	var health_before = int(engagement_game.state.needs.health)
	assert(bool(engagement_game.resolve_city_decision("treat").get("ok", false)))
	assert(int(engagement_game.state.needs.health) > health_before)


	# Automatic recruitment must turn new housing into residents, not stranded requests.
	var auto_recruitment_game = EngineScript.new()
	auto_recruitment_game.new_game()
	auto_recruitment_game.state.buildings.append({"id":"small_house","workers":0,"balance":0})
	var automatic_arrivals = auto_recruitment_game._create_house_citizen_requests("small_house")
	assert(automatic_arrivals == 2)
	assert(int(auto_recruitment_game.state.population) == automatic_arrivals)
	assert(auto_recruitment_game.state.citizen_requests.is_empty())
	assert(auto_recruitment_game.state.citizens.size() == automatic_arrivals)

	# Manual mode keeps requests, and switching back to auto accepts them.
	var manual_recruitment_game = EngineScript.new()
	manual_recruitment_game.new_game()
	manual_recruitment_game.set_citizen_recruitment_mode("manual")
	manual_recruitment_game.state.reputation = 25
	manual_recruitment_game.state.buildings.append({"id":"small_house","workers":0,"balance":0})
	var manual_requests = manual_recruitment_game._create_house_citizen_requests("small_house")
	assert(manual_requests == 2)
	# Manual mode creates pending requests without increasing the resident count.
	assert(int(manual_recruitment_game.state.population) == 0)
	assert(manual_recruitment_game.state.citizen_requests.size() == 2)
	manual_recruitment_game.set_citizen_recruitment_mode("auto")
	assert(int(manual_recruitment_game.state.population) == 2)
	assert(manual_recruitment_game.state.citizen_requests.is_empty())
	assert(manual_recruitment_game.state.citizens.size() == 2)


	# Manual house recruitment must obey the same reputation gate as automatic recruitment.
	var low_reputation_recruitment_game = EngineScript.new()
	low_reputation_recruitment_game.new_game()
	low_reputation_recruitment_game.set_citizen_recruitment_mode("manual")
	low_reputation_recruitment_game.state.reputation = 24
	low_reputation_recruitment_game.state.buildings.append({"id":"small_house","workers":0,"balance":0})
	assert(low_reputation_recruitment_game._create_house_citizen_requests("small_house") == 0)
	assert(low_reputation_recruitment_game.state.citizen_requests.is_empty())
	low_reputation_recruitment_game.state.reputation = 25
	assert(low_reputation_recruitment_game._create_house_citizen_requests("small_house") == 2)
	low_reputation_recruitment_game.state.reputation = 24
	var blocked_manual_accept = low_reputation_recruitment_game.accept_citizen_request(0)
	assert(not bool(blocked_manual_accept.get("ok", true)))
	assert(low_reputation_recruitment_game.state.population == 0)
	assert(low_reputation_recruitment_game.state.citizen_requests.size() == 2, "A request remains pending when the city loses eligibility before acceptance")


	# Disconnected homes do not provide usable housing or district residents.
	var disconnected_housing_game = EngineScript.new()
	disconnected_housing_game.new_game()
	disconnected_housing_game.state.districts = [{"id":"A1","name":"آزمایش"}]
	disconnected_housing_game.state.district_road_cells = {"A1":[0, 1, 2]}
	disconnected_housing_game.state.buildings = [{"id":"small_house","workers":0,"balance":0,"zone":"district","district_id":"A1","plot_index":12}]
	disconnected_housing_game.state.population = 2
	disconnected_housing_game._sync_population()
	assert(disconnected_housing_game.get_housing_capacity() == 0, "Disconnected housing must not provide usable capacity")
	assert(int(disconnected_housing_game.state.population) == 2, "Road disconnection must not erase existing residents")
	assert(disconnected_housing_game.state.citizens.size() == 2, "Existing citizen records must survive road disconnection")
	assert(disconnected_housing_game.get_homeless_count() == 2, "Residents in disconnected homes must be individually marked unhoused")
	assert(int(disconnected_housing_game.state.citizens[0].get("home_building_index", -1)) == -1)
	assert(int(disconnected_housing_game._get_district_population().get("A1", 0)) == 0, "Disconnected homes must not inflate district service demand")
	assert(disconnected_housing_game.process_citizen_recruitment_interval(60.0) == 0, "A city without connected housing must not recruit new residents")
	assert(disconnected_housing_game.state.citizens.size() == 2, "Blocked recruitment must preserve existing citizens")

	# Unhoused residents must not be silently reassigned to the first district.
	var mixed_housing_game = EngineScript.new()
	mixed_housing_game.new_game()
	mixed_housing_game.state.districts = [{"id":"A1","name":"اول"},{"id":"A2","name":"دوم"}]
	mixed_housing_game.state.district_road_cells = {"A1":[0, 1, 2],"A2":[0, 1, 2, 3, 4, 5, 6, 7, 8, 9]}
	mixed_housing_game.state.buildings = [
		{"id":"small_house","workers":0,"balance":0,"zone":"district","district_id":"A1","plot_index":12},
		{"id":"small_house","workers":0,"balance":0,"zone":"district","district_id":"A2","plot_index":0}
	]
	mixed_housing_game.state.population = 5
	mixed_housing_game._sync_population()
	assert(mixed_housing_game.get_housing_capacity() == 2, "Only the connected home should provide housing capacity")
	assert(mixed_housing_game.get_homeless_count() == 3, "Only two of five residents can be assigned a connected home")
	assert(int(mixed_housing_game.state.citizens[0].get("home_building_index", -1)) == 1)
	assert(str(mixed_housing_game.state.citizens[0].get("home_district_id", "")) == "A2")
	assert(int(mixed_housing_game.state.citizens[2].get("home_building_index", -1)) == -1)
	var mixed_district_population = mixed_housing_game._get_district_population()
	assert(int(mixed_district_population.get("A1", 0)) == 0, "Disconnected home residents must not be moved into the first district")
	assert(int(mixed_district_population.get("A2", 0)) == 2, "Connected housing should receive only its supported district population")
	assert(int(mixed_district_population.get("A1", 0)) + int(mixed_district_population.get("A2", 0)) == 2, "Unhoused residents must not inflate any district service demand")

	# Citizen growth follows city satisfaction, reputation and available housing.
	var timed_auto_game = EngineScript.new()
	timed_auto_game.new_game()
	timed_auto_game.state.buildings.append({"id":"small_house","workers":0,"balance":0})
	timed_auto_game.state.buildings.append({"id":"small_house","workers":0,"balance":0})
	assert(timed_auto_game.process_citizen_recruitment_interval(59.0) == 0)
	assert(timed_auto_game.process_citizen_recruitment_interval(1.0) == 2)
	assert(int(timed_auto_game.state.population) == 2)
	assert(timed_auto_game.state.citizen_requests.is_empty())
	timed_auto_game.state.satisfaction = 75
	assert(timed_auto_game.process_citizen_recruitment_interval(60.0) == 2)
	assert(int(timed_auto_game.state.population) == 4)

	var low_satisfaction_game = EngineScript.new()
	low_satisfaction_game.new_game()
	low_satisfaction_game.state.buildings.append({"id":"small_house","workers":0,"balance":0})
	low_satisfaction_game.state.satisfaction = 20
	assert(low_satisfaction_game.process_citizen_recruitment_interval(60.0) == 0)
	low_satisfaction_game.state.satisfaction = 35
	assert(low_satisfaction_game.process_citizen_recruitment_interval(60.0) == 1)

	var timed_manual_game = EngineScript.new()
	timed_manual_game.new_game()
	timed_manual_game.set_citizen_recruitment_mode("manual")
	timed_manual_game.state.buildings.append({"id":"small_house","workers":0,"balance":0})
	timed_manual_game.state.buildings.append({"id":"small_house","workers":0,"balance":0})
	assert(timed_manual_game.process_citizen_recruitment_interval(60.0) == 2)
	# Periodic manual recruitment records applicants without adding residents.
	assert(int(timed_manual_game.state.population) == 0)
	assert(timed_manual_game.state.citizen_requests.size() == 2)
	timed_manual_game.state.satisfaction = 75
	assert(timed_manual_game.process_citizen_recruitment_interval(60.0) == 2)
	assert(timed_manual_game.state.citizen_requests.size() == 4)

	# A new city starts without warehouse capacity; add a small warehouse before testing a purchase.
	game.state.buildings.append({"id":"small_warehouse","workers":0,"balance":0})
	game.state.market_stock.food = 10
	var market_money_before = int(game.state.money)
	var market_stock_before = int(game.state.market_stock.food)
	var market_result = game.buy_resource("food", 5)
	assert(bool(market_result.ok))
	assert(int(game.state.resources.food) == 5)
	assert(int(game.state.market_stock.food) == market_stock_before - 5)
	assert(int(game.state.money) < market_money_before)
	var sale_money_before = int(game.state.money)
	var sale_result = game.sell_resource("food", 2)
	assert(bool(sale_result.ok))
	assert(int(game.state.resources.food) == 3)
	assert(int(game.state.market_stock.food) == market_stock_before - 3)
	assert(int(game.state.money) > sale_money_before)

	var food_game = EngineScript.new()
	food_game.new_game()
	# A new city starts with no residents or housing. Build a deterministic
	# four-person test population before checking grocery purchases.
	food_game.state.buildings.append({"id":"normal_house","workers":0,"balance":0})
	food_game.state.buildings.append({"id":"grocery_store","workers":0,"balance":0})
	food_game.state.population = 4
	food_game._sync_population()
	food_game.CitizenSociety.new().ensure_state(food_game)
	food_game.assign_jobs()
	food_game.state.resources.food = 10
	var purchase_report = []
	var purchases = food_game._process_citizen_purchases(purchase_report)
	assert(int(purchases.food_units) == 4)
	assert(int(food_game.state.resources.food) == 6)
	assert(int(purchases.spending) == 40)
	assert(int(purchases.tax) == 4)
	assert(int(food_game.state.buildings[1].balance) == 36)

	var no_shop_game = EngineScript.new()
	no_shop_game.new_game()
	no_shop_game.state.resources.food = 10
	var no_shop_result = no_shop_game._process_citizen_purchases([])
	assert(int(no_shop_result.food_units) == 0)
	assert(int(no_shop_game.state.resources.food) == 10)

	var farm_game = EngineScript.new()
	farm_game.new_game()
	# Farming requires two staffed positions; provide matching housing and residents.
	farm_game.state.buildings.append({"id":"small_house","workers":0,"balance":0})
	farm_game.state.buildings.append({"id":"small_warehouse","workers":0,"balance":0})
	farm_game.state.buildings.append({"id":"farm","workers":0,"balance":0})
	farm_game.state.population = 2
	farm_game._sync_population()
	farm_game.CitizenSociety.new().ensure_state(farm_game)
	farm_game.assign_jobs()
	var farm_report = farm_game.end_day()
	# Two staffed workers produce 4/10 of the farm's nominal output.
	assert(int(farm_game.state.resources.food) == 4)
	assert(int(farm_game.state.market_stock.food) == 10)
	assert(int(farm_game.state.day) == 2)
	assert(int(farm_game.state.last_economy.net_cashflow) == int(farm_game.state.last_economy.treasury_closing) - int(farm_game.state.last_economy.treasury_opening))

	var partial_farm_game = EngineScript.new()
	partial_farm_game.new_game()
	partial_farm_game.state.buildings.append({"id":"small_warehouse","workers":0,"balance":0})
	partial_farm_game.state.population = 1
	partial_farm_game.state.citizens = [{"id":1,"job":"","job_building_index":-1,"wallet":100,"savings":0,"civic_profile_initialized":true}]
	partial_farm_game.state.buildings.append({"id":"farm","workers":0,"balance":0})
	partial_farm_game.assign_jobs()
	partial_farm_game.end_day()
	assert(int(partial_farm_game.state.resources.food) == 2)

	var citizen_loan_game = EngineScript.new()
	citizen_loan_game.new_game()
	citizen_loan_game.state.buildings.append({"id":"central_bank","workers":0,"balance":0})
	citizen_loan_game.state.population = 1
	citizen_loan_game.state.citizens = [{"id":1,"job":"","job_building_index":-1,"wallet":100,"bank_loans":[{"id":1,"principal":500,"interest":50,"remaining":100,"daily_installment":50,"status":"active","missed_days":0}],"civic_profile_initialized":true}]
	citizen_loan_game.assign_jobs()
	var citizen_treasury_before = int(citizen_loan_game.state.money)
	var citizen_day_summary = CitizenSocietyScript.new().process_day(citizen_loan_game, [])
	assert(int(citizen_loan_game.state.citizens[0].wallet) == 47, "Daily basic utility charges must follow bank-loan repayments")
	assert(int(citizen_loan_game.state.citizens[0].bank_loans[0].remaining) == 50)
	assert(int(citizen_loan_game.state.money) == citizen_treasury_before + 50)
	assert(int(citizen_day_summary.citizen_loan_repayments) == 50)

	var fleet_game = EngineScript.new()
	fleet_game.new_game()
	fleet_game.state.buildings.append({"id":"normal_house","workers":0,"balance":0})
	fleet_game.state.buildings.append({"id":"transport_depot","workers":0,"balance":0})
	fleet_game.state.population = 4
	fleet_game._sync_population()
	fleet_game.CitizenSociety.new().ensure_state(fleet_game)
	fleet_game.assign_jobs()
	assert(int(fleet_game.get_transport_truck_count()) == 2)
	assert(int(fleet_game.get_transport_daily_capacity()) == 20)

	var migration_game = EngineScript.new()
	migration_game.state = {"version":9,"buildings":[],"citizens":[],"resources":{},"market_stock":{"food":60},"trade_proposals":[{"id":99,"kind":"export"}],"trade_proposals_day":9,"storage_rules":{"food":{"minimum":0,"maximum":40}}}
	migration_game._normalize_state()
	assert(int(migration_game.state.version) == 20)
	assert(migration_game.state.resources.has("food"))
	assert(int(migration_game.state.market_stock.food) == 60, "Loading a legacy save must preserve a legitimate market stock of 60")
	assert(int(migration_game.state.market_stock.wood) == 10, "Missing market resources should receive the current default stock")
	assert(migration_game.state.trade_proposals.is_empty())
	assert(int(migration_game.state.trade_proposals_day) == 0)
	assert(not migration_game.state.has("storage_rules"))

	# Version-19 market stock can legitimately exceed ten after player sales;
	# only the legacy untouched default of 60 is converted.
	var current_market_game = EngineScript.new()
	current_market_game.state = {"version":19,"buildings":[],"citizens":[],"resources":{},"market_stock":{"food":60}}
	current_market_game._normalize_state()
	assert(int(current_market_game.state.market_stock.food) == 60)

	# The municipal hall unlocks municipal controls and starts the private economy.
	var civic_gate_game = EngineScript.new()
	civic_gate_game.new_game()
	assert(not civic_gate_game.has_municipal_hall())
	# The civic-gate scenario needs enough residents to meet the hall's
	# population requirement and staff both the hall and the private shop.
	civic_gate_game.state.buildings.append({"id":"normal_house","workers":0,"balance":0})
	civic_gate_game.state.buildings.append({"id":"normal_house","workers":0,"balance":0})
	civic_gate_game.state.population = 6
	civic_gate_game._sync_population()
	civic_gate_game.CitizenSociety.new().ensure_state(civic_gate_game)
	civic_gate_game.assign_jobs()
	var gated_business = {"id":1,"owner_citizen_id":1,"building_id":"grocery_store","balance":200,"jobs":2,"wage":20,"revenue_per_worker":100,"tax_paid_total":0,"tax_credit":0}
	civic_gate_game.state.private_businesses.append(gated_business)
	var gated_report = []
	var gated_summary = CitizenSocietyScript.new().process_day(civic_gate_game, gated_report)
	assert(int(gated_summary.private_business_tax) == 0)
	assert(int(civic_gate_game.state.private_businesses[0].balance) == 200)
	assert(civic_gate_game.state.business_requests.is_empty())
	assert(not civic_gate_game.resolve_civic_request(999, true).ok)
	assert(not civic_gate_game.adjust_business_tax(1).ok)
	var hall_build_result = civic_gate_game.build("municipal_hall")
	assert(bool(hall_build_result.ok))
	assert(not civic_gate_game.has_municipal_hall())
	civic_gate_game.state.constructions[0]["finish_at"] = 0
	civic_gate_game.process_constructions()
	assert(civic_gate_game.has_municipal_hall())
	assert(bool(civic_gate_game.adjust_business_tax(1).ok))
	var unlocked_business_balance = int(civic_gate_game.state.private_businesses[0].balance)
	var unlocked_summary = CitizenSocietyScript.new().process_day(civic_gate_game, [])
	assert(int(unlocked_summary.private_business_tax) > 0)
	assert(int(civic_gate_game.state.private_businesses[0].balance) < unlocked_business_balance + 200)

	# District service capacity reaches neighboring districts, but never exceeds its resident capacity.
	var district_service_game = EngineScript.new()
	district_service_game.new_game()
	# Twenty houses fill the first district's residential quota; the 21st
	# belongs to the neighboring district and provides the final two residents.
	for house_index in range(21):
		district_service_game.state.buildings.append({"id":"small_house","workers":0,"balance":0})
	district_service_game.state.buildings.append({"id":"hospital","workers":0,"balance":0})
	district_service_game.state.population = 42
	district_service_game._sync_population()
	district_service_game._ensure_building_locations()
	district_service_game.assign_jobs()
	var district_population = district_service_game._get_district_population()
	assert(district_service_game.state.districts.size() == 2)
	assert(int(district_population.get("A1", 0)) == 40)
	assert(int(district_population.get("A2", 0)) == 2)
	# Municipal service capacity scales with staffed positions, just like production.
	var water_service_data = district_service_game.BUILDINGS.get("water_tower", {})
	assert(CityServicesSystemScript._get_effective_service_capacity(water_service_data, 0) == 0, "Unstaffed water tower must provide no service")
	assert(CityServicesSystemScript._get_effective_service_capacity(water_service_data, 1) == 18, "Half-staffed water tower must provide half capacity")
	assert(CityServicesSystemScript._get_effective_service_capacity(water_service_data, 2) == 35, "Fully staffed water tower must provide nominal capacity")
	assert(CityServicesSystemScript._get_effective_service_capacity(water_service_data, 3) == 35, "Extra workers must not exceed nominal service capacity")
	var hospital_coverage = district_service_game._calculate_district_service_coverage("health")
	assert(int(hospital_coverage.coverage.get("A1", 0)) == 100)
	assert(int(hospital_coverage.coverage.get("A2", 0)) == 100)

	# Shared service capacity is distributed by unmet demand, with stable ID-based tie breaking.
	var allocation_game = EngineScript.new()
	allocation_game.new_game()
	allocation_game.state.districts = [{"id":"A1"},{"id":"A2"},{"id":"A3"}]
	var equal_demand = {"A1":10,"A2":10,"A3":10}
	var equal_served = {"A1":0,"A2":0,"A3":0}
	var allocation_left = CityServicesSystemScript._allocate_service_capacity_to_districts(allocation_game, [0, 1, 2], 5, equal_demand, equal_served)
	assert(allocation_left == 0)
	assert(int(equal_served.A1) == 2 and int(equal_served.A2) == 2 and int(equal_served.A3) == 1, "Equal remainders must use stable district IDs, not district array order")
	allocation_game.state.districts = [{"id":"A3"},{"id":"A2"},{"id":"A1"}]
	var reordered_served = {"A1":0,"A2":0,"A3":0}
	CityServicesSystemScript._allocate_service_capacity_to_districts(allocation_game, [0, 1, 2], 5, equal_demand, reordered_served)
	assert(reordered_served == equal_served, "Reordering districts must not change proportional allocation")
	var weighted_served = {"A1":0,"A2":0,"A3":0}
	CityServicesSystemScript._allocate_service_capacity_to_districts(allocation_game, [0, 1, 2], 12, {"A1":10,"A2":20,"A3":30}, weighted_served)
	assert(int(weighted_served.A1) == 2 and int(weighted_served.A2) == 4 and int(weighted_served.A3) == 6, "Shared service must follow each district's unmet population demand")
	var capped_served = {"A1":9,"A2":0,"A3":0}
	CityServicesSystemScript._allocate_service_capacity_to_districts(allocation_game, [0, 1, 2], 8, {"A1":10,"A2":10,"A3":10}, capped_served)
	assert(int(capped_served.A1) == 9 and int(capped_served.A2) == 4 and int(capped_served.A3) == 4, "Largest-remainder allocation must distribute capacity by unmet demand without exceeding district demand")
	# Citizen service requests are district-based, persistent, and do not flood the inbox.
	var district_report_game = EngineScript.new()
	district_report_game.new_game()
	# Service complaints require an inhabited district; an empty new city has no residents to report.
	district_report_game.state.buildings.append({"id":"small_house","workers":0,"balance":0})
	district_report_game.state.population = 1
	district_report_game._sync_population()
	assert(district_report_game.check_citizen_reports())
	assert(district_report_game.state.active_service_report_keys.size() == 1)
	var first_service_report_key = str(district_report_game.state.active_service_report_keys[0])
	assert(first_service_report_key.begins_with("service_"))
	assert(not district_report_game.check_citizen_reports())
	assert(district_report_game.state.active_service_report_keys.size() == 1)
	var first_service_report_index = -1
	for report_index in range(district_report_game.state.report_events.size()):
		if str(district_report_game.state.report_events[report_index].get("issue_key", "")) == first_service_report_key:
			first_service_report_index = report_index
			break
	assert(first_service_report_index >= 0)
	district_report_game.state.buildings.append({"id":"school","workers":0,"balance":0})
	district_report_game._ensure_building_locations()
	district_report_game.assign_jobs()
	assert(district_report_game.check_citizen_reports())
	assert(bool(district_report_game.state.report_events[first_service_report_index].get("resolved", false)))
	assert(district_report_game.state.active_service_report_keys.size() == 1)
	assert(str(district_report_game.state.active_service_report_keys[0]) != first_service_report_key)

	# Each neighborhood has independent residential, service and commercial quotas.
	var district_quota_game = EngineScript.new()
	district_quota_game.new_game()
	district_quota_game.state.buildings = []
	district_quota_game.state.constructions = []
	district_quota_game.state.private_businesses = []
	district_quota_game._ensure_building_locations()
	for house_index in range(20):
		district_quota_game._assign_building_location("small_house")
	for service_index in range(15):
		district_quota_game._assign_building_location("small_park")
	for commercial_index in range(15):
		district_quota_game._assign_building_location("grocery_store")
	assert(district_quota_game.state.districts.size() == 1)
	var full_quota_district = district_quota_game.state.districts[0]
	assert(int(full_quota_district.get("building_count", 0)) == 50)
	assert(int(full_quota_district.get("residential_count", 0)) == 20)
	assert(int(full_quota_district.get("service_count", 0)) == 15)
	assert(int(full_quota_district.get("commercial_count", 0)) == 15)
	assert(not district_quota_game._district_can_accept(full_quota_district, "small_house"))
	assert(not district_quota_game._district_can_accept(full_quota_district, "small_park"))
	assert(not district_quota_game._district_can_accept(full_quota_district, "grocery_store"))
	assert(district_quota_game._assign_building_location("small_park").district_id == "A2")

	# The same building type may be built more than twice; private businesses count by building type.
	var private_district_game = EngineScript.new()
	private_district_game.new_game()
	private_district_game.state.buildings = []
	private_district_game.state["private_businesses"] = [
		{"id":101,"building_id":"grocery_store","name":"فروشگاه خصوصی"},
		{"id":102,"building_id":"grocery_store","name":"فروشگاه دوم"},
		{"id":103,"building_id":"grocery_store","name":"فروشگاه سوم"}
	]
	private_district_game._ensure_building_locations()
	var private_district = private_district_game.state.districts[0]
	assert(int(private_district.get("commercial_count", 0)) == 3)
	assert(int(private_district.building_type_counts.get("grocery_store", 0)) == 3)
	assert(not private_district.building_type_counts.has("101"))
	assert(str(private_district_game.state.private_businesses[2].district_id) == "A1")

	# Industrial factories must stay outside residential districts, including legacy saves and pending projects.
	var industrial_placement_game = EngineScript.new()
	industrial_placement_game.new_game()
	industrial_placement_game.state.buildings.append({"id":"factory","workers":0,"balance":0,"zone":"district","district_id":"A1","district_name":"محله A1"})
	industrial_placement_game.state.constructions.append({"id":"factory","finish_at":9999999999,"zone":"district","district_id":"A1","district_name":"محله A1"})
	industrial_placement_game.state.buildings.append({"id":"small_house","workers":0,"balance":0})
	industrial_placement_game._ensure_building_locations()
	assert(str(industrial_placement_game.state.buildings[-2].get("zone","")) == "industrial")
	assert(str(industrial_placement_game.state.buildings[-2].get("district_id","")) == "")
	assert(str(industrial_placement_game.state.constructions[0].get("zone","")) == "industrial")
	assert(str(industrial_placement_game.state.constructions[0].get("district_id","")) == "")
	assert(str(industrial_placement_game.state.buildings[-1].get("zone","")) == "district")

	# Population reconciliation repairs malformed legacy records and duplicate IDs safely.
	var citizen_repair_game = EngineScript.new()
	citizen_repair_game.new_game()
	citizen_repair_game.state.population = 3
	citizen_repair_game.state.citizens = [
		{"id":44,"wallet":321},
		"invalid citizen record",
		{"id":44,"wallet":654},
		{"wallet":987}
	]
	citizen_repair_game._sync_population()
	assert(citizen_repair_game.state.population == 3)
	assert(citizen_repair_game.state.citizens.size() == 3)
	var repaired_ids = {}
	for repaired_citizen in citizen_repair_game.state.citizens:
		var repaired_id = int(repaired_citizen.get("id", 0))
		assert(repaired_id > 0 and not repaired_ids.has(repaired_id), "Every resident must have a unique positive ID")
		repaired_ids[repaired_id] = true
	assert(int(citizen_repair_game.state.citizens[0].wallet) == 321)
	assert(int(citizen_repair_game.state.citizens[1].wallet) == 654)
	assert(int(citizen_repair_game.state.citizens[2].wallet) == 987)

	# Private business owners count as employed rather than appearing in both owner and unemployed totals.
	var employment_count_game = EngineScript.new()
	employment_count_game.new_game()
	employment_count_game.state.population = 3
	employment_count_game.state.citizens = [
		{"id":1,"job":"farm"},
		{"id":2,"private_job_id":12},
		{"id":3,"private_business_id":12}
	]
	assert(employment_count_game.get_employed_count() == 3)
	assert(employment_count_game.get_unemployed_count() == 0)

	# Citizens independently select roles that fit their personal career interests.
	var independent_jobs_game = EngineScript.new()
	independent_jobs_game.new_game()
	independent_jobs_game.state.population = 2
	independent_jobs_game.state.citizens = [
		{"id":1,"job":"","job_building_index":-1,"business_interest":"industry","career_sector":"industry","education":35,"creativity":30,"initiative":75},
		{"id":2,"job":"","job_building_index":-1,"business_interest":"food","career_sector":"food","education":35,"creativity":75,"initiative":45}
	]
	independent_jobs_game.state.buildings.append({"id":"farm","workers":0,"balance":0})
	independent_jobs_game.state.buildings.append({"id":"factory","workers":0,"balance":0})
	independent_jobs_game.assign_jobs()
	assert(str(independent_jobs_game.state.citizens[0].get("job","")) == "factory")
	assert(str(independent_jobs_game.state.citizens[1].get("job","")) == "farm")

	# Unpaid household wages remain outstanding and are repaid only from available cash.
	var payroll_arrears_citizen = {"id":91,"wallet":100,"savings":0,"wage_arrears":25}
	var partial_payroll = CityEconomySystemScript._calculate_citizen_payroll(payroll_arrears_citizen, 50, 30)
	assert(int(partial_payroll.due) == 75)
	assert(int(partial_payroll.paid) == 30)
	assert(int(partial_payroll.arrears) == 45, "Unpaid wages must remain as arrears rather than disappearing")
	var no_cash_payroll = CityEconomySystemScript._calculate_citizen_payroll(payroll_arrears_citizen, 50, 0)
	assert(int(no_cash_payroll.paid) == 0 and int(no_cash_payroll.arrears) == 75, "A city with no payroll cash must not mint wages")
	var recovered_payroll = CityEconomySystemScript._calculate_citizen_payroll({"wallet":100,"wage_arrears":45}, 50, 200)
	assert(int(recovered_payroll.paid) == 95 and int(recovered_payroll.arrears) == 0, "Outstanding wages must be recoverable when treasury cash returns")
	var full_wallet_payroll = CityEconomySystemScript._calculate_citizen_payroll({"wallet":500,"wage_arrears":10}, 50, 200)
	assert(int(full_wallet_payroll.paid) == 0 and int(full_wallet_payroll.arrears) == 60, "Payroll must respect citizen wallet capacity")

	# Personal savings follow each citizen's saving habit and remain available for essential food.
	var savings_game = EngineScript.new()
	savings_game.new_game()
	var saver = {"id":7,"wallet":100,"saving_habit":100,"savings":0}
	saver = savings_game._apply_citizen_payday(saver, 100)
	assert(int(saver.wallet) == 160)
	assert(int(saver.savings) == 40)
	assert(int(saver.last_savings_deposit) == 40)
	var savings_food_game = EngineScript.new()
	savings_food_game.new_game()
	savings_food_game.state.citizens = [{"id":1,"wallet":0,"savings":40}]
	savings_food_game.state.population = 1
	savings_food_game.state.resources.food = 4
	savings_food_game.state.needs.food = 0
	savings_food_game.state.buildings.append({"id":"grocery_store","workers":0,"balance":0})
	savings_food_game.assign_jobs()
	var savings_purchase = savings_food_game._process_citizen_purchases([])
	assert(int(savings_purchase.food_units) == 3)
	assert(int(savings_food_game.state.citizens[0].wallet) == 0)
	assert(int(savings_food_game.state.citizens[0].savings) == 10)

	# Failed revenue settlement must not leave a partial deposit in the treasury.
	var atomic_trade_game = EngineScript.new()
	atomic_trade_game.new_game()
	var atomic_trade_capacity = atomic_trade_game.get_treasury_capacity()
	atomic_trade_game.state.money = atomic_trade_capacity - 5
	var atomic_trade_money_before = int(atomic_trade_game.state.money)
	var atomic_trade_stock_before = int(atomic_trade_game.state.resources.wood)
	var atomic_trade_result = TradeSystemScript._settle_trade(atomic_trade_game, "wood", 1, 20, 1)
	assert(not bool(atomic_trade_result.ok))
	assert(int(atomic_trade_game.state.money) == atomic_trade_money_before)
	assert(int(atomic_trade_game.state.resources.wood) == atomic_trade_stock_before)

	# Below 15 residents, food shortages affect the food index but not satisfaction.
	var food_shortage_game = EngineScript.new()
	food_shortage_game.new_game()
	food_shortage_game.state.population = 2
	food_shortage_game.state.citizens = [
		{"id":1,"wallet":100,"savings":0},
		{"id":2,"wallet":100,"savings":0}
	]
	food_shortage_game.state.needs.food = 60
	food_shortage_game.state.satisfaction = 70
	food_shortage_game.state.resources.food = 1
	food_shortage_game.state.buildings.append({"id":"grocery_store","workers":0,"balance":0})
	food_shortage_game.assign_jobs()
	var shortage_report = []
	var shortage_result = food_shortage_game._process_citizen_purchases(shortage_report)
	assert(int(shortage_result.food_demand) == 2)
	assert(int(shortage_result.food_units) == 1)
	assert(int(shortage_result.food_shortage) == 1)
	assert(int(food_shortage_game.state.needs.food) < 60)
	assert(int(food_shortage_game.state.satisfaction) == 70, "Food purchases must not apply a second satisfaction penalty outside the service score")
	assert(not shortage_report.is_empty())
	# Festival satisfaction bonuses must be applied after service recalculation and respect the 15-resident gate.
	var festival_gate_game = EngineScript.new()
	festival_gate_game.new_game()
	festival_gate_game.state.population = 14
	festival_gate_game.state.satisfaction = 70
	CityEconomySystemScript._apply_daily_satisfaction_modifiers(festival_gate_game, {"id":"festival_week"})
	assert(int(festival_gate_game.state.satisfaction) == 70, "Festival bonus must wait for 15 residents")
	festival_gate_game.state.population = 15
	CityEconomySystemScript._apply_daily_satisfaction_modifiers(festival_gate_game, {"id":"festival_week"})
	assert(int(festival_gate_game.state.satisfaction) == 71, "Festival bonus must apply after the service score is finalized")
	festival_gate_game.state.satisfaction = 100
	CityEconomySystemScript._apply_daily_satisfaction_modifiers(festival_gate_game, {"id":"festival_week"})
	assert(int(festival_gate_game.state.satisfaction) == 100, "Festival bonus must not exceed the satisfaction cap")

	# Even with food in storage, having no staffed food shop leaves citizens underserved.
	var no_food_shop_game = EngineScript.new()
	no_food_shop_game.new_game()
	no_food_shop_game.state.buildings.append({"id":"small_house","workers":0,"balance":0})
	no_food_shop_game.state.population = 1
	no_food_shop_game._sync_population()
	no_food_shop_game.state.needs.food = 60
	no_food_shop_game.state.resources.food = 5
	var no_food_shop_report = []
	var no_food_shop_result = no_food_shop_game._process_citizen_purchases(no_food_shop_report)
	assert(int(no_food_shop_result.food_units) == 0)
	assert(int(no_food_shop_result.food_shortage) == int(no_food_shop_result.food_demand))
	assert(int(no_food_shop_game.state.needs.food) < 60)
	assert(int(no_food_shop_game.state.resources.food) == 5)

	# A missing intermediate input must stop the next production stage and explain why.
	var chain_game = EngineScript.new()
	chain_game.new_game()
	chain_game.state.level = 4
	chain_game.state.buildings.append({"id":"normal_house","workers":0,"balance":0})
	chain_game.state.buildings.append({"id":"small_warehouse","workers":0,"balance":0})
	chain_game.state.population = 4
	chain_game._sync_population()
	chain_game.CitizenSociety.new().ensure_state(chain_game)
	chain_game.state.resources.wood = 0
	var chain_lumber_before = int(chain_game.state.resources.lumber)
	chain_game.state.buildings.append({"id":"sawmill","workers":0,"balance":0})
	chain_game.assign_jobs()
	var chain_report = str(chain_game.end_day(false, false))
	assert(chain_report.find("کارخانه الوارسازی متوقف شد") >= 0)
	assert(chain_report.find("چوب کافی نیست") >= 0)
	assert(int(chain_game.state.resources.lumber) == chain_lumber_before)

	# Daily cashflow includes private taxes and citizen loan flows.
	var cashflow_state = {"last_economy":{"gross_income":100,"accepted_income":90,"net_cashflow":20}}
	CityEconomySystemScript._apply_citizen_economy_to_last_report(cashflow_state, {
		"private_business_tax":15,
		"citizen_loan_repayments":10,
		"citizen_loan_disbursements":50
	})
	assert(int(cashflow_state.last_economy.gross_income) == 125)
	assert(int(cashflow_state.last_economy.accepted_income) == 115)
	assert(int(cashflow_state.last_economy.net_cashflow) == -5)
	assert(int(cashflow_state.last_economy.private_business_tax) == 15)
	assert(int(cashflow_state.last_economy.citizen_loan_repayments) == 10)
	assert(int(cashflow_state.last_economy.citizen_loan_disbursements) == 50)

	# Provincial trade stock recovers gradually and never exceeds the province's base supply.
	var province_game = EngineScript.new()
	province_game.new_game()
	assert(province_game.get_daily_trade_city_ids().size() == 3)
	# An older saved daily list with 21 entries must be rebuilt to the level-30 target of 22.
	var trade_count_game = EngineScript.new()
	trade_count_game.new_game()
	trade_count_game.state.level = 30
	var legacy_daily_ids = []
	for trade_city_id in trade_count_game.TRADE_CITIES.keys():
		if str(trade_city_id) not in ["mehrabad","navid","golestan"]:
			legacy_daily_ids.append(str(trade_city_id))
	trade_count_game.state.daily_trade_city_ids = legacy_daily_ids.slice(0, 21)
	trade_count_game.state.daily_trade_city_day = int(trade_count_game.state.day)
	trade_count_game.state.daily_trade_city_level = 30
	var repaired_daily_ids = trade_count_game.get_daily_trade_city_ids()
	assert(repaired_daily_ids.size() == 22, "Level 30 provincial trade must show all 22 configured destinations.")
	assert(repaired_daily_ids.size() == repaired_daily_ids.duplicate().size())
	province_game.ensure_trade_proposals()
	var daily_import_offers = 0
	var daily_export_offers = 0
	for offer in province_game.state.get("trade_proposals", []):
		if str(offer.get("kind", "")) == "import":
			daily_import_offers += 1
		elif str(offer.get("kind", "")) == "export":
			daily_export_offers += 1
	assert(daily_import_offers == 3)
	assert(daily_export_offers == 3)

	# First-time province trades must copy fallback dictionaries rather than
	# mutating the province catalog's base supply and demand.
	var tabriz_base_supply = int(province_game.TRADE_CITIES.tabriz.supply.iron_ore)
	var tabriz_base_demand = int(province_game.TRADE_CITIES.tabriz.demand.iron_ore)
	province_game.state.buildings.append({"id":"normal_house","workers":0,"balance":0})
	province_game.state.buildings.append({"id":"small_warehouse","workers":0,"balance":0})
	province_game.state.buildings.append({"id":"transport_depot","workers":0,"balance":0})
	province_game.state.population = 2
	province_game._sync_population()
	province_game.CitizenSociety.new().ensure_state(province_game)
	province_game.assign_jobs()
	var tabriz_import_result = province_game.order_import("tabriz", "iron_ore", 1)
	assert(bool(tabriz_import_result.ok))
	assert(int(province_game.TRADE_CITIES.tabriz.supply.iron_ore) == tabriz_base_supply)
	assert(int(province_game.state.city_export_stock.tabriz.iron_ore) == tabriz_base_supply - 1)
	province_game.state.resources.iron_ore = 1
	var tabriz_export_result = province_game.trade_with_city("tabriz", "iron_ore", 1)
	assert(bool(tabriz_export_result.ok))
	assert(int(province_game.TRADE_CITIES.tabriz.demand.iron_ore) == tabriz_base_demand)
	assert(int(province_game.state.trade_demand_remaining.tabriz.iron_ore) == tabriz_base_demand - 1)
	var province_base_supply = int(province_game.TRADE_CITIES.mehrabad.supply.wood)
	province_game.state.city_export_stock.mehrabad.wood = 0
	province_game.state.trade_demand_remaining.mehrabad.wood = 0
	province_game._restock_provincial_trade_supply()
	var province_restocked = int(province_game.state.city_export_stock.mehrabad.wood)
	assert(province_restocked > 0)
	assert(province_restocked <= province_base_supply)
	province_game._refresh_trade_capacity()
	assert(int(province_game.state.trade_demand_remaining.mehrabad.wood) == int(province_game.TRADE_CITIES.mehrabad.demand.wood))
	province_game._restock_provincial_trade_supply()
	assert(int(province_game.state.city_export_stock.mehrabad.wood) >= province_restocked)
	assert(int(province_game.state.city_export_stock.mehrabad.wood) <= province_base_supply)


	# Demolishing one home only displaces its residents; surviving residents keep their home after index shifts.
	var demolition_housing_game = EngineScript.new()
	demolition_housing_game.new_game()
	demolition_housing_game.state.districts = [{"id":"A1","name":"آزمایش","residential_count":2,"service_count":0,"commercial_count":0}]
	demolition_housing_game.state.buildings = [
		{"id":"small_house","workers":0,"balance":0,"zone":"district","district_id":"A1","district_name":"آزمایش","plot_index":-1},
		{"id":"small_house","workers":0,"balance":0,"zone":"district","district_id":"A1","district_name":"آزمایش","plot_index":-1}
	]
	demolition_housing_game.state.population = 4
	demolition_housing_game.state.citizens = [
		{"id":1,"home_building_index":0,"home_district_id":"A1"},
		{"id":2,"home_building_index":0,"home_district_id":"A1"},
		{"id":3,"home_building_index":1,"home_district_id":"A1"},
		{"id":4,"home_building_index":1,"home_district_id":"A1"}
	]
	var demolition_result = CityConstructionSystemScript.demolish(demolition_housing_game, 0)
	assert(bool(demolition_result.get("ok", false)))
	assert(demolition_housing_game.state.buildings.size() == 1)
	assert(demolition_housing_game.get_homeless_count() == 2, "Only residents displaced by the demolished home should become unhoused when remaining capacity is full")
	var demolition_summary = demolition_housing_game.get_homeless_summary()
	assert(int(demolition_summary.get("grace_count", 0)) == 2)
	assert(int(demolition_summary.get("at_risk_count", 0)) == 0)
	for remaining_citizen in demolition_housing_game.state.citizens:
		var resident_id = int(remaining_citizen.get("id", 0))
		if resident_id <= 2:
			assert(int(remaining_citizen.get("home_building_index", -1)) == -1, "Residents of the demolished home must lose that home reference")
		else:
			assert(int(remaining_citizen.get("home_building_index", -1)) == 0, "Residents of the surviving home must retain it after the building index shifts")
	# Each displaced resident receives two full days before gradual departure begins.
	assert(demolition_housing_game._process_homeless_departures([]) == 0)
	assert(demolition_housing_game._process_homeless_departures([]) == 0)
	assert(demolition_housing_game._process_homeless_departures([]) == 1)
	assert(demolition_housing_game.state.citizens.size() == 3)
	assert(demolition_housing_game.get_homeless_count() == 1)
	# Rebuilding connected capacity rehouses the remaining displaced resident without changing population.
	var population_before_rebuild = int(demolition_housing_game.state.population)
	demolition_housing_game.state.buildings.append({"id":"small_house","workers":0,"balance":0,"zone":"district","district_id":"A1","district_name":"آزمایش","plot_index":-1})
	demolition_housing_game._sync_citizen_housing()
	assert(demolition_housing_game.get_homeless_count() == 0)
	assert(int(demolition_housing_game.state.population) == population_before_rebuild)
	for rehoused_citizen in demolition_housing_game.state.citizens:
		assert(int(rehoused_citizen.get("home_building_index", -1)) >= 0, "Every resident must have a valid home after sufficient capacity is restored")

	# Demolition must preserve the displaced resident's preferred district for immediate rehousing.
	var demolished_district_game = EngineScript.new()
	demolished_district_game.new_game()
	demolished_district_game.state.districts = [
		{"id":"A1","name":"محله اول","residential_count":2,"service_count":0,"commercial_count":0},
		{"id":"A2","name":"محله دوم","residential_count":1,"service_count":0,"commercial_count":0}
	]
	demolished_district_game.state.buildings = [
		{"id":"small_house","zone":"district","district_id":"A1","district_name":"محله اول","plot_index":-1},
		{"id":"small_house","zone":"district","district_id":"A1","district_name":"محله اول","plot_index":-1},
		{"id":"small_house","zone":"district","district_id":"A2","district_name":"محله دوم","plot_index":-1}
	]
	demolished_district_game.state.population = 2
	demolished_district_game.state.citizens = [
		{"id":41,"home_building_index":0,"home_district_id":"A1","preferred_home_district_id":"A1"},
		{"id":42,"home_building_index":2,"home_district_id":"A2","preferred_home_district_id":"A2"}
	]
	var district_demolition_result = CityConstructionSystemScript.demolish(demolished_district_game, 0)
	assert(bool(district_demolition_result.get("ok", false)))
	assert(int(demolished_district_game.state.citizens[0].get("home_building_index", -1)) == 0, "A1 resident should be rehoused in the vacant A1 house after demolition")
	assert(str(demolished_district_game.state.citizens[0].get("home_district_id", "")) == "A1")
	assert(int(demolished_district_game.state.citizens[1].get("home_building_index", -1)) == 1, "A2 resident must retain their home after index shift")
	assert(demolished_district_game.get_homeless_count() == 0)

	# Legacy citizens without preferred_home_district_id must keep their
	# original district when their house is demolished and same-district capacity exists.
	var legacy_demolition_game = EngineScript.new()
	legacy_demolition_game.new_game()
	legacy_demolition_game.state.districts = [
		{"id":"A1","name":"محله اول","residential_count":2,"service_count":0,"commercial_count":0},
		{"id":"A2","name":"محله دوم","residential_count":1,"service_count":0,"commercial_count":0}
	]
	legacy_demolition_game.state.buildings = [
		{"id":"small_house","zone":"district","district_id":"A1","district_name":"محله اول","plot_index":-1},
		{"id":"small_house","zone":"district","district_id":"A1","district_name":"محله اول","plot_index":-1},
		{"id":"small_house","zone":"district","district_id":"A2","district_name":"محله دوم","plot_index":-1}
	]
	legacy_demolition_game.state.population = 2
	legacy_demolition_game.state.citizens = [
		{"id":51,"home_building_index":0,"home_district_id":"A1"},
		{"id":52,"home_building_index":2,"home_district_id":"A2"}
	]
	var legacy_demolition_result = CityConstructionSystemScript.demolish(legacy_demolition_game, 0)
	assert(bool(legacy_demolition_result.get("ok", false)))
	assert(str(legacy_demolition_game.state.citizens[0].get("preferred_home_district_id", "")) == "A1", "Demolition must preserve the district preference missing from legacy citizen records")
	assert(int(legacy_demolition_game.state.citizens[0].get("home_building_index", -1)) == 0, "Legacy resident should be rehoused in the vacant house in their original district")
	assert(int(legacy_demolition_game.state.citizens[1].get("home_building_index", -1)) == 1, "Other district resident must retain their shifted home reference")
	assert(legacy_demolition_game.get_homeless_count() == 0)

	# Rehousing uses only vacant capacity and never moves residents out of an already valid home.
	var partial_vacancy_game = EngineScript.new()
	partial_vacancy_game.new_game()
	partial_vacancy_game.state.districts = [{"id":"A1","name":"آزمایش","residential_count":2,"service_count":0,"commercial_count":0}]
	partial_vacancy_game.state.buildings = [
		{"id":"small_house","workers":0,"balance":0,"zone":"district","district_id":"A1","district_name":"آزمایش","plot_index":-1},
		{"id":"small_house","workers":0,"balance":0,"zone":"district","district_id":"A1","district_name":"آزمایش","plot_index":-1}
	]
	partial_vacancy_game.state.population = 3
	partial_vacancy_game.state.citizens = [
		{"id":21,"home_building_index":0,"home_district_id":"A1"},
		{"id":22,"home_building_index":0,"home_district_id":"A1"},
		{"id":23,"home_building_index":-1,"home_district_id":""}
	]
	assert(int(partial_vacancy_game.BUILDINGS.small_house.capacity) == 2, "Housing regression assumes two residents per small house")
	assert(partial_vacancy_game._sync_citizen_housing() == 0)
	assert(int(partial_vacancy_game.state.citizens[0].get("home_building_index", -1)) == 0, "The first current resident must remain in their valid home")
	assert(int(partial_vacancy_game.state.citizens[1].get("home_building_index", -1)) == 0, "The second current resident must remain in their valid home")
	assert(int(partial_vacancy_game.state.citizens[2].get("home_building_index", -1)) == 1, "A homeless resident must take the vacant capacity in the second house")
	assert(str(partial_vacancy_game.state.citizens[2].get("home_district_id", "")) == "A1")
	assert(int(partial_vacancy_game.state.population) == 3, "Rehousing must not change the population")

	# Residents displaced from one district should first use vacant housing in that same district.
	var district_rehousing_game = EngineScript.new()
	district_rehousing_game.new_game()
	district_rehousing_game.state.districts = [
		{"id":"A1","name":"محله اول","residential_count":2,"service_count":0,"commercial_count":0},
		{"id":"A2","name":"محله دوم","residential_count":1,"service_count":0,"commercial_count":0}
	]
	district_rehousing_game.state.district_road_cells = {"A1":[0,1,2],"A2":[0,1,2]}
	district_rehousing_game.state.buildings = [
		{"id":"small_house","zone":"district","district_id":"A1","district_name":"محله اول","plot_index":8},
		{"id":"small_house","zone":"district","district_id":"A2","district_name":"محله دوم","plot_index":-1},
		{"id":"small_house","zone":"district","district_id":"A1","district_name":"محله اول","plot_index":-1}
	]
	district_rehousing_game.state.population = 2
	district_rehousing_game.state.citizens = [
		{"id":31,"home_building_index":0,"home_district_id":"A1"},
		{"id":32,"home_building_index":1,"home_district_id":"A2"}
	]
	assert(district_rehousing_game._sync_citizen_housing() == 0)
	assert(int(district_rehousing_game.state.citizens[0].get("home_building_index", -1)) == 2, "A1 resident displaced by a disconnected road must be rehoused in vacant A1 capacity first")
	assert(str(district_rehousing_game.state.citizens[0].get("home_district_id", "")) == "A1")
	assert(int(district_rehousing_game.state.citizens[1].get("home_building_index", -1)) == 1, "A2 resident must keep their existing home")
	assert(int(district_rehousing_game.state.population) == 2)

	# District population totals must match housed residents after cross-district rehousing.
	var district_population_game = EngineScript.new()
	district_population_game.new_game()
	district_population_game.state.districts = [
		{"id":"A1","name":"محله اول","residential_count":2,"service_count":0,"commercial_count":0},
		{"id":"A2","name":"محله دوم","residential_count":1,"service_count":0,"commercial_count":0}
	]
	district_population_game.state.district_road_cells = {"A1":[0,1,2],"A2":[0,1,2]}
	district_population_game.state.buildings = [
		{"id":"small_house","zone":"district","district_id":"A1","district_name":"محله اول","plot_index":-1},
		{"id":"small_house","zone":"district","district_id":"A2","district_name":"محله دوم","plot_index":8},
	]
	district_population_game.state.population = 3
	district_population_game.state.citizens = [
		{"id":41,"home_building_index":0,"home_district_id":"A1"},
		{"id":42,"home_building_index":1,"home_district_id":"A2"},
		{"id":43,"home_building_index":-1,"home_district_id":""}
	]
	var rehoused_district_counts = district_population_game._get_district_population()
	assert(int(rehoused_district_counts.get("A1", 0)) == 2, "District statistics must include residents rehoused into A1")
	assert(int(rehoused_district_counts.get("A2", 0)) == 0, "A disconnected home must not contribute residents to A2")
	assert(int(district_population_game.get_homeless_count()) == 1, "The remaining resident without connected housing must be counted as homeless")
	var district_housed_total = 0
	for district_count in rehoused_district_counts.values():
		district_housed_total += int(district_count)
	assert(district_housed_total + int(district_population_game.get_homeless_count()) == int(district_population_game.state.population), "District residents plus homeless residents must equal total city population")

	# A stale lower population counter must never delete existing citizen records.
	var population_integrity_game = EngineScript.new()
	population_integrity_game.new_game()
	population_integrity_game.state.population = 1
	population_integrity_game.state.citizens = [
		{"id":701,"wallet":321,"job":"کارمند"},
		{"id":702,"wallet":456,"job":"نانوا"}
	]
	population_integrity_game._sync_population()
	assert(int(population_integrity_game.state.population) == 2, "Population must reconcile upward to preserve existing individual citizens")
	assert(population_integrity_game.state.citizens.size() == 2, "Population reconciliation must not erase a citizen record")
	assert(int(population_integrity_game.state.citizens[0].get("wallet", 0)) == 321)
	assert(int(population_integrity_game.state.citizens[1].get("wallet", 0)) == 456)
	var missing_population_records_game = EngineScript.new()
	missing_population_records_game.new_game()
	missing_population_records_game.state.population = 3
	missing_population_records_game.state.citizens = [{"id":703,"wallet":789}]
	missing_population_records_game._sync_population()
	assert(missing_population_records_game.state.citizens.size() == 3, "Missing citizen records must be restored to match the population counter")
	assert(int(missing_population_records_game.state.citizens[0].get("wallet", 0)) == 789, "Existing citizen data must survive population reconciliation")

	# Housing assignments survive JSON save/load normalization without stale building indices.
	var housing_save_game = EngineScript.new()
	housing_save_game.new_game()
	housing_save_game.state.districts = [{"id":"A1","name":"آزمایش","residential_count":2,"service_count":0,"commercial_count":0}]
	housing_save_game.state.buildings = [
		{"id":"small_house","workers":0,"balance":0,"zone":"district","district_id":"A1","district_name":"آزمایش","plot_index":-1},
		{"id":"small_house","workers":0,"balance":0,"zone":"district","district_id":"A1","district_name":"آزمایش","plot_index":-1}
	]
	housing_save_game.state.population = 3
	housing_save_game.state.citizens = [
		{"id":11,"home_building_index":0,"home_district_id":"A1"},
		{"id":12,"home_building_index":1,"home_district_id":"A1"},
		{"id":13,"home_building_index":1,"home_district_id":"A1"}
	]
	var saved_housing_json = JSON.stringify(housing_save_game.state)
	var restored_housing_game = EngineScript.new()
	restored_housing_game.state = JSON.parse_string(saved_housing_json)
	restored_housing_game._normalize_state()
	restored_housing_game._sync_population()
	CitizenSocietyScript.new().ensure_state(restored_housing_game)
	restored_housing_game._ensure_building_locations()
	restored_housing_game._sync_citizen_housing()
	assert(restored_housing_game.get_homeless_count() == 0, "Loading a valid save must preserve residents' housing assignments")
	assert(int(restored_housing_game.state.citizens[0].get("home_building_index", -1)) == 0)
	assert(int(restored_housing_game.state.citizens[1].get("home_building_index", -1)) >= 0)
	assert(int(restored_housing_game.state.citizens[2].get("home_building_index", -1)) >= 0)
	assert(int(restored_housing_game.state.population) == 3, "Save normalization must not duplicate or remove residents")

	# A housing crisis must never remove a housed resident, even if the homeless resident is employed.
	var protected_housing_game = EngineScript.new()
	protected_housing_game.new_game()
	protected_housing_game.state.districts = [{"id":"A1","name":"آزمایش","residential_count":2,"service_count":0,"commercial_count":0}]
	protected_housing_game.state.district_road_cells = {"A1":[0, 1, 2]}
	protected_housing_game.state.buildings = [
		{"id":"small_house","workers":0,"balance":0,"zone":"district","district_id":"A1","plot_index":-1},
		{"id":"small_house","workers":0,"balance":0,"zone":"district","district_id":"A1","plot_index":8}
	]
	protected_housing_game.state.population = 3
	protected_housing_game._sync_population()
	protected_housing_game._sync_citizen_housing()
	for protected_citizen in protected_housing_game.state.citizens:
		protected_citizen["job"] = "کارمند"
		protected_citizen["job_building_index"] = 4
	# Put the homeless resident first and housed residents last to catch unsafe fallback selection.
	var homeless_record = protected_housing_game.state.citizens[2]
	protected_housing_game.state.citizens = [homeless_record, protected_housing_game.state.citizens[0], protected_housing_game.state.citizens[1]]
	assert(int(protected_housing_game.state.citizens[0].get("home_building_index", -1)) < 0)
	assert(int(protected_housing_game.state.citizens[2].get("home_building_index", -1)) >= 0)
	for grace_day in range(3):
		protected_housing_game._process_homeless_departures([])
	assert(int(protected_housing_game.state.population) == 2)
	assert(int(protected_housing_game.state.citizens[0].get("id", 0)) != int(homeless_record.get("id", 0)))
	for protected_citizen in protected_housing_game.state.citizens:
		assert(int(protected_citizen.get("home_building_index", -1)) >= 0, "Housed citizens must not leave because another resident is homeless")

	# Unhoused residents receive a two-day grace period, then leave gradually.
	var homeless_game = EngineScript.new()
	homeless_game.new_game()
	homeless_game.state.buildings = [{"id":"small_house","workers":0,"balance":0,"zone":"district","district_id":"A1","plot_index":8}]
	homeless_game.state.districts = [{"id":"A1","name":"آزمایش","residential_count":1,"service_count":0,"commercial_count":0}]
	homeless_game.state.district_road_cells = {"A1":[0, 1, 2]}
	homeless_game.state.population = 5
	homeless_game._sync_population()
	# Two unemployed residents are selected before the three active workers.
	for citizen_index in range(3):
		homeless_game.state.citizens[citizen_index]["job"] = "کارمند"
		homeless_game.state.citizens[citizen_index]["job_building_index"] = 7
	assert(homeless_game.get_housing_capacity() == 0)
	assert(homeless_game.get_homeless_count() == 5)
	var homeless_day_one = []
	assert(homeless_game._process_homeless_departures(homeless_day_one) == 0)
	var homeless_day_two = []
	assert(homeless_game._process_homeless_departures(homeless_day_two) == 0)
	var homeless_day_three = []
	assert(homeless_game._process_homeless_departures(homeless_day_three) == 1)
	assert(int(homeless_game.state.population) == 4)
	assert(homeless_game.state.citizens.size() == 4)
	assert(int(homeless_game.state.citizens[0].get("id", 0)) == 1)
	assert(int(homeless_game.state.citizens[1].get("id", 0)) == 2)
	assert(int(homeless_game.state.citizens[2].get("id", 0)) == 3)
	var departed_employed_resident = false
	for remaining_citizen in homeless_game.state.citizens:
		if int(remaining_citizen.get("id", 0)) == 5:
			departed_employed_resident = true
	assert(not departed_employed_resident)
	assert(homeless_game.get_homeless_count() == 4)
	assert(not homeless_day_three.is_empty())
	# Adding connected housing partially rehoused residents and restarts the grace period.
	homeless_game.state.buildings[0]["plot_index"] = -1
	assert(homeless_game.get_housing_capacity() == 2)
	assert(homeless_game.get_homeless_count() == 2)
	var partial_rehousing_report = []
	assert(homeless_game.state.citizens[0].get("homeless_days", -1) == 0)
	assert(homeless_game.state.citizens[1].get("homeless_days", -1) == 0)
	assert(homeless_game.state.citizens[2].get("homeless_days", -1) == 3)
	assert(homeless_game.state.citizens[3].get("homeless_days", -1) == 3)
	assert(homeless_game._process_homeless_departures(partial_rehousing_report) == 1, "Residents who remain homeless must keep their personal elapsed time after partial rehousing")
	assert(homeless_game.get_homeless_count() == 1)
	assert(int(homeless_game.state.get("homeless_days", 0)) == 4)
	# A second connected house accommodates everyone; no new residents are created.
	homeless_game.state.buildings.append({"id":"small_house","workers":0,"balance":0,"zone":"district","district_id":"A1","plot_index":-1})
	var population_before_rehousing = int(homeless_game.state.population)
	assert(homeless_game.get_housing_capacity() == 4)
	assert(homeless_game.get_homeless_count() == 0)
	assert(int(homeless_game.state.get("homeless_days", 0)) == 0, "Restoring enough connected housing must immediately reset the homelessness grace timer")
	assert(int(homeless_game.state.population) == population_before_rehousing)
	assert(int(homeless_game.state.citizens[0].get("home_building_index", -1)) >= 0, "New connected capacity must assign a real home to a previously unhoused citizen")
	var rehoused_report = []
	assert(homeless_game._process_homeless_departures(rehoused_report) == 0)
	assert(int(homeless_game.state.get("homeless_days", 0)) == 0)
	assert(int(homeless_game.state.get("homeless_count_last_check", -1)) == 0)



	# A newly homeless resident must receive their own two-day grace period,
	# even when older homeless residents are already eligible to leave.
	var staggered_homeless_game = EngineScript.new()
	staggered_homeless_game.new_game()
	staggered_homeless_game.state.population = 2
	staggered_homeless_game._sync_population()
	assert(staggered_homeless_game._process_homeless_departures([]) == 0)
	assert(staggered_homeless_game._process_homeless_departures([]) == 0)
	staggered_homeless_game.state.population = 3
	staggered_homeless_game.state.citizens.append({"id":999,"home_building_index":-1,"home_district_id":"","preferred_home_district_id":"","job":""})
	assert(staggered_homeless_game._process_homeless_departures([]) == 1)
	var newest_resident_present = false
	for citizen in staggered_homeless_game.state.citizens:
		if int(citizen.get("id", 0)) == 999:
			newest_resident_present = true
			assert(int(citizen.get("homeless_days", 0)) == 1)
	assert(newest_resident_present, "A newly homeless resident must not leave on the first day while older residents are eligible")
	assert(staggered_homeless_game._process_homeless_departures([]) == 1)
	newest_resident_present = false
	for citizen in staggered_homeless_game.state.citizens:
		if int(citizen.get("id", 0)) == 999:
			newest_resident_present = true
			assert(int(citizen.get("homeless_days", 0)) == 2)
	assert(newest_resident_present, "A newly homeless resident must receive two full days before departure")
	assert(staggered_homeless_game._process_homeless_departures([]) == 1, "The resident may leave after their personal grace period expires")
	assert(staggered_homeless_game.state.citizens.is_empty(), "The resident may leave after their personal grace period expires")

	# District roads occupy real plots; connectivity follows only continuous road segments.
	var road_cells = [
		{"x":1,"y":1},{"x":2,"y":1},{"x":3,"y":1},{"x":4,"y":7}
	]
	var main_road_cells = [{"x":1,"y":1}]
	var connected_roads = CityRoadNetworkScript.get_connected_road_keys(road_cells, main_road_cells)
	assert(connected_roads.has("1:1"))
	assert(connected_roads.has("2:1"))
	assert(connected_roads.has("3:1"))
	assert(not connected_roads.has("4:7"))
	# A neighborhood road is live only when its chain reaches the central avenue.
	var district_roads = [4, 9, 14]
	var district_connected = CityRoadNetworkScript.get_district_connected_road_keys(district_roads, 0)
	assert(district_connected.has("4:0"))
	assert(district_connected.has("4:1"))
	assert(district_connected.has("4:2"))
	var isolated_roads = CityRoadNetworkScript.get_district_connected_road_keys([0, 1, 2], 0)
	assert(isolated_roads.is_empty())
	var connected_house = {"id":"small_house","zone":"district","district_id":"A1","plot_index":8}
	assert(CityRoadNetworkScript.is_building_connected_to_district_roads(connected_house, 0, [4, 9, 14, 19], 1))
	assert(not CityRoadNetworkScript.is_building_connected_to_district_roads(connected_house, 0, [0, 1, 2], 1))
	road_build_game.state.districts = [{"id":"A1","name":"آزمایش","residential_count":0,"service_count":0,"commercial_count":0}]
	road_build_game.state.buildings = [{"id":"farm","workers":0,"balance":0,"zone":"district","district_id":"A1","plot_index":7}]
	road_build_game.state.citizens = [{"job_building_index":0}]
	road_build_game.state.district_road_cells = {"A1":[0, 1, 2]}
	assert(CityConstructionSystemScript._workers_for_building(road_build_game, 0) == 0)
	assert(road_build_game.get_job_capacity() == 0, "Disconnected buildings must not inflate active job capacity")
	road_build_game.state.district_road_cells = {"A1":[4, 9, 14]}
	assert(CityConstructionSystemScript._workers_for_building(road_build_game, 0) == 1)
	assert(road_build_game.get_job_capacity() == int(road_build_game.BUILDINGS.farm.jobs), "Road-connected buildings must restore their available jobs")
	var legacy_house = {"id":"small_house","zone":"district","district_id":"A1","plot_index":-1}
	assert(CityRoadNetworkScript.is_building_connected_to_district_roads(legacy_house, 0, [], 1))
	assert(CityRoadNetworkScript.is_building_connected([{"x":3,"y":2}], connected_roads))
	assert(not CityRoadNetworkScript.is_building_connected([{"x":4,"y":6}], connected_roads))
	var footprints = [[{"x":0,"y":0},{"x":1,"y":0}], [{"x":4,"y":4}]]
	assert(CityRoadNetworkScript.get_used_plot_count(footprints, road_cells) == 7)
	assert(not CityRoadNetworkScript.can_place_road({"x":0,"y":0}, footprints, road_cells))
	assert(not CityRoadNetworkScript.can_place_road({"x":1,"y":1}, footprints, road_cells))
	assert(CityRoadNetworkScript.can_place_road({"x":4,"y":9}, footprints, road_cells))
	assert(not CityRoadNetworkScript.can_place_road({"x":5,"y":4}, footprints, road_cells))
	var full_district_roads = []
	for plot_index in range(50):
		full_district_roads.append({"x":plot_index % 5,"y":int(plot_index / 5)})
	assert(not CityRoadNetworkScript.can_place_road({"x":4,"y":9}, [], full_district_roads))


	# A resident leaving the city must not leave orphaned private businesses,
	# stale civic requests, or employees assigned to a closed company.
	var departed_owner_game = EngineScript.new()
	departed_owner_game.new_game()
	departed_owner_game.state.buildings = [{"id":"office","workers":0,"balance":0,"municipal_owned":true,"rented_to":88,"rent_until_day":20,"rent_per_day":15}]
	departed_owner_game.state.private_businesses = [
		{"id":88,"owner_citizen_id":77,"building_id":"office","rented_municipal":true,"building_index":0},
		{"id":89,"owner_citizen_id":66,"building_id":"bakery","rented_municipal":false}
	]
	departed_owner_game.state.business_requests = [
		{"id":1,"citizen_id":77,"type":"permit"},
		{"id":2,"citizen_id":66,"type":"permit"},
		{"id":3,"citizen_id":66,"business_id":88,"type":"public_project"}
	]
	departed_owner_game.state.citizens = [
		{"id":66,"private_job_id":88},
		{"id":77,"private_business_id":88}
	]
	var departure_cleanup_report = []
	CityPopulationSystemScript._cleanup_departed_citizen_economy(departed_owner_game, 77, departure_cleanup_report)
	assert(departed_owner_game.state.private_businesses.size() == 1, "A departed owner’s business must close without affecting other owners")
	assert(int(departed_owner_game.state.private_businesses[0].get("id", 0)) == 89)
	assert(int(departed_owner_game.state.buildings[0].get("rented_to", -1)) == 0, "A closed municipal rental must be released")
	assert(int(departed_owner_game.state.buildings[0].get("rent_until_day", -1)) == 0)
	assert(departed_owner_game.state.business_requests.size() == 1, "Requests tied to the departed citizen or closed business must be removed")
	assert(int(departed_owner_game.state.business_requests[0].get("citizen_id", 0)) == 66)
	assert(int(departed_owner_game.state.citizens[0].get("private_job_id", 0)) == 0, "Employees must be released when their employer closes")
	assert(departed_owner_game.state.citizens[1].get("private_business_id", 0) == 88, "Cleanup must not mutate unrelated citizens")

	# Household hardship accumulates gradually, while financially stable residents recover.
	var household_welfare_game = EngineScript.new()
	household_welfare_game.new_game()
	household_welfare_game.state.population = 2
	household_welfare_game.state.citizens = [
		{"id":801,"wallet":10,"savings":0,"wage_arrears":0,"financial_strain_days":5,"poverty_days":0},
		{"id":802,"wallet":200,"savings":100,"wage_arrears":0,"financial_strain_days":4,"poverty_days":0}
	]
	var household_welfare_report = []
	var household_welfare = CitizenSocietyScript.new()._process_household_welfare(household_welfare_game, household_welfare_report)
	assert(int(household_welfare_game.state.citizens[0].get("poverty_days", 0)) == 1, "A household with almost no cash and prolonged strain must enter tracked poverty")
	assert(int(household_welfare_game.state.citizens[1].get("financial_strain_days", -1)) == 2, "A household with sufficient cash must gradually recover from financial strain")
	assert(int(household_welfare.get("households_in_poverty", 0)) == 1)
	assert(int(household_welfare.get("households_in_strain", 0)) == 1)

	# Daily household costs charge housing upkeep and available basic utilities,
	# while food remains charged only by the existing citizen market.
	var living_cost_game = EngineScript.new()
	living_cost_game.new_game()
	living_cost_game.state.population = 2
	living_cost_game.state.buildings = [
		{"id":"small_house","workers":0,"balance":0},
		{"id":"high_apartment","workers":0,"balance":0}
	]
	living_cost_game.state.needs = {"food":70,"water":70,"power":70,"health":70,"sanitation":70}
	living_cost_game.state.citizens = [
		{"id":811,"wallet":10,"savings":0,"home_building_index":0,"living_cost_arrears":0},
		{"id":812,"wallet":100,"savings":0,"home_building_index":1,"living_cost_arrears":0}
	]
	var living_cost_report = []
	var living_cost_summary = CitizenSocietyScript.new()._process_household_living_costs(living_cost_game, living_cost_report)
	assert(int(living_cost_summary.get("housing_and_utility_due", 0)) == 11, "Two residents must pay tiered housing upkeep plus three basic utility charges each")
	assert(int(living_cost_summary.get("paid", 0)) == 11)
	assert(int(living_cost_game.state.citizens[0].get("living_cost_arrears", 0)) == 0)
	assert(int(living_cost_game.state.citizens[1].get("wallet", 0)) == 93, "Household expenses must be deducted from cash without touching city treasury")
	living_cost_game.state.citizens[0]["wallet"] = 0
	living_cost_game.state.citizens[0]["savings"] = 0
	living_cost_summary = CitizenSocietyScript.new()._process_household_living_costs(living_cost_game, living_cost_report)
	assert(int(living_cost_game.state.citizens[0].get("living_cost_arrears", 0)) == 4, "Unpaid living costs must persist as household arrears")
	living_cost_game.state.needs["water"] = 0
	living_cost_game.state.needs["power"] = 0
	living_cost_game.state.needs["sanitation"] = 0
	living_cost_summary = CitizenSocietyScript.new()._process_household_living_costs(living_cost_game, living_cost_report)
	assert(int(living_cost_summary.get("housing_and_utility_due", 0)) == 5, "Unavailable utilities must not be billed")
	var household_health_before = int(living_cost_game.state.citizens[0].get("household_health", 70))
	living_cost_game.state.needs["health"] = 0
	var welfare_report = []
	CitizenSocietyScript.new()._process_household_welfare(living_cost_game, welfare_report)
	assert(int(living_cost_game.state.citizens[0].get("household_health", 70)) == max(0, household_health_before - 2), "Poor health-service access must gradually reduce household health")
	assert(int(living_cost_game.state.citizens[0].get("household_wellbeing", 100)) < 100, "Household wellbeing must reflect housing, services, and financial stress")
	living_cost_game.state.household_economy = {"average_household_wellbeing":90,"average_household_health":80}
	living_cost_game.state.satisfaction = 50
	assert(CityEconomySystemScript._apply_household_wellbeing_satisfaction(living_cost_game, []) == 1, "Strong household wellbeing must modestly improve city satisfaction")
	assert(int(living_cost_game.state.satisfaction) == 51)
	living_cost_game.state.household_economy = {"average_household_wellbeing":20,"average_household_health":20}
	assert(CityEconomySystemScript._apply_household_wellbeing_satisfaction(living_cost_game, []) == -1, "Severe household hardship must modestly reduce city satisfaction")
	assert(int(living_cost_game.state.satisfaction) == 50)

	# Poverty migration requires seven days of severe hardship and is capped at 2% daily.
	var poverty_migration_game = EngineScript.new()
	poverty_migration_game.new_game()
	poverty_migration_game.state.population = 101
	poverty_migration_game.state.citizens = []
	for poverty_citizen_id in range(1, 101):
		poverty_migration_game.state.citizens.append({
			"id":poverty_citizen_id,
			"wallet":0,
			"savings":0,
			"poverty_days":7,
			"household_cash_last_check":0,
			"job":"",
			"job_building_index":-1
		})
	poverty_migration_game.state.citizens.append({
		"id":101,
		"wallet":500,
		"savings":100,
		"poverty_days":20,
		"household_cash_last_check":600,
		"job":"",
		"job_building_index":-1
	})
	var poverty_migration_report = []
	var poverty_departures = CityPopulationSystemScript.process_poverty_departures(poverty_migration_game, poverty_migration_report)
	assert(poverty_departures == 3, "Poverty migration must be gradual and capped at 2% of city population per day")
	assert(int(poverty_migration_game.state.population) == 98)
	var recovered_household_present = false
	for poverty_remaining_citizen in poverty_migration_game.state.citizens:
		if int(poverty_remaining_citizen.get("id", 0)) == 101:
			recovered_household_present = true
	assert(recovered_household_present, "A household that has recovered financially must not migrate because of stale poverty history")
	assert(not poverty_migration_report.is_empty())


	# Thirty-day household balance simulation: stable and low-income residents
	# remain housed, while a household starting in acute hardship leaves only
	# after sustained poverty rather than a short cash-flow shock.
	var thirty_day_game = EngineScript.new()
	thirty_day_game.new_game()
	thirty_day_game.state.population = 3
	thirty_day_game.state.buildings = [{"id":"small_house","workers":0,"balance":0}]
	thirty_day_game.state.needs = {"food":70,"water":70,"power":70,"health":70,"sanitation":70}
	thirty_day_game.state.citizens = [
		{"id":901,"wallet":250,"savings":0,"home_building_index":0,"civic_profile_initialized":true,"job":"","wage_arrears":0},
		{"id":902,"wallet":250,"savings":0,"home_building_index":0,"civic_profile_initialized":true,"job":"","wage_arrears":0},
		{"id":903,"wallet":20,"savings":0,"home_building_index":0,"civic_profile_initialized":true,"job":"","wage_arrears":0}
	]
	var thirty_day_departures = 0
	for simulated_day in range(30):
		for citizen_index in range(thirty_day_game.state.citizens.size()):
			var simulated_citizen = thirty_day_game.state.citizens[citizen_index]
			var daily_income = 8 if int(simulated_citizen.id) == 901 else (2 if int(simulated_citizen.id) == 902 else 0)
			simulated_citizen.wallet = int(simulated_citizen.get("wallet", 0)) + daily_income
			thirty_day_game.state.citizens[citizen_index] = simulated_citizen
		CitizenSocietyScript.new()._process_household_living_costs(thirty_day_game, [])
		CitizenSocietyScript.new()._process_household_welfare(thirty_day_game, [])
		thirty_day_departures += CityPopulationSystemScript.process_poverty_departures(thirty_day_game, [])
	assert(thirty_day_departures == 1, "Only the household in sustained severe poverty should migrate during the 30-day balance simulation")
	assert(int(thirty_day_game.state.population) == 2, "A 30-day economic simulation must preserve stable and low-income residents")
	for thirty_day_citizen in thirty_day_game.state.citizens:
		if int(thirty_day_citizen.get("id", 0)) == 901:
			assert(int(thirty_day_citizen.wallet) == 370, "Stable household income must exceed its daily living costs")
		if int(thirty_day_citizen.get("id", 0)) == 902:
			assert(int(thirty_day_citizen.wallet) == 190, "Low-income residents should gradually use reserves without being pushed into immediate migration")

	print("Mini ZekaCity logic smoke tests passed.")
	quit()

static func _total_lifetime_xp(game):
	var total = int(game.state.get("xp", 0))
	for level in range(1, int(game.state.get("level", 1))):
		total += max(100, level * 100)
	return total
