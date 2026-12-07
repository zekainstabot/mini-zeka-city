extends RefCounted

# Builds the domestic market and the unified provincial trade inbox.
static func build(owner, s):
	var game = owner.game
	owner._add_label("🛒 بازار و تجارت", 22)
	owner._add_label("فهرست استان‌های تجاری هر روز تغییر می‌کند و با ارتقای سطح شهر، گزینه‌های بیشتری آزاد می‌شود.", 15)
	owner._add_button(("▼ " if owner.commerce_section_expanded.domestic else "▶ ") + "بازار داخلی و خریدوفروش", owner, "_toggle_commerce_section", ["domestic"])
	if owner.commerce_section_expanded.domestic:
		owner._add_label("قیمت‌ها بر اساس عرضه و تقاضا تغییر می‌کنند.", 15)
		var market_grid = GridContainer.new()
		market_grid.columns = 2
		market_grid.add_theme_constant_override("h_separation", 8)
		market_grid.add_theme_constant_override("v_separation", 8)
		var parent = owner.active_section_container if owner.active_section_container != null else owner.content
		parent.add_child(market_grid)
		for id in game.get_resource_definitions().keys():
			var d = game.get_resource_definitions()[id]
			var stock = int(s.resources.get(id,0))
			var market_stock = int(s.market_stock.get(id,0))
			var buy_price = game.get_market_price(id,"buy")
			var sell_price = game.get_market_price(id,"sell")
			var buy_max = min(market_stock, min(game.get_free_storage(), int(floor(float(game.get_available_money()) / max(1,buy_price)))))
			var market_room = max(0, 100 - market_stock)
			var treasury_room = max(0, game.get_treasury_capacity() - int(s.money))
			var sell_max = min(stock, min(market_room, int(floor(float(treasury_room) / max(1,sell_price)))))
			var card = Button.new()
			card.custom_minimum_size = Vector2(0, 112)
			card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			card.text = owner.PersianText.reshaper("%s\nانبار: %d | بازار: %d\nخرید: %d | فروش: %d" % [d.name,stock,market_stock,buy_price,sell_price])
			card.add_theme_font_size_override("font_size", 15)
			card.disabled = buy_max <= 0 and sell_max <= 0
			card.pressed.connect(owner.open_domestic_resource_purchase.bind(str(id)))
			market_grid.add_child(card)
		owner._add_label("برای خرید، کارت منبع موردنظر را لمس کن.", 14)
	owner._add_button(("▼ " if owner.commerce_section_expanded.export else "▶ ") + "تجارت استانی", owner, "_toggle_commerce_section", ["export"])
	if owner.commerce_section_expanded.export:
		game.ensure_trade_proposals()
		owner._add_label("صادرات | پیشنهادهای خرید استان‌های همسایه", 17)
		var export_grid = _create_trade_offer_grid(owner, "ProvincialExportOffers")
		var pending_export_count = 0
		for proposal in s.get("trade_proposals", []):
			if str(proposal.get("kind","")) != "export" or str(proposal.get("status","pending")) != "pending":
				continue
			pending_export_count += 1
			_add_trade_proposal_card(owner, s, proposal, true, export_grid)
		if pending_export_count == 0:
			owner._add_label("فعلاً پیشنهاد صادراتی تازه‌ای نداری.",15)
		owner._add_label("آخرین وضعیت صادرات: "+str(s.get("last_trade_report","هنوز پیشنهادی بررسی نشده است.")),15)
		owner._add_label("واردات | پیشنهادهای فروش استان‌های همسایه", 17)
		var import_grid = _create_trade_offer_grid(owner, "ProvincialImportOffers")
		var pending_import_count = 0
		for proposal in s.get("trade_proposals", []):
			if str(proposal.get("kind","")) != "import" or str(proposal.get("status","pending")) != "pending":
				continue
			pending_import_count += 1
			_add_trade_proposal_card(owner, s, proposal, false, import_grid)
		if pending_import_count == 0:
			owner._add_label("فعلاً پیشنهاد وارداتی تازه‌ای نداری.",15)
		owner._add_label("آخرین وضعیت واردات: "+str(s.get("last_import_report","هنوز سفارشی ثبت نشده است.")),15)
	owner._add_button(("▼ " if owner.commerce_section_expanded.shipments else "▶ ") + "محموله‌های در راه", owner, "_toggle_commerce_section", ["shipments"])
	if owner.commerce_section_expanded.shipments:
		if s.trade_shipments.is_empty():
			owner._add_label("🚚 در حال حاضر محموله‌ای در مسیر نیست.")
		for shipment in s.trade_shipments:
			var shipment_city = game.get_import_cities().get(str(shipment.get("city_id","")) ,{"name":"نامشخص"})
			var shipment_resource = game.get_resource_definitions().get(str(shipment.get("resource_id","")) ,{"name":"کالای نامشخص"})
			var arrival_day = int(shipment.get("arrival_day",0))
			var days_left = max(0, arrival_day - int(s.get("day",0)))
			var card_content = HBoxContainer.new()
			card_content.add_theme_constant_override("separation", 10)
			var truck_icon = Label.new()
			truck_icon.text = "🚚"
			truck_icon.add_theme_font_size_override("font_size", 30)
			truck_icon.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			card_content.add_child(truck_icon)
			var shipment_details = VBoxContainer.new()
			shipment_details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			shipment_details.add_theme_constant_override("separation", 3)
			var shipment_title = Label.new()
			shipment_title.text = "محموله #%d | %s" % [int(shipment.get("id",0)), shipment_city.get("name","نامشخص")]
			shipment_title.add_theme_font_size_override("font_size", 16)
			shipment_details.add_child(shipment_title)
			var shipment_info = Label.new()
			shipment_info.text = "%d واحد %s" % [int(shipment.get("amount",0)), shipment_resource.get("name","کالای نامشخص")]
			shipment_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			shipment_details.add_child(shipment_info)
			var arrival_info = Label.new()
			arrival_info.text = "تحویل: روز %d | %s" % [arrival_day, ("امروز" if days_left == 0 else "%d روز دیگر" % days_left)]
			shipment_details.add_child(arrival_info)
			card_content.add_child(shipment_details)
			var shipment_card = PanelContainer.new()
			shipment_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			shipment_card.custom_minimum_size = Vector2(0, 88)
			shipment_card.add_child(card_content)
			var shipment_parent = owner.active_section_container if owner.active_section_container != null else owner.content
			shipment_parent.add_child(shipment_card)
		owner._add_label("آخرین سفارش: "+str(s.get("last_import_report","")),15)



