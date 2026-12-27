extends SceneTree

const MainScene = preload("res://Main.tscn")
const MainScript = preload("res://scripts/Main.gd")
const EngineScript = preload("res://scripts/GameEngine.gd")
const CitizensPageScript = preload("res://scripts/CitizensPage.gd")

func _initialize():
	# SceneTree._init runs before the root viewport is ready. Defer UI setup
	# until the tree is initialized so layout and viewport APIs are valid.
	call_deferred("_run_tests")

func _run_tests():
	# Make the headless test viewport deterministic and match a portrait phone.
	get_root().size = Vector2i(720, 1280)
	await process_frame
	var home_validation_state = {"buildings":[{"id":"small_house"}]}
	assert(CitizensPageScript._has_valid_home(home_validation_state, {"home_building_index":0}), "A resident with an existing home index must be treated as housed")
	assert(not CitizensPageScript._has_valid_home(home_validation_state, {"home_building_index":-1}), "A resident without a home must be treated as homeless")
	assert(not CitizensPageScript._has_valid_home(home_validation_state, {"home_building_index":4}), "A stale home index must not hide a homeless resident")
	var main = MainScene.instantiate()
	get_root().add_child(main)
	await process_frame
	assert(main.startup_loading_layer != null and is_instance_valid(main.startup_loading_layer), "Full-screen loading screen was not shown on launch")
	print("UI TEST: waiting for automatic startup loading")
	# Main._ready() intentionally awaits several loading milestones before it
	# builds the playable UI. Wait for the real UI instead of assuming one frame.
	var startup_wait_frames = 0
	while main.header_label == null and startup_wait_frames < 240:
		await process_frame
		startup_wait_frames += 1
	assert(main.header_label != null, "Main UI did not finish startup within 240 frames")
	print("UI TEST: startup UI ready after %d frames" % startup_wait_frames)
	if main.city_name_input != null and is_instance_valid(main.city_name_input):
		main._choose_random_city_name()
		assert(not main.city_name_input.text.strip_edges().is_empty())
		assert(main.city_name_overlay != null and is_instance_valid(main.city_name_overlay))
	var text_server = TextServerManager.get_primary_interface()
	assert(text_server != null)
	assert(text_server.has_feature(TextServer.FEATURE_SHAPING))
	# Bidi capability can be unavailable in headless CI builds; verify the
	# actual UI direction below instead of treating this optional feature as a blocker.
	assert(main.is_layout_rtl())
	assert(main.header_label.is_layout_rtl())
	assert(main.header_label.autowrap_mode == TextServer.AUTOWRAP_WORD_SMART)
	await process_frame
	var main_layout = main.get_node("MainLayout")
	var navigation_grid = main_layout.get_node("MainNavigationGrid")
	assert(navigation_grid.get_combined_minimum_size().x <= main_layout.size.x + 1.0)
	assert(main.ui_font is Font)
	# The three primary sections are ordered Map -> My City -> Society.
	# A horizontal swipe may move only one adjacent section at a time.
	assert(MainScript._get_horizontal_swipe_target("map", -120.0) == "home", "Swiping left from Map must open My City")
	assert(MainScript._get_horizontal_swipe_target("home", -120.0) == "society", "Swiping left from My City must open Society")
	assert(MainScript._get_horizontal_swipe_target("society", 120.0) == "home", "Swiping right from Society must return to My City")
	assert(MainScript._get_horizontal_swipe_target("home", 120.0) == "map", "Swiping right from My City must open Map")
	assert(MainScript._get_horizontal_swipe_target("map", 120.0) == "", "Map must not swipe directly to Society")
	assert(MainScript._get_horizontal_swipe_target("society", -120.0) == "", "Society must not swipe directly to Map")
	assert(MainScript._get_horizontal_swipe_target("home", 90.0) == "", "A swipe at the threshold must not change sections")
	main.game = EngineScript.new()
	main.game.new_game()
	main.show_page("society")
	assert(main.current_page == "society", "Society must be available without requiring individual citizen views")
	assert(main.content.find_child("SocietyPageTitle", true, false) is Label, "Society page title is missing")
	assert(main.content.find_child("SocietyAggregateOnlyNotice", true, false) is Label, "Society must explain that it displays aggregate data only")
	assert(main.content.find_child("SocietyRecruitmentMode", true, false) is Button, "Society recruitment management control is missing")
	assert(main.content.find_child("SocietyPrivateRequestMode", true, false) is Button, "Society private-economy management control is missing")
	var society_tax_button = main.content.find_child("SocietyBusinessTaxIncrease", true, false)
	assert(society_tax_button is Button, "Society business-tax management control is missing")
	assert((society_tax_button as Button).disabled, "Private-economy policy controls must remain locked until the municipal hall is built")
	main.game.state["private_request_mode"] = "manual"
	main.game.state["business_requests"] = [{"id":777,"citizen_id":1234,"type":"permit","day":3,"amount":250,"title":"مجوز آزمایشی"}]
	main.show_page("society")
	assert(main.content.find_child("SocietyRequestApprove_777", true, false) is Button, "Manual private-economy requests must be reviewable from Society")
	assert(main.content.find_child("SocietyRequestReject_777", true, false) is Button, "Manual private-economy requests must be rejectable from Society")
	main.game.state["private_request_mode"] = "auto"
	main.game.state["business_requests"] = []
	main.show_page("citizens")
	assert(main.current_page == "society", "Legacy Citizens destination must redirect to aggregate Society")
	main.show_page("private_economy")
	assert(main.current_page == "society", "Legacy Private Economy destination must redirect to aggregate Society")
	main.show_page("home")
	# Municipal reputation details must have explicit, reliable close controls
	# on mobile instead of relying on a native AcceptDialog window.
	main.show_reputation_details()
	var reputation_dialog = main.find_child("MunicipalReputationBreakdown", true, false)
	assert(reputation_dialog is CanvasLayer, "Municipal reputation details did not open as an in-game modal")
	assert(reputation_dialog.find_child("MunicipalReputationCloseButton", true, false) is Button, "Municipal reputation modal is missing its header close button")
	assert(reputation_dialog.find_child("MunicipalReputationFooterCloseButton", true, false) is Button, "Municipal reputation modal is missing its footer close button")
	reputation_dialog.find_child("MunicipalReputationCloseButton", true, false).emit_signal("pressed")
	await process_frame
	assert(main.find_child("MunicipalReputationBreakdown", true, false) == null, "Municipal reputation modal did not close from its X button")
	main.show_reputation_details()
	main.find_child("MunicipalReputationFooterCloseButton", true, false).emit_signal("pressed")
	await process_frame
	assert(main.find_child("MunicipalReputationBreakdown", true, false) == null, "Municipal reputation modal did not close from its footer button")
	# Android background/foreground lifecycle must persist the game clock and
	# run the offline catch-up path once when the app returns.
	main.clock_cycle_seconds = 123.8
	main._notification(main.NOTIFICATION_APPLICATION_PAUSED)
	assert(main.application_resume_pending, "Backgrounding should arm one resume catch-up")
	assert(int(main.game.state.get("clock_cycle_seconds", -1)) == 123, "Background save must persist the current game clock")
	assert(int(main.game.state.get("clock_last_unix", 0)) > 0, "Background save must persist the real-time checkpoint")
	main._notification(main.NOTIFICATION_APPLICATION_RESUMED)
	await process_frame
	assert(main.application_resume_in_progress, "Returning to foreground should start offline catch-up")
	var resume_wait_frames = 0
	while main.application_resume_in_progress and resume_wait_frames < 30:
		await process_frame
		resume_wait_frames += 1
	assert(not main.application_resume_pending and not main.application_resume_in_progress, "Foreground resume catch-up should finish exactly once")
	# Exercise responsive layouts at narrow-phone, reference portrait, and landscape sizes.
	get_root().size = Vector2i(360, 800)
	await process_frame
	main._apply_responsive_layout()
	await process_frame
	assert(navigation_grid.columns == 2, "Narrow portrait navigation must stay in two columns")
	assert(not main.menu_button.get_global_rect().intersects(main.day_night_hud.get_global_rect()), "Menu overlaps the clock on a narrow phone")
	assert(main.help_button == null, "Help shortcut must be available only from the settings menu")
	assert(main.report_button == null, "Duplicate top report shortcut must be removed")
	var top_shortcuts = [main.menu_button, main.ranking_button]
	for i in range(top_shortcuts.size()):
		for j in range(i + 1, top_shortcuts.size()):
			print("UI TEST: shortcut %s rect=%s; %s rect=%s" % [top_shortcuts[i].name, str(top_shortcuts[i].get_global_rect()), top_shortcuts[j].name, str(top_shortcuts[j].get_global_rect())])
			assert(not top_shortcuts[i].get_global_rect().intersects(top_shortcuts[j].get_global_rect()), "Top shortcuts overlap on a narrow phone")
		assert(not top_shortcuts[i].get_global_rect().intersects(main.day_night_hud.get_global_rect()), "A top shortcut overlaps the clock on a narrow phone")
	assert(not main.construction_capacity_button.get_global_rect().intersects(main.day_night_hud.get_global_rect()), "Construction shortcut overlaps the clock")
	assert(not main.construction_capacity_button.get_global_rect().intersects(main.currency_hud.get_global_rect()), "Construction shortcut overlaps the currency HUD")
	assert(main.report_button == null, "Report shortcut should not be displayed above the game")
	main.ranking_button.emit_signal("pressed")
	assert(main.current_page == "ranking", "Top ranking shortcut does not open rankings")
	main.show_page("home")
	main.show_page("map")
	assert(main.current_page == "map" and main.page_navigation_history.back() == "home", "Page navigation must remember the previous page")
	main.last_device_back_ticks = 0
	main.device_back_window_start_ticks = Time.get_ticks_msec()
	main.device_back_press_count = 0
	main._handle_device_back()
	assert(main.current_page == "map" and not main.exit_overlay.visible, "Back on a subpage must not also open the exit menu")
	for back_index in range(4):
		main.last_device_back_ticks = Time.get_ticks_msec() - 300
		main._handle_device_back()
	assert(main.current_page == "home" and not main.exit_overlay.visible, "Five consecutive Back presses on a subpage must return to My City only")
	main.show_page("map")
	main.device_back_press_count = 0
	main.device_back_window_start_ticks = Time.get_ticks_msec()
	main.last_device_back_ticks = 0
	main._handle_device_back()
	main._cancel_exit_game()
	main.show_page("home")
	main.last_device_back_ticks = 0
	main._handle_device_back()
	assert(main.exit_overlay.visible, "Back on My City must open the exit menu immediately")
	main._cancel_exit_game()
	var home_report_action = main.content.find_child("HomeAction_report", true, false)
	var home_municipality_action = main.content.find_child("HomeAction_municipality", true, false)
	var home_private_economy_action = main.content.find_child("HomeAction_society", true, false)
	assert(home_report_action is Button, "Reports and problems action must be available from My City")
	assert(home_municipality_action is Button, "Municipality and city services action must be available from My City")
	assert(home_private_economy_action is Button, "Society and private economy action must be available from My City")
	for action_name in ["toggle_home_city_details"]:
		var home_action = main.content.find_child("HomeAction_" + action_name, true, false)
		assert(home_action is Button, "My City management action %s must use a matching action card" % action_name)
		assert(home_action.custom_minimum_size.y == 82, "My City action cards must share the same height")
	home_report_action.emit_signal("pressed")
	assert(main.current_page == "report", "My City reports action must open the report page")
	main.show_page("home")
	assert(navigation_grid.get_combined_minimum_size().x <= main_layout.size.x + 1.0, "Narrow navigation exceeds the safe content width")
	for nav_button in main.navigation_buttons:
		assert(nav_button.alignment == HORIZONTAL_ALIGNMENT_CENTER, "Navigation button text is not centered")
		assert(nav_button.autowrap_mode == TextServer.AUTOWRAP_WORD_SMART, "Navigation button text does not wrap")
	var construction_dock_button = main.bottom_navigation_buttons.get("development")
	assert(construction_dock_button is Button, "Construction bottom navigation button is missing")
	var construction_caption = construction_dock_button.find_child("BottomNavCaption", true, false)
	assert(construction_caption is Label and construction_caption.text == "ساخت و ساز", "Construction bottom navigation caption changed unexpectedly")
	var shared_bottom_font_size = main.bottom_navigation_buttons.home.find_child("BottomNavCaption", true, false).get_theme_font_size("font_size")
	for bottom_id in ["development", "missions", "home", "commerce", "bank"]:
		var bottom_button = main.bottom_navigation_buttons.get(bottom_id)
		assert(bottom_button is Button, "Bottom navigation button %s is missing" % bottom_id)
		var bottom_icon = bottom_button.find_child("BottomNavIcon", true, false)
		var bottom_caption = bottom_button.find_child("BottomNavCaption", true, false)
		assert(bottom_icon is Label and bottom_icon.get_theme_font_size("font_size") >= 30, "Bottom navigation icons must be large and above captions")
		assert(bottom_caption is Label and bottom_caption.autowrap_mode == TextServer.AUTOWRAP_OFF, "Bottom navigation captions must stay on one line")
		assert(bottom_caption.get_theme_font_size("font_size") == shared_bottom_font_size, "All five bottom navigation captions must use the same font size")
		assert(bottom_button.text.is_empty(), "Bottom navigation must use the stacked icon/caption layout")
	assert(not main.bottom_navigation_buttons.home.find_child("BottomNavCaption", true, false).text.contains("راست: نقشه"), "Swipe instructions must not be inside the My City button")
	assert(main.bottom_navigation_bar.find_child("HomeGestureHint", true, false) is Label, "Swipe instructions must appear separately from the My City button")
	main._open_daily_reward_calendar()
	await process_frame
	var reward_center = main.daily_reward_layer.get_child(0).get_child(0)
	var reward_card = reward_center.get_child(0)
	var reward_layout = reward_card.get_child(0)
	var reward_scroll = reward_layout.get_child(4)
	var reward_grid = reward_scroll.get_child(0)
	assert(reward_grid.columns == 2, "Daily reward tiles must use two columns on a narrow phone")
	assert(reward_card.get_global_rect().position.x >= reward_center.get_global_rect().position.x - 1.0, "Daily reward card exceeds left safe bound")
	assert(reward_card.get_global_rect().end.x <= reward_center.get_global_rect().end.x + 1.0, "Daily reward card exceeds right safe bound")
	main._close_daily_reward_calendar()
	get_root().size = Vector2i(1280, 720)
	await process_frame
	main._apply_responsive_layout()
	await process_frame
	assert(navigation_grid.columns == 3, "Landscape navigation must use three columns")
	assert(main.help_button == null, "Help shortcut must remain hidden in landscape")
	get_root().size = Vector2i(720, 1280)
	await process_frame
	main._apply_responsive_layout()
	await process_frame
	# Settings menu must fully cover the city and keep restart confirmation inside the modal.
	assert(main.menu_overlay.color.a >= 0.70 and main.menu_overlay.color.a < 1.0, "Settings menu backdrop must dim the city while preserving its translucent glass style")
	main._toggle_game_menu()
	assert(main.menu_overlay.visible and main.menu_panel.visible, "Settings menu did not open")
	var menu_close = main.menu_overlay.find_child("MenuCloseButton", true, false)
	assert(menu_close is Button and menu_close.text == "✕", "Settings menu header X button is missing")
	assert(main.menu_panel.find_child("MenuAction__close_game_menu", true, false) == null, "Redundant bottom close-menu action still exists")
	var restart_action = main.menu_panel.find_child("MenuAction_confirm_restart_from_menu", true, false)
	assert(restart_action is Button, "Restart city action is missing")
	var restart_center = main.menu_overlay.find_child("RestartConfirmationCenter", true, false)
	assert(restart_center is CenterContainer, "Restart confirmation must use its own centered modal layer")
	assert(restart_confirm_panel_is_valid(main.restart_confirm_panel, restart_center), "Restart confirmation card must belong to its centered modal layer")
	restart_action.emit_signal("pressed")
	await process_frame
	assert(main.menu_overlay.visible, "Restart confirmation unexpectedly closed the settings menu")
	assert(restart_center.visible and main.restart_confirm_panel.visible, "Restart confirmation did not appear")
	main._cancel_restart()
	assert(not restart_center.visible, "Cancel did not hide restart confirmation modal")
	var help_action = main.menu_panel.find_child("MenuAction_open_help", true, false)
	assert(help_action is Button, "Help action is missing from settings menu")
	help_action.emit_signal("pressed")
	await process_frame
	assert(main.help_overlay.visible, "Help action did not open the help overlay")
	assert(not main.menu_overlay.visible, "Settings menu remained visible behind help")
	main._close_help()
	await process_frame
	assert(not main.help_overlay.visible, "Closing help did not hide its overlay")
	assert(main._get_geographic_rank_name(1) == "آبادی کوچک")
	assert(main._get_geographic_rank_name(3) == "آبادی کوچک")
	assert(main._get_geographic_rank_name(4) == "آبادی")
	assert(main._get_geographic_rank_name(6) == "آبادی")
	assert(main._get_geographic_rank_name(7) == "آبادی بزرگ")
	assert(main._get_geographic_rank_name(9) == "آبادی بزرگ")
	assert(main._get_geographic_rank_name(10) == "روستای کوچک")
	for page in ["home","map","society","buildings","citizens","bank","municipality","private_economy","commerce","transport","imports","storage","report","missions","progress","ranking","settings","audio","help"]:
		print("UI TEST: opening page %s" % page)
		main.show_page(page)
		if page == "ranking":
			assert(main.content.get_child_count() >= 12)
			assert(main.game.get_rival_standings().size() == 10)
		if page == "settings":
			assert(main.content.get_child_count() > 0)
		if page == "audio":
			assert(main.content.get_child_count() >= 18)
		if page == "help":
			# The default quick guide is intentionally compact; verify it, then
			# switch to the full guide before checking the larger section count.
			assert(main.content.get_child_count() >= 10, "Quick help guide is missing its core steps")
			main._toggle_help_mode()
			assert(main.content.get_child_count() > 30, "Full help guide is missing detailed sections")
		print("UI TEST: page %s ready (%d controls)" % [page, main.content.get_child_count()])
	# Transport construction is available from the standard construction groups.
	main.select_building_group("حمل‌ونقل")
	assert(main.current_page == "buildings")
	assert(main.content.find_child("BuildingOption_bus_station", true, false) != null)
	assert(main.content.find_child("BuildingOption_taxi_station", true, false) != null)
	# Repeated taps must not clear the selected group and fall back to all buildings.
	main.select_building_group("حمل‌ونقل")
	assert(main.selected_building_group == "حمل‌ونقل")
	assert(main.content.find_child("BuildingOption_bus_station", true, false) != null)
	# Switching groups must show the newly requested group, not retain transport.
	main.select_building_group("مسکونی")
	assert(main.selected_building_group == "مسکونی")
	assert(main.content.find_child("BuildingOption_small_house", true, false) != null)
	# The transport tutorial must open the exact transport depot construction card.
	main.go_to_mission_target("transport_tutorial")
	assert(main.current_page == "buildings")
	assert(main.selected_building_group == "حمل‌ونقل")
	assert(main.mission_target_building_id == "transport_depot")
	assert(main.content.find_child("MissionTargetBuilding", true, false) != null)
	# The warehouse mission must open construction and highlight the exact medium warehouse card.
	main.go_to_mission_target("main_storage")
	assert(main.current_page == "buildings")
	assert(main.selected_building_group == "انبارها")
	assert(main.mission_target_building_id == "medium_warehouse")
	assert(main.content.find_child("MissionTargetBuilding", true, false) != null)
	main.go_to_mission_target("build_house_tutorial")
	assert(main.current_page == "buildings" and main.selected_building_group == "مسکونی")
	assert(main.mission_target_building_id == "small_house")
	assert(main.content.find_child("MissionTargetBuilding", true, false) != null)
	main.go_to_mission_target("main_storage")
	assert(main.current_page == "buildings" and main.selected_building_group == "انبارها")
	main.go_to_mission_target("side_positive_cashflow")
	assert(main.current_page == "report")
	assert(main.report_filter_category == "finance", "Cashflow mission should open the financial report filter")
	assert(main.mission_target_building_id == "", "Non-construction missions must clear stale building targets")
	assert(main.content.find_child("MissionTargetBuilding", true, false) == null)
	# Mission shortcuts must clear stale construction filters.
	main.select_building_group("حمل‌ونقل")
	main.go_to_mission_target("daily_build")
	assert(main.current_page == "buildings" and main.selected_building_group == "")
	assert(main.content.find_child("BuildingOption_bus_station", true, false) != null)
	# A recommended transport facility must route to the transport category.
	main._open_recommended_construction("bus_station")
	assert(main.selected_building_group == "حمل‌ونقل")
	assert(main.content.find_child("MissionTargetBuilding", true, false) != null)
	main.select_building_group("حمل‌ونقل")
	main.start_road_placement()
	assert(main.current_page == "map")
	assert(main.road_placement_mode)
	main.cancel_road_placement()
	assert(not main.road_placement_mode)
	main.show_page("report")
	assert(main.content.find_child("ReportFilter_finance", true, false) is Button, "Report finance filter is missing")
	main._set_report_filter("finance")
	assert(main.report_filter_category == "finance", "Report category filter did not update")
	main._set_report_filter("all")
	main.show_page("map")
	# Search from the scene root so nested page layout wrappers are included.
	var map_canvas = main.find_child("CityMapCanvas", true, false)
	assert(map_canvas is PanelContainer, "City map canvas is missing from the active scene")
	assert(map_canvas.find_child("CityRoadVertical", true, false) is PanelContainer, "Vertical city road is missing")
	if main.game.get_districts_overview().get("districts", []).size() > 2:
		assert(map_canvas.find_child("CityRoadHorizontal", true, false) is PanelContainer, "Horizontal city road is missing")
		assert(map_canvas.find_child("RoadCrosswalkHorizontal", true, false) is VBoxContainer, "Horizontal road crosswalk is missing")
	assert(map_canvas.find_child("RoadCrosswalkVertical", true, false) is HBoxContainer, "Vertical road crosswalk is missing")
	assert(map_canvas.find_child("RoadTrafficLaneVertical", true, false) is Control, "Vertical animated traffic lane is missing")
	assert(map_canvas.find_child("RoadTrafficLaneVertical", true, false).is_processing(), "Vertical traffic lane is not animating")
	var map_overview = main.game.get_districts_overview()
	var map_districts = map_overview.get("districts", [])
	if map_districts.size() > 2:
		assert(map_canvas.find_child("RoadTrafficLaneHorizontal", true, false) is Control, "Horizontal animated traffic lane is missing")
		assert(map_canvas.find_child("RoadTrafficLaneHorizontal", true, false).is_processing(), "Horizontal traffic lane is not animating")
	assert(map_canvas.find_child("CityStreetFurniture", true, false) is PanelContainer, "Street furniture and green elements are missing")
	if not map_districts.is_empty():
		var first_district_id = str(map_districts[0].get("id", ""))
		assert(map_canvas.find_child("DistrictTile_" + first_district_id, true, false) is PanelContainer, "Generated district tile is missing from the city map")
		var parcel_grid = map_canvas.find_child("BuildingPointGrid_" + first_district_id, true, false)
		assert(parcel_grid is GridContainer and parcel_grid.columns == 5 and parcel_grid.get_child_count() == 50, "Each neighborhood must render exactly 50 parcels in a 5x10 grid")
		var locked_parcels = 0
		for parcel in parcel_grid.get_children():
			# The next purchasable parcel is still locked until payment, but its
			# distinct name exposes the purchase action to the UI smoke test.
			if parcel.name.begins_with("LockedParcel_") or parcel.name.begins_with("BuyNextParcel_"):
				locked_parcels += 1
		assert(locked_parcels == 40, "Only the 10 initially owned land parcels should be unlocked")
		assert(map_canvas.find_child("BuyNextParcel_" + first_district_id, true, false) is Button, "The next locked parcel must offer a land purchase action")
		assert(map_canvas.find_child("BuildOnVacantPlot_" + first_district_id, true, false) is Button, "Vacant parcel must open construction")
		main.select_map_district(first_district_id)
		assert(main.content.find_child("SelectedDistrictDetails", true, false) is PanelContainer, "Selecting a map district must show its details")
		map_canvas = main.find_child("CityMapCanvas", true, false)
		var building_dot = map_canvas.find_child("BuildingDot_building_0", true, false)
		assert(building_dot is Button, "Individual building point is missing from the city map")
		building_dot.emit_signal("pressed")
		assert(main.content.find_child("SelectedMapBuildingDetails", true, false) is PanelContainer, "Tapping a building point must show its details")
		assert(main.selected_map_building_data.get("building_id", "") == "small_house", "Building point selected the wrong building")
	main.show_page("home")
	main.home_city_details_expanded = true
	main.show_page("home")
	assert(main.content.get_child_count() > 0)
	var overview_panel = main.content.find_child("HomeOverviewPanel", true, false)
	assert(overview_panel is PanelContainer, "Home page city overview panel is missing")
	var overview_grid = overview_panel.find_child("CityOverviewGrid", true, false)
	assert(overview_grid is GridContainer and overview_grid.get_child_count() == 10, "Home overview must show five metrics, four action cards, and the weekly event card")
	# Expanded My City panels must automatically scroll into view after their action cards are tapped.
	main.home_city_details_expanded = false
	main.toggle_home_city_details()
	await process_frame
	await process_frame
	var city_services_panel = main.content.find_child("HomeCityServicesPanel", true, false)
	assert(city_services_panel is PanelContainer, "My City services card did not open its details panel")
	assert(city_services_panel.get_global_rect().position.y < main.game_scroll_container.get_global_rect().end.y, "My City services details did not scroll into view")
	main.show_page("home")

	main.game.state["constructions"] = [{"id":"small_house","finish_at":int(Time.get_unix_time_from_system()) + 125,"district_name":"محله آزمایشی"}]
	# Keep the regression assertion focused on the normal building option, not the tutorial-highlighted rename.
	main.mission_target_building_id = ""
	main.show_page("home")
	assert(main.content.find_child("HomeConstructionPanel", true, false) == null, "Active construction panel must be removed from My City")
	main.select_building_group("مسکونی")
	main.select_building_category("خانه‌ها")
	assert(main.content.find_child("HomeConstructionPanel", true, false) == null, "Active construction panel must not appear on the buildings page")
	assert(main.content.find_child("BuildingOption_small_house", true, false) is Button, "Building option must remain visible while the same building is under construction")
	main._open_construction_details()
	assert(main.construction_details_layer.find_child("ConstructionProject_0", true, false) is PanelContainer, "Worker shortcut must list active construction projects")
	assert(main.construction_details_layer.find_child("ConstructionSpeedUpButton_0", true, false) is Button, "Worker shortcut must offer Zeka Coin instant completion")
	main._close_construction_details()
	main.game.state["constructions"] = []
	main.show_page("home")
	var service_panel_found = false
	for child in main.content.get_children():
		if child is PanelContainer:
			service_panel_found = true
			break
	assert(service_panel_found)
	main.game.state["pending_offline_days"] = 2
	main.game.state["pending_offline_income"] = 350
	main.game.state["pending_offline_summary_ready"] = true
	print("UI TEST: opening offline summary")
	main._show_offline_summary()
	assert(main.offline_summary_popup is Control)
	assert(main.offline_summary_popup.name == "WelcomeBackOverlay")
	var original_welcome_popup = main.offline_summary_popup
	main.game.state["pending_offline_summary_ready"] = true
	main._show_offline_summary()
	assert(main.offline_summary_popup == original_welcome_popup, "Repeated resume must not stack duplicate welcome-back overlays")
	assert(main.get_children().filter(func(node): return node.name == "WelcomeBackOverlay").size() == 1, "Only one welcome-back overlay may exist")
	var offline_center = main.offline_summary_popup.get_child(1)
	assert(offline_center is CenterContainer)
	var offline_card = offline_center.get_child(0)
	assert(offline_card is PanelContainer)
	var card_body = offline_card.get_child(0)
	assert(card_body is VBoxContainer, "Welcome-back card must separate scrolling content from fixed actions")
	var offline_scroll = card_body.get_child(0)
	assert(offline_scroll is ScrollContainer)
	var offline_layout = offline_scroll.get_child(0)
	assert(offline_layout is VBoxContainer)
	# Only the report content scrolls; the footer actions remain pinned and visible.
	assert(offline_layout.get_child_count() == 6)
	assert(offline_layout.get_child(0) is CenterContainer)
	assert(offline_layout.get_child(1) is Label)
	assert(offline_layout.get_child(2) is Label)
	assert(offline_layout.get_child(3) is HBoxContainer)
	assert(offline_layout.get_child(4) is Label)
	assert(offline_layout.get_child(5) is PanelContainer)
	var welcome_footer = card_body.get_child(1)
	assert(welcome_footer is VBoxContainer and welcome_footer.name == "WelcomeBackFooter")
	var welcome_action = welcome_footer.find_child("WelcomeBackActionButton", true, false) as Button
	assert(welcome_action is Button and welcome_action.name == "WelcomeBackActionButton")
	assert(welcome_action.custom_minimum_size.y >= 54.0, "Welcome-back income action must remain easy to tap")
	assert(welcome_action.size_flags_horizontal == Control.SIZE_EXPAND_FILL)
	var welcome_continue = welcome_footer.find_child("WelcomeBackContinueButton", true, false) as Button
	assert(welcome_continue is Button and welcome_continue.text == "ادامه بازی", "A persistent Continue button must be visible beside income collection")
	assert(welcome_continue.custom_minimum_size.y >= 50.0)
	print("Mini ZekaCity UI smoke tests passed.")
	quit()

func restart_confirm_panel_is_valid(panel: Control, center: CenterContainer) -> bool:
	return panel != null and is_instance_valid(panel) and panel.get_parent() == center
