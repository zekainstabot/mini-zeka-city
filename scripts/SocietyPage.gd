extends RefCounted

# Aggregate-only society dashboard. Individual citizen and business records are
# intentionally never rendered here; the simulation continues to own them.
static func build(owner, s):
	var game = owner.game
	var civic = game.get_civic_overview()
	var citizens = s.get("citizens", [])
	var businesses = civic.get("private_businesses", [])
	var household = s.get("household_economy", {})
	if typeof(household) != TYPE_DICTIONARY:
		household = {}

	var page_title = owner._add_label("👥 جامعه و اقتصاد خصوصی", 24)
	page_title.name = "SocietyPageTitle"
	var aggregate_notice = owner._add_label("نمای کلی زندگی شهروندان، وضعیت معیشت و عملکرد بخش خصوصی؛ اطلاعات در این صفحه فقط به‌صورت آمار تجمیعی نمایش داده می‌شود.", 15)
	aggregate_notice.name = "SocietyAggregateOnlyNotice"

	owner._add_label("📊 جمعیت و بازار کار", 20)
	owner._add_label("جمعیت کل: %d نفر" % int(s.get("population", 0)), 18)
	owner._add_label("شاغل: %d نفر | بیکار: %d نفر" % [game.get_employed_count(), game.get_unemployed_count()], 17)
	owner._add_label("ظرفیت شغلی: %d موقعیت | ظرفیت مسکن: %d نفر" % [game.get_job_capacity(), game.get_housing_capacity()], 15)
	owner._add_label("افراد بدون مسکن: %d نفر" % game.get_homeless_count(), 15)

	var poor_count = 0
	var middle_count = 0
	var wealthy_count = 0
	for citizen in citizens:
		var cash = int(citizen.get("wallet", 0)) + int(citizen.get("savings", 0))
		if cash < 500:
			poor_count += 1
		elif cash < 1200:
			middle_count += 1
		else:
			wealthy_count += 1
	owner._add_label("گروه‌های درآمدی | کم‌درآمد: %d | متوسط: %d | پردرآمد: %d" % [poor_count, middle_count, wealthy_count], 15)

	owner._add_label("🏠 وضعیت معیشت و رفاه", 20)
	owner._add_label("خانوارهای در فقر: %d | زیر فشار مالی: %d" % [
		int(household.get("households_in_poverty", 0)),
		int(household.get("households_in_strain", 0))
	], 16)
	owner._add_label("میانگین رفاه: %d/۱۰۰ | سلامت خانوار: %d/۱۰۰" % [
		int(household.get("average_household_wellbeing", 0)),
		int(household.get("average_household_health", 0))
	], 16)
	owner._add_label("میانگین فشار مالی: %d/۱۰۰ | رضایت عمومی: %d/۱۰۰" % [
		int(household.get("average_financial_stress", 0)),
		int(s.get("satisfaction", 50))
	], 15)

	var private_employees = 0
	var private_job_capacity = 0
	for business in businesses:
		var employees = business.get("employees", [])
		if typeof(employees) == TYPE_ARRAY:
			private_employees += employees.size()
		private_job_capacity += int(business.get("jobs", 0))
	owner._add_label("🏪 اقتصاد خصوصی", 20)
	owner._add_label("کسب‌وکارهای فعال: %d | کارکنان بخش خصوصی: %d از %d موقعیت شغلی" % [
		businesses.size(), private_employees, private_job_capacity
	], 16)
	owner._add_label("فروش روزانه: %d سکه | سرمایه در گردش: %d سکه" % [
		int(civic.get("daily_revenue", 0)), int(civic.get("private_balance", 0))
	], 16)
	owner._add_label("مالیات روزانه پرداخت‌شده: %d سکه | نرخ مالیات: %d٪" % [
		int(civic.get("daily_tax", 0)), int(civic.get("tax_rate", 8))
	], 15)
	owner._add_label("زمین خصوصی آزاد: %d قطعه | پروژه‌های مشارکتی: %d" % [
		int(civic.get("private_land_available", 0)), int(civic.get("project_count", 0))
	], 15)

	var pending_requests = civic.get("requests", [])
	var request_counts = {"land":0, "permit":0, "rent":0, "public_project":0, "community_project":0}
	for request in pending_requests:
		var request_type = str(request.get("type", ""))
		if request_counts.has(request_type):
			request_counts[request_type] += 1
	owner._add_label("درخواست‌های اقتصادی در انتظار: %d" % pending_requests.size(), 16)
	var request_summary = PackedStringArray()
	for request_type in request_counts.keys():
		if int(request_counts[request_type]) > 0:
			var request_label = {
				"land":"زمین",
				"permit":"مجوز کسب‌وکار",
				"rent":"اجاره",
				"public_project":"پروژه خصوصی",
				"community_project":"پروژه مشارکتی"
			}.get(request_type, request_type)
			request_summary.append("%s: %d" % [request_label, int(request_counts[request_type])])
	if not request_summary.is_empty():
		owner._add_label("تفکیک درخواست‌ها: " + " | ".join(request_summary), 14)

	owner._add_label("⚙️ مدیریت کلان جامعه", 20)
	var recruitment_mode = str(s.get("citizen_recruitment_mode", "auto"))
	var next_recruitment_mode = "manual" if recruitment_mode == "auto" else "auto"
	var recruitment_label = "جذب شهروند: خودکار ✓" if recruitment_mode == "auto" else "جذب شهروند: دستی"
	var recruitment_button = owner._add_button(recruitment_label, owner, "set_recruitment_mode", [next_recruitment_mode])
	recruitment_button.name = "SocietyRecruitmentMode"
	recruitment_button.custom_minimum_size = Vector2(0, 48)

	var request_mode = str(civic.get("request_mode", "auto"))
	var next_request_mode = "manual" if request_mode == "auto" else "auto"
	var request_mode_label = "رسیدگی به درخواست‌های بخش خصوصی: خودکار ✓" if request_mode == "auto" else "رسیدگی به درخواست‌های بخش خصوصی: دستی"
	var request_button = owner._add_button(request_mode_label, owner, "set_private_request_mode", [next_request_mode])
	request_button.name = "SocietyPrivateRequestMode"
	request_button.custom_minimum_size = Vector2(0, 48)
	owner._add_label("در حالت خودکار، سیستم درخواست‌های اقتصادی را با توجه به توان مالی و نیاز شهر بررسی می‌کند. در حالت دستی، درخواست‌ها برای رسیدگی باقی می‌مانند.", 14)

	owner._add_button("📦 مشاهده بازار و تجارت", owner, "show_page", ["commerce"])
	owner._add_button("📋 مشاهده گزارش‌های شهر", owner, "show_page", ["report"])
