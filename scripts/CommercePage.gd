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
			var buy_max = min(market_stock, min(game.get_free_storage(), int(floor(float(game.get_available_money()) / max(1,buy_price)))))
			var card = Button.new()
			card.custom_minimum_size = Vector2(0, 112)
			card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			card.text = owner.PersianText.reshaper("%s\nانبار: %d | بازار: %d\nقیمت هر واحد: %d" % [d.name,stock,market_stock,buy_price])
			card.add_theme_font_size_override("font_size", 15)
			card.disabled = buy_max <= 0
			card.pressed.connect(owner.open_domestic_resource_purchase.bind(str(id)))
			market_grid.add_child(card)
		owner._add_label("برای خرید، کارت منبع موردنظر را لمس کن.", 14)
	owner._add_button(("▼ " if owner.commerce_section_expanded.export else "▶ ") + "تجارت استانی", owner, "_toggle_commerce_section", ["export"])
	if owner.commerce_section_expanded.export:
		game.ensure_trade_proposals()
		owner._add_label("صادرات | ۳ پیشنهاد خرید از تو در استان‌های همسایه", 17)
		var pending_export_count = 0
		for proposal in s.get("trade_proposals", []):
			if str(proposal.get("kind","")) != "export" or str(proposal.get("status","pending")) != "pending":
				continue
			pending_export_count += 1
			var city = game.get_trade_cities().get(str(proposal.get("city_id","")), {"name":"استان"})
			var resource = game.get_resource_definitions().get(str(proposal.get("resource_id","")), {"name":"کالا"})
			var available_units = int(s.resources.get(str(proposal.get("resource_id","")), 0))
			var sell_amount = min(int(proposal.get("amount",0)), available_units)
			var total = sell_amount * int(proposal.get("unit_price",0))
			owner._add_label("%s تا %d واحد %s می‌خرد؛ موجودی تو: %d | فروش فعلی: %d واحد | درآمد احتمالی: %d سکه." % [city.name,int(proposal.get("amount",0)),resource.name,available_units,sell_amount,total],16)
			var accept = owner._add_button("قبول پیشنهاد",owner,"respond_to_trade_proposal",[int(proposal.id),true])
			accept.disabled = sell_amount <= 0
			var reject = owner._add_button("رد پیشنهاد",owner,"respond_to_trade_proposal",[int(proposal.id),false])
		if pending_export_count == 0:
			owner._add_label("فعلاً پیشنهاد صادراتی تازه‌ای نداری.",15)
		owner._add_label("آخرین وضعیت صادرات: "+str(s.get("last_trade_report","هنوز پیشنهادی بررسی نشده است.")),15)
		owner._add_label("واردات | ۳ پیشنهاد فروش از استان‌های همسایه به تو", 17)
		var pending_import_count = 0
		for proposal in s.get("trade_proposals", []):
			if str(proposal.get("kind","")) != "import" or str(proposal.get("status","pending")) != "pending":
				continue
			pending_import_count += 1
			var city = game.get_import_cities().get(str(proposal.get("city_id","")), {"name":"استان","travel_days":1})
			var resource = game.get_resource_definitions().get(str(proposal.get("resource_id","")), {"name":"کالا"})
			var total = int(proposal.get("amount",0)) * int(proposal.get("unit_price",0))
			owner._add_label("%s پیشنهاد فروش %d واحد %s را با قیمت واحد %d سکه داده است. هزینه کالا: %d سکه + ۱۰٪ کرایه حمل | زمان حمل: %d روز." % [city.name,int(proposal.get("amount",0)),resource.name,int(proposal.get("unit_price",0)),total,int(city.get("travel_days",1))],16)
			var accept = owner._add_button("قبول پیشنهاد",owner,"respond_to_trade_proposal",[int(proposal.id),true])
			var reject = owner._add_button("رد پیشنهاد",owner,"respond_to_trade_proposal",[int(proposal.id),false])
		if pending_import_count == 0:
			owner._add_label("فعلاً پیشنهاد وارداتی تازه‌ای نداری.",15)
		owner._add_label("آخرین وضعیت واردات: "+str(s.get("last_import_report","هنوز سفارشی ثبت نشده است.")),15)
	owner._add_button(("▼ " if owner.commerce_section_expanded.shipments else "▶ ") + "محموله‌های در راه", owner, "_toggle_commerce_section", ["shipments"])
	if owner.commerce_section_expanded.shipments:
		if s.trade_shipments.is_empty():
			owner._add_label("محموله‌ای در راه نیست.")
		for shipment in s.trade_shipments:
			var shipment_city = game.get_import_cities().get(str(shipment.get("city_id","")) ,{"name":"نامشخص"})
			var shipment_resource = game.get_resource_definitions().get(str(shipment.get("resource_id","")) ,{"name":"کالای نامشخص"})
			owner._add_label("#%d | %s | %d واحد %s | تحویل روز %d" % [int(shipment.get("id",0)),shipment_city.name,int(shipment.get("amount",0)),shipment_resource.name,int(shipment.get("arrival_day",0))],15)
		owner._add_label("آخرین سفارش: "+str(s.get("last_import_report","")),15)