static func _add_trade_proposal_card(owner, state, proposal, is_export, target_grid = null):
	var game = owner.game
	var city_id = str(proposal.get("city_id",""))
	var resource_id = str(proposal.get("resource_id",""))
	var city = (game.get_trade_cities() if is_export else game.get_import_cities()).get(city_id, {"name":"استان","travel_days":1})
	var resource = game.get_resource_definitions().get(resource_id, {"name":"کالا"})
	var amount = int(proposal.get("amount",0))
	var unit_price = int(proposal.get("unit_price",0))
	var total = amount * unit_price
	var detail = VBoxContainer.new()
	detail.add_theme_constant_override("separation", 3)
	var heading = Label.new()
	heading.text = "%s | %s" % [city.get("name","استان"), "صادرات" if is_export else "واردات"]
	heading.add_theme_font_size_override("font_size", 16)
	detail.add_child(heading)
	var summary = Label.new()
	if is_export:
		var available = int(state.resources.get(resource_id,0))
		var sell_amount = min(amount, available)
		summary.text = "%s | درخواست: %d واحد | موجودی شهر: %d | درآمد: %d سکه" % [resource.get("name","کالا"),amount,available,sell_amount * unit_price]
	else:
		var shipping = int(ceil(float(total) * 0.1))
		summary.text = "%s | مقدار: %d واحد | کالا: %d سکه | حمل: %d سکه | زمان: %d روز" % [resource.get("name","کالا"),amount,total,shipping,int(city.get("travel_days",1))]
	summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.add_child(summary)
	var open_button = Button.new()
	open_button.text = "مشاهده جزئیات و تصمیم‌گیری"
	open_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	open_button.pressed.connect(owner.open_trade_proposal_detail.bind(int(proposal.get("id",0))))
	detail.add_child(open_button)
	var card = PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size = Vector2(0, 156)
	card.add_child(detail)
	var parent = target_grid if target_grid != null else (owner.active_section_container if owner.active_section_container != null else owner.content)
	parent.add_child(card)


static func _create_trade_offer_grid(owner, grid_name):
	var grid = GridContainer.new()
	grid.name = grid_name
	grid.columns = 3
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	var parent = owner.active_section_container if owner.active_section_container != null else owner.content
	parent.add_child(grid)
	return grid
