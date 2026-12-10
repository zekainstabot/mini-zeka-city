extends RefCounted

const CityConstructionSystem = preload("res://scripts/CityConstructionSystem.gd")

# Citizen recruitment, housing, district placement, and neighborhood capacity.

const DISTRICT_NAME_POOL = [
	"نیاوران",
	"زعفرانیه",
	"فرمانیه",
	"کامرانیه",
	"الهیه",
	"قیطریه",
	"جمشیدیه",
	"فرحزاد",
	"دربند",
	"اوین",
	"جهانشهر",
	"عظیمیه",
	"مهرشهر",
	"گوهردشت",
	"مهرویلا",
	"حصارک",
	"مصباح",
	"ائل‌گلی",
	"رشدیه",
	"باغمیشه",
	"ششگلان",
	"مقصودیه",
	"امیرخیز",
	"یاغچیان",
	"منظریه",
	"مرزداران",
	"شیخ‌تپه",
	"بازارباش",
	"هفت‌آسیاب",
	"نوقچری",
	"نایسر",
	"گول‌اوستو",
	"آغ‌داش",
	"یوردشاهی",
	"دره‌چایی",
	"ملاباشی",
	"گلمغان",
	"کارشناسان",
	"سبلان",
	"رضوان",
	"نیایش",
	"عالی‌قاپو",
	"اوچ‌دکان",
	"پیرعبدالملک",
	"انصاریه",
	"وحیدیه",
	"پونک",
	"اعتمادیه",
	"صفا",
	"امجدیه",
	"پنبه‌ریسه",
	"دیماج",
	"راه‌ری",
	"قملاق",
	"مغلاواک",
	"بلاغی",
	"دباغان",
	"زرگرها",
	"ساغری‌سازان",
	"چمارسرا",
	"استادسرا",
	"پیرسرا",
	"چله‌خانه",
	"رودبارتان",
	"صیقلان",
	"زرجوب",
	"نعلبندان",
	"دربنو",
	"میخچه‌گران",
	"پاسرو",
	"میرکریم",
	"چناربن",
	"راهبند",
	"ترک‌محله",
	"نایبند",
	"خواجه‌عطا",
	"نخل ناخدا",
	"درخت سبز",
	"باغ منیر",
	"سیدکامل",
	"بریم",
	"بوارده شمالی",
	"بوارده جنوبی",
	"امیری",
	"سیکلین",
	"جمشیدآباد",
	"امیرآباد",
	"دهدشتی",
	"شنبدی",
	"کوتی",
	"بهبهانی",
	"صلح‌آباد",
	"جفره",
	"سنگی",
	"شکری",
	"باغ زهرا",
	"جبری",
	"مرداویج",
	"لنبان",
	"جویباره",
	"دردشت",
	"شهشهان",
	"سیچان",
	"بیدآباد",
	"فهادان",
	"چهارمنار",
	"شش‌بادگیری",
	"یعقوبی",
	"خرمشاه",
	"سردوراه",
	"خلف‌خانعلی",
	"شاه ابوالقاسم",
	"سلطان امیراحمد",
	"کوشک صفی",
	"محتشم",
	"طاهر و منصور",
	"گذر نو",
	"چهل اختران",
	"دروازه ری",
	"چهارمردان",
	"سیدان",
	"سلطان محمد شریف",
	"باغ پنبه",
	"بازار نو",
	"نوغان",
	"سناباد",
	"عیدگاه",
	"بالا خیابان",
	"پایین خیابان",
	"ارگ",
	"سمزقند",
	"تلگرد",
	"سجاد",
	"هاشمیه",
	"ملک‌آباد",
	"جنت",
	"چهنو",
	"طرق",
	"عطار",
	"سیدی",
	"خواجه‌ربیع",
	"طلاب",
	"پنجتن",
	"امانیه",
	"کمپلو",
	"کوی علوی",
	"کیانپارس",
	"کیان‌آباد",
	"آریاشهر",
	"زیتون کارمندی",
	"شاه عادل",
	"خواجه خضر",
	"گلبازخان",
	"قبه سبز",
	"علویان",
	"دولتخانه",
	"ته باغ لله",
	"چهارسوق کهنه",
	"آغه‌زمان",
	"قطارچیان",
	"قلعه چهارلان",
	"گریاشان",
	"کانی‌کوزله",
	"پیرمحمد",
	"شالمان",
	"جورآباد",
	"تازآباد",
	"آبشوران",
	"برزه‌دماغ",
	"ناوقلا",
	"نشمیلان",
	"بردبران",
	"قوخ",
	"سراو",
	"الماسیه",
	"چال‌تپه",
	"کرناسیون",
	"سیاه‌پوشان",
	"صحرابدر",
	"عبداله‌بانو",
	"گرگر",
	"مقام صاحب‌الزمان",
	"باغ‌شیخ",
	"آذربایجان",
	"خراسان",
	"مازندران",
	"گیلان",
	"کردستان",
	"لرستان",
	"خوزستان",
	"سیستان",
	"بلوچستان",
	"هرمزگان",
	"فارس",
	"پارس",
	"البرز",
	"زاگرس",
	"تالش",
	"مکران",
	"قشقایی",
	"بختیاری",
	"دشتستان",
	"لارستان",
	"گرگان",
	"استرآباد",
	"هگمتانه",
	"اکباتان",
	"اسپادانا"
]

static func _pick_unused_district_name(used_names):
	var available = []
	for candidate in DISTRICT_NAME_POOL:
		if not used_names.has(candidate):
			available.append(candidate)
	if available.is_empty():
		return DISTRICT_NAME_POOL[randi() % DISTRICT_NAME_POOL.size()]
	return available[randi() % available.size()]

static func _sync_population(engine):
	var state = engine.state
	# Citizen records are the source of truth for individual residents.
	# Discard only malformed non-dictionary entries; preserve every valid record.
	var valid_citizens = []
	for citizen in state.get("citizens", []):
		if typeof(citizen) == TYPE_DICTIONARY:
			valid_citizens.append(citizen)
	state["citizens"] = valid_citizens
	# Repair missing or duplicate legacy IDs without changing valid citizen data.
	var used_ids = {}
	var next_id = 1
	for citizen in state.citizens:
		var citizen_id = int(citizen.get("id", 0))
		if citizen_id > 0:
			next_id = max(next_id, citizen_id + 1)
	for citizen_index in range(state.citizens.size()):
		var citizen = state.citizens[citizen_index]
		var citizen_id = int(citizen.get("id", 0))
		if citizen_id <= 0 or used_ids.has(citizen_id):
			while used_ids.has(next_id):
				next_id += 1
			citizen_id = next_id
			next_id += 1
			citizen["id"] = citizen_id
		used_ids[citizen_id] = true
		state.citizens[citizen_index] = citizen
	# Never erase a resident merely to repair a stale, lower population counter.
	state.population = max(0, int(state.get("population", 0)))
	if state.citizens.size() > state.population:
		state.population = state.citizens.size()
	while state.citizens.size() < state.population:
		state.citizens.append({"id":engine._next_citizen_id(),"job":"","job_building_index":-1,"wallet":100})

static func _next_citizen_request_id(engine):
	var state = engine.state
	var highest = 0
	for request in state.get("citizen_requests", []):
		highest = max(highest, int(request.get("id", 0)))
	return highest + 1

static func _create_house_citizen_requests(engine, building_id):
	var state = engine.state
	var definition = engine.BUILDINGS.get(str(building_id), {})
	var new_capacity = int(definition.get("capacity", 0))
	if new_capacity <= 0 or int(state.get("reputation", 0)) < 25:
		return 0
	var free_slots = max(0, engine.get_housing_capacity() - int(state.get("population", 0)) - state.get("citizen_requests", []).size())
	var arrival_count = min(new_capacity, free_slots)
	if arrival_count <= 0:
		return 0
	if str(state.get("citizen_recruitment_mode", "auto")) == "auto":
		if int(state.get("reputation", 0)) < 25:
			return 0
		for arrival_number in range(arrival_count):
			state.population += 1
			state.citizens.append({"id":engine._next_citizen_id(),"job":"","job_building_index":-1,"wallet":100})
		engine.assign_jobs()
		return arrival_count
	for request_number in range(arrival_count):
		var request_id = engine._next_citizen_request_id()
		state.citizen_requests.append({
			"id": request_id,
			"day": int(state.get("day", 1)),
			"source": "new_house",
			"building_id": str(building_id),
			"building_name": str(definition.get("name", "خانه"))
		})
	return arrival_count

static func _accept_pending_citizen_requests_automatically(engine):
	var state = engine.state
	if int(state.get("reputation", 0)) < 25:
		return 0
	var requests = state.get("citizen_requests", [])
	var free_slots = max(0, engine.get_housing_capacity() - int(state.get("population", 0)))
	var arrivals = min(requests.size(), free_slots)
	if arrivals <= 0:
		return 0
	for arrival_number in range(arrivals):
		state.population += 1
		state.citizens.append({"id":engine._next_citizen_id(),"job":"","job_building_index":-1,"wallet":100})
	state["citizen_requests"] = requests.slice(arrivals)
	engine.assign_jobs()
	return arrivals

static func set_citizen_recruitment_mode(engine, mode):
	var state = engine.state
	if str(mode) != "auto" and str(mode) != "manual":
		return {"ok":false,"message":"حالت جذب نامعتبر است."}
	state["citizen_recruitment_mode"] = str(mode)
	var arrivals = 0
	if str(mode) == "auto":
		arrivals = engine._accept_pending_citizen_requests_automatically()
	engine.save_game()
	var message = "حالت جذب شهروندان: "+("خودکار" if str(mode) == "auto" else "دستی")
	if arrivals > 0:
		message += "؛ %d متقاضی به‌صورت خودکار پذیرفته شد." % arrivals
	return {"ok":true,"message":message}

static func accept_citizen_request(engine, request_index):
	var state = engine.state
	if request_index < 0 or request_index >= state.citizen_requests.size():
		return {"ok":false,"message":"درخواست پیدا نشد."}
	if int(state.population) >= engine.get_housing_capacity():
		return {"ok":false,"message":"ظرفیت خانه‌ها پر است؛ ابتدا خانه بیشتری بساز."}
	if int(state.get("reputation", 0)) < 25:
		return {"ok":false,"message":"اعتبار شهر باید حداقل ۲۵ باشد تا متقاضی پذیرفته شود."}
	var request = state.citizen_requests[request_index]
	state.citizen_requests.remove_at(request_index)
	state.population += 1
	state.citizens.append({"id":engine._next_citizen_id(),"job":"","job_building_index":-1,"wallet":100})
	engine.assign_jobs()
	engine.save_game()
	return {"ok":true,"message":"متقاضی شماره %d پذیرفته شد و به شهر اضافه شد." % int(request.get("id",0))}

static func reject_citizen_request(engine, request_index):
	var state = engine.state
	if request_index < 0 or request_index >= state.citizen_requests.size():
		return {"ok":false,"message":"درخواست پیدا نشد."}
	var request = state.citizen_requests[request_index]
	state.citizen_requests.remove_at(request_index)
	engine.save_game()
	return {"ok":true,"message":"درخواست متقاضی شماره %d رد شد." % int(request.get("id",0))}

static func process_citizen_recruitment_interval(engine, delta):
	var state = engine.state
	if delta <= 0.0:
		return 0
	var timer = float(state.get("citizen_recruitment_timer", 0.0)) + float(delta)
	var completed_intervals = int(floor(timer / 60.0))
	state["citizen_recruitment_timer"] = fmod(timer, 60.0)
	if completed_intervals <= 0:
		return 0
	var total_added = 0
	var changed = false
	for interval_index in range(completed_intervals):
		if int(state.get("reputation", 0)) < 25:
			continue
		var satisfaction = int(state.get("satisfaction", 50))
		# A welcoming city attracts more applicants; poor living conditions slow migration.
		var growth_limit = 3 if satisfaction >= 70 else (2 if satisfaction >= 45 else (1 if satisfaction >= 30 else 0))
		if growth_limit <= 0:
			continue
		var pending = state.get("citizen_requests", [])
		var free_slots = max(0, engine.get_housing_capacity() - int(state.get("population", 0)) - pending.size())
		var batch_size = min(growth_limit, free_slots)
		if batch_size <= 0:
			continue
		if str(state.get("citizen_recruitment_mode", "auto")) == "manual":
			for request_number in range(batch_size):
				state.citizen_requests.append({
					"id": engine._next_citizen_request_id(),
					"day": int(state.get("day", 1)),
					"source": "periodic_recruitment"
				})
		else:
			for arrival_number in range(batch_size):
				state.population += 1
				state.citizens.append({"id":engine._next_citizen_id(),"job":"","job_building_index":-1,"wallet":100})
			total_added += batch_size
			changed = true
			continue
		total_added += batch_size
		changed = true
	if changed:
		if str(state.get("citizen_recruitment_mode", "auto")) == "auto":
			engine.assign_jobs()
		engine.save_game()
	return total_added

static func _next_citizen_id(engine):
	var state = engine.state
	var highest = 0
	for citizen in state.citizens:
		highest = max(highest, int(citizen.get("id", 0)))
	return highest + 1

static func sync_citizen_housing(engine):
	# Reconcile records before deriving housing totals so every statistic uses
	# the same canonical resident list and population count.
	engine._sync_population()
	var state = engine.state
	var remaining_capacity = {}
	for building_index in range(state.get("buildings", []).size()):
		var building = state.buildings[building_index]
		var capacity = int(engine.BUILDINGS.get(str(building.get("id", "")), {}).get("capacity", 0))
		if capacity <= 0 or not CityConstructionSystem._is_building_road_connected(engine, building_index):
			continue
		remaining_capacity[building_index] = capacity
	# Keep each resident in their existing connected home whenever it still exists.
	for citizen_index in range(state.get("citizens", []).size()):
		var citizen = state.citizens[citizen_index]
		if typeof(citizen) != TYPE_DICTIONARY:
			citizen = {}
		var home_index = int(citizen.get("home_building_index", -1))
		if remaining_capacity.has(home_index) and int(remaining_capacity[home_index]) > 0:
			remaining_capacity[home_index] = int(remaining_capacity[home_index]) - 1
			var current_district_id = str(state.buildings[home_index].get("district_id", ""))
			citizen["home_district_id"] = current_district_id
			citizen["preferred_home_district_id"] = current_district_id
			citizen["homeless_days"] = 0
		else:
			# Preserve the resident's previous district as a rehousing preference.
			var previous_district_id = str(citizen.get("home_district_id", ""))
			if previous_district_id.is_empty():
				previous_district_id = str(citizen.get("preferred_home_district_id", ""))
			if previous_district_id != "":
				citizen["preferred_home_district_id"] = previous_district_id
			# Only a resident who has just lost a valid home gets a fresh grace period.
			if home_index >= 0:
				citizen["homeless_days"] = 0
			else:
				citizen["homeless_days"] = max(0, int(citizen.get("homeless_days", 0)))
			citizen["home_building_index"] = -1
			citizen["home_district_id"] = ""
		state.citizens[citizen_index] = citizen
	# Rehouse unassigned residents in their preferred district first, then use
	# other connected capacity only when their original district has no vacancy.
	for citizen_index in range(state.get("citizens", []).size()):
		var citizen = state.citizens[citizen_index]
		if typeof(citizen) != TYPE_DICTIONARY:
			citizen = {}
		if int(citizen.get("home_building_index", -1)) >= 0:
			continue
		var preferred_district_id = str(citizen.get("preferred_home_district_id", citizen.get("home_district_id", "")))
		var assigned_building_index = -1
		if preferred_district_id != "":
			for building_index in range(state.get("buildings", []).size()):
				if not remaining_capacity.has(building_index) or int(remaining_capacity[building_index]) <= 0:
					continue
				if str(state.buildings[building_index].get("district_id", "")) != preferred_district_id:
					continue
				assigned_building_index = building_index
				break
		if assigned_building_index < 0:
			for building_index in range(state.get("buildings", []).size()):
				if remaining_capacity.has(building_index) and int(remaining_capacity[building_index]) > 0:
					assigned_building_index = building_index
					break
		if assigned_building_index >= 0:
			remaining_capacity[assigned_building_index] = int(remaining_capacity[assigned_building_index]) - 1
			var assigned_district_id = str(state.buildings[assigned_building_index].get("district_id", ""))
			citizen["home_building_index"] = assigned_building_index
			citizen["home_district_id"] = assigned_district_id
			citizen["preferred_home_district_id"] = assigned_district_id
			citizen["homeless_days"] = 0
		state.citizens[citizen_index] = citizen
	var housed = 0
	for citizen in state.get("citizens", []):
		if typeof(citizen) == TYPE_DICTIONARY and int(citizen.get("home_building_index", -1)) >= 0:
			housed += 1
	var homeless_count = max(0, int(state.get("population", 0)) - housed)
	if homeless_count <= 0:
		state["homeless_days"] = 0
		state["homeless_count_last_check"] = 0
	return homeless_count


static func get_homeless_count(engine):
	return sync_citizen_housing(engine)


static func get_homeless_summary(engine):
	var state = engine.state
	var homeless_count = sync_citizen_housing(engine)
	var grace_count = 0
	var at_risk_count = 0
	var oldest_days = 0
	for citizen in state.get("citizens", []):
		if int(citizen.get("home_building_index", -1)) >= 0:
			continue
		var days = max(0, int(citizen.get("homeless_days", 0)))
		oldest_days = max(oldest_days, days)
		if days < 2:
			grace_count += 1
		else:
			at_risk_count += 1
	var next_departures = 0
	if at_risk_count > 0:
		next_departures = min(at_risk_count, max(1, int(ceil(float(homeless_count) * 0.10))))
	return {
		"count": homeless_count,
		"grace_count": grace_count,
		"at_risk_count": at_risk_count,
		"next_departures": next_departures,
		"oldest_days": oldest_days
	}

static func process_homeless_departures(engine, report):
	var state = engine.state
	var homeless = get_homeless_count(engine)
	if homeless <= 0:
		state["homeless_days"] = 0
		state["homeless_count_last_check"] = 0
		return 0
	state["homeless_count_last_check"] = homeless
	# Each resident's own timer is authoritative. Rehousing resets only the
	# residents who actually receive a home; everyone else keeps their elapsed time.
	var eligible_indices = []
	var minimum_homeless_days = 999999
	for citizen_index in range(state.citizens.size()):
		var citizen = state.citizens[citizen_index]
		if int(citizen.get("home_building_index", -1)) >= 0:
			citizen["homeless_days"] = 0
			state.citizens[citizen_index] = citizen
			continue
		var citizen_homeless_days = int(citizen.get("homeless_days", 0)) + 1
		citizen["homeless_days"] = citizen_homeless_days
		state.citizens[citizen_index] = citizen
		minimum_homeless_days = min(minimum_homeless_days, citizen_homeless_days)
		if citizen_homeless_days > 2:
			eligible_indices.append(citizen_index)
	# Keep the legacy city-wide counter as a UI summary of the newest homeless residents.
	state["homeless_days"] = (minimum_homeless_days if minimum_homeless_days != 999999 else 0)
	# A resident gets two full game days after personally losing their home.
	# Once eligible, no more than 10% of all homeless residents leave per day.
	if eligible_indices.is_empty():
		return 0
	var departures = min(eligible_indices.size(), max(1, int(ceil(float(homeless) * 0.10))))
	var actual_departures = 0
	for departure_number in range(departures):
		var departure_index = -1
		# Prefer unemployed residents, but only among those whose own grace period expired.
		# Preserve the established newest-first departure order, but only
		# choose from residents whose own grace period has expired.
		for eligible_position in range(eligible_indices.size() - 1, -1, -1):
			var citizen_index = int(eligible_indices[eligible_position])
			if citizen_index < 0 or citizen_index >= state.citizens.size():
				continue
			var citizen = state.citizens[citizen_index]
			if int(citizen.get("home_building_index", -1)) >= 0:
				continue
			var has_public_job = int(citizen.get("job_building_index", -1)) >= 0
			var has_private_job = int(citizen.get("private_job_id", 0)) > 0
			var has_legacy_job = str(citizen.get("job", "")) != ""
			if not has_public_job and not has_private_job and not has_legacy_job:
				departure_index = citizen_index
				break
		if departure_index < 0:
			for eligible_position in range(eligible_indices.size() - 1, -1, -1):
				var citizen_index = int(eligible_indices[eligible_position])
				if citizen_index >= 0 and citizen_index < state.citizens.size() and int(state.citizens[citizen_index].get("home_building_index", -1)) < 0:
					departure_index = citizen_index
					break
		if departure_index < 0:
			break
		var departed_citizen_id = int(state.citizens[departure_index].get("id", 0))
		_cleanup_departed_citizen_economy(engine, departed_citizen_id, report)
		state.citizens.remove_at(departure_index)
		# Keep the remaining eligible indices aligned after removing a citizen.
		for i in range(eligible_indices.size()):
			if eligible_indices[i] > departure_index:
				eligible_indices[i] -= 1
			elif eligible_indices[i] == departure_index:
				eligible_indices[i] = -1
		actual_departures += 1
	state.population = max(0, int(state.population) - actual_departures)
	engine._sync_citizen_housing()
	engine.assign_jobs()
	if actual_departures > 0:
		report.append("%d شهروند پس از پایان مهلت شخصی بی‌خانمانی، شهر را ترک کردند." % actual_departures)
	if get_homeless_count(engine) <= 0:
		state["homeless_days"] = 0
	return actual_departures


static func process_poverty_departures(engine, report):
	var state = engine.state
	var eligible_ids = []
	for citizen in state.get("citizens", []):
		if int(citizen.get("poverty_days", 0)) < 7:
			continue
		if int(citizen.get("household_cash_last_check", int(citizen.get("wallet", 0)) + int(citizen.get("savings", 0)))) >= 15:
			continue
		eligible_ids.append(int(citizen.get("id", 0)))
	if eligible_ids.is_empty():
		return 0
	# Financial migration is deliberately slower than homelessness migration.
	# A small daily cap prevents a city-wide population collapse.
	var departure_limit = min(eligible_ids.size(), max(1, int(ceil(float(state.get("population", 0)) * 0.02))))
	var selected_ids = []
	# Unemployed residents leave first; employed residents are considered only if needed.
	for pass_index in range(2):
		for citizen_index in range(state.citizens.size() - 1, -1, -1):
			if selected_ids.size() >= departure_limit:
				break
			var citizen = state.citizens[citizen_index]
			var citizen_id = int(citizen.get("id", 0))
			if not eligible_ids.has(citizen_id) or selected_ids.has(citizen_id):
				continue
			var employed = str(citizen.get("job", "")) != "" or int(citizen.get("private_job_id", 0)) > 0 or int(citizen.get("private_business_id", 0)) > 0
			if pass_index == 0 and employed:
				continue
			if pass_index == 1 and not employed:
				continue
			selected_ids.append(citizen_id)
	var actual_departures = 0
	for citizen_id in selected_ids:
		var citizen_index = -1
		for i in range(state.citizens.size()):
			if int(state.citizens[i].get("id", 0)) == citizen_id:
				citizen_index = i
				break
		if citizen_index < 0:
			continue
		_cleanup_departed_citizen_economy(engine, citizen_id, report)
		state.citizens.remove_at(citizen_index)
		actual_departures += 1
	state.population = max(0, int(state.population) - actual_departures)
	if actual_departures > 0:
		engine._sync_citizen_housing()
		engine.assign_jobs()
		report.append("%d شهروند پس از هفت روز فقر شدید و ناتوانی در تأمین هزینه‌های ضروری، شهر را ترک کردند." % actual_departures)
	engine.state = state
	return actual_departures


static func _cleanup_departed_citizen_economy(engine, citizen_id, report):
	if citizen_id <= 0:
		return
	var state = engine.state
	var closed_business_ids = []
	# A departed entrepreneur cannot remain the owner of an active city business.
	for business_index in range(state.get("private_businesses", []).size() - 1, -1, -1):
		var business = state.private_businesses[business_index]
		if int(business.get("owner_citizen_id", 0)) != citizen_id:
			continue
		var business_id = int(business.get("id", 0))
		closed_business_ids.append(business_id)
		var building_index = int(business.get("building_index", -1))
		if bool(business.get("rented_municipal", false)) and building_index >= 0 and building_index < state.get("buildings", []).size():
			state.buildings[building_index]["rented_to"] = 0
			state.buildings[building_index]["rent_until_day"] = 0
			state.buildings[building_index]["rent_per_day"] = 0
		state.private_businesses.remove_at(business_index)
	# Remove requests that can no longer be fulfilled by the departed resident or their closed company.
	for request_index in range(state.get("business_requests", []).size() - 1, -1, -1):
		var request = state.business_requests[request_index]
		var request_business_id = int(request.get("business_id", 0))
		if int(request.get("citizen_id", 0)) == citizen_id or request_business_id in closed_business_ids:
			state.business_requests.remove_at(request_index)
	# Release employees from businesses that have just closed.
	if not closed_business_ids.is_empty():
		for citizen_index in range(state.get("citizens", []).size()):
			var citizen = state.citizens[citizen_index]
			if int(citizen.get("private_job_id", 0)) in closed_business_ids:
				citizen["private_job_id"] = 0
				state.citizens[citizen_index] = citizen
			report.append("کسب‌وکار خصوصی شهروند خارج‌شده تعطیل شد و کارکنان آن آزاد شدند.")
	state["business_requests"] = state.get("business_requests", [])
	engine.state = state

static func get_housing_capacity(engine):
	var state = engine.state
	var total = 0
	for building_index in range(state.get("buildings", []).size()):
		var building = state.buildings[building_index]
		var capacity = int(engine.BUILDINGS.get(str(building.get("id", "")), {}).get("capacity", 0))
		if capacity <= 0:
			continue
		# Housing without a connected road cannot receive or retain residents.
		if not CityConstructionSystem._is_building_road_connected(engine, building_index):
			continue
		total += capacity
	return total

static func _district_letter(engine, index):
	var state = engine.state
	var value = int(index) + 1
	var result = ""
	while value > 0:
		var remainder = (value - 1) % 26
		result = "ABCDEFGHIJKLMNOPQRSTUVWXYZ".substr(remainder, 1) + result
		value = int((value - 1) / 26)
	return result

static func get_district_display_name(engine, district_id):
	var target_id = str(district_id)
	for district in engine.state.get("districts", []):
		if str(district.get("id", "")) != target_id:
			continue
		var district_name = str(district.get("name", "")).strip_edges()
		if not district_name.is_empty() and not district_name.begins_with("محله "):
			return district_name
		return "محله بدون نام"
	return "محله ثبت‌نشده"

static func _find_district_index(engine, district_id):
	var state = engine.state
	for i in range(state.get("districts", []).size()):
		if str(state.districts[i].get("id", "")) == str(district_id):
			return i
	return -1

static func _is_house_building(engine, building_id):
	var state = engine.state
	return int(engine.BUILDINGS.get(str(building_id), {}).get("capacity", 0)) > 0

static func _district_building_group(engine, building_id):
	var id = str(building_id)
	if engine._is_house_building(id):
		return "residential"
	var category = str(engine.BUILDINGS.get(id, {}).get("category", ""))
	# Public services, transport, recreation, and storage/logistics support
	# are neighborhood services. Shops, markets, farms, and other local
	# businesses are commercial. Industrial-zone buildings are excluded
	# before this function is called.
	if category in ["خدمات شهری", "تفریح و فرهنگ", "حمل‌ونقل", "انبارها"]:
		return "service"
	return "commercial"

static func _district_can_accept(engine, district, building_id):
	var district_id = str(district.get("id", ""))
	var road_cells = engine.state.get("district_road_cells", {}).get(district_id, [])
	if road_cells is Array and not road_cells.is_empty():
		var district_index = -1
		for i in range(engine.state.get("districts", []).size()):
			if str(engine.state.districts[i].get("id", "")) == district_id:
				district_index = i
				break
		if district_index >= 0:
			var purchased_parcels = clampi(int(engine.state.get("land_owned", 10)) - int(engine.state.get("industrial_land_owned", 0)) - district_index * 50, 0, 50)
			var used_area = road_cells.size()
			for collection_name in ["buildings", "constructions", "private_businesses"]:
				for item in engine.state.get(collection_name, []):
					if str(item.get("district_id", "")) != district_id:
						continue
					if collection_name == "private_businesses" and bool(item.get("rented_municipal", false)):
						continue
					var item_id = str(item.get("building_id", item.get("id", "")))
					used_area += engine.get_land_size(item_id)
			if used_area + engine.get_land_size(str(building_id)) > purchased_parcels:
				return false
	var group = engine._district_building_group(building_id)
	match group:
		"residential":
			return int(district.get("residential_count", district.get("house_count", 0))) < engine.DISTRICT_RESIDENTIAL_LIMIT
		"service":
			return int(district.get("service_count", 0)) < engine.DISTRICT_SERVICE_LIMIT
		"commercial":
			return int(district.get("commercial_count", district.get("other_count", 0))) < engine.DISTRICT_COMMERCIAL_LIMIT
	return false

static func _assign_building_location(engine, building_id, preferred_district_id = ""):
	var state = engine.state
	var id = str(building_id)
	if id in engine.OUTSIDE_CITY_BUILDINGS:
		if not state.has("industrial_zone_name") or str(state.get("industrial_zone_name", "")).is_empty():
			state["industrial_zone_name"] = "شهرک صنعتی " + _pick_unused_district_name([])
		return {"zone":"industrial","district_id":"","district_name":str(state.get("industrial_zone_name", "شهر صنعتی"))}
	if typeof(state.get("districts", null)) != TYPE_ARRAY:
		state["districts"] = []
	var chosen_index = -1
	if str(preferred_district_id) != "":
		for i in range(state.districts.size()):
			if str(state.districts[i].get("id", "")) == str(preferred_district_id):
				if engine._district_can_accept(state.districts[i], id):
					chosen_index = i
				break
		if chosen_index < 0:
			return {}
	for i in range(state.districts.size()):
		if chosen_index >= 0:
			break
		if engine._district_can_accept(state.districts[i], id):
			chosen_index = i
			break
	if chosen_index < 0:
		var district_number = state.districts.size()
		var district_id = engine._district_letter(int(district_number / 50)) + str((district_number % 50) + 1)
		var used_names = state.get("_reserved_district_names", []).duplicate()
		for existing_district in state.districts:
			used_names.append(str(existing_district.get("name", "")))
		var district_name = _pick_unused_district_name(used_names)
		state.districts.append({"id":district_id,"name":district_name,"building_count":0,"residential_count":0,"service_count":0,"commercial_count":0,"house_count":0,"other_count":0,"emergency_count":0,"building_type_counts":{}})
		chosen_index = state.districts.size() - 1
	var district = state.districts[chosen_index]
	var group = engine._district_building_group(id)
	if group == "residential":
		district["residential_count"] = int(district.get("residential_count", 0)) + 1
		district["house_count"] = int(district.get("residential_count", 0))
	elif group == "service":
		district["service_count"] = int(district.get("service_count", 0)) + 1
	else:
		district["commercial_count"] = int(district.get("commercial_count", 0)) + 1
		district["other_count"] = int(district.get("commercial_count", 0))
	if group != "residential":
		var type_counts = district.get("building_type_counts", {})
		type_counts[id] = int(type_counts.get(id, 0)) + 1
		district["building_type_counts"] = type_counts
	district["emergency_count"] = 0
	district["building_count"] = int(district.get("residential_count", 0)) + int(district.get("service_count", 0)) + int(district.get("commercial_count", 0))
	state.districts[chosen_index] = district
	return {"zone":"district","district_id":str(district.id),"district_name":str(district.name)}

static func _ensure_building_locations(engine):
	var state = engine.state
	# Preserve generated names while rebuilding assignments; only legacy default labels are replaced.
	var preserved_names = {}
	var used_names = []
	for old_district in state.get("districts", []):
		var old_id = str(old_district.get("id", ""))
		var old_name = str(old_district.get("name", ""))
		if not old_id.is_empty() and not old_name.begins_with("محله "):
			preserved_names[old_id] = old_name
			used_names.append(old_name)
	state["_reserved_district_names"] = used_names.duplicate()
	state["districts"] = []
	for collection_name in ["buildings", "constructions", "private_businesses"]:
		var collection = state.get(collection_name, [])
		for i in range(collection.size()):
			var item = collection[i]
			if collection_name == "private_businesses" and bool(item.get("rented_municipal", false)):
				continue
			# Private business records use a numeric business id in `id`; their building type lives in `building_id`.
			var building_id = str(item.get("building_id", item.get("id", "")))
			var location = engine._assign_building_location(building_id)
			if str(location.get("zone", "")) == "district":
				var existing_name = str(preserved_names.get(str(location.get("district_id", "")), ""))
				if not existing_name.is_empty():
					for rebuilt_district in state.districts:
						if str(rebuilt_district.get("id", "")) == str(location.get("district_id", "")):
							location["district_name"] = existing_name
							rebuilt_district["name"] = existing_name
							break
			for key in location.keys():
				item[key] = location[key]
			collection[i] = item
		state[collection_name] = collection
	state.erase("_reserved_district_names")
	# Preserve industrial land already occupied in older saves.
	if not state.has("industrial_land_owned"):
		var legacy_industrial_land = 0
		for industrial_collection_name in ["buildings", "constructions", "private_businesses"]:
			for industrial_item in state.get(industrial_collection_name, []):
				if bool(industrial_item.get("rented_municipal", false)):
					continue
				if str(industrial_item.get("zone", "")) == "industrial":
					var industrial_id = str(industrial_item.get("building_id", industrial_item.get("id", "")))
					legacy_industrial_land += engine.get_land_size(industrial_id)
		state["industrial_land_owned"] = mini(50, legacy_industrial_land)

static func get_districts_overview(engine):
	var state = engine.state
	engine._ensure_building_locations()
	var result = []
	for district in state.get("districts", []):
		var names = []
		for building in state.get("buildings", []):
			if str(building.get("district_id", "")) == str(district.get("id", "")):
				names.append(str(engine.BUILDINGS.get(str(building.get("id", "")), {}).get("name", "ساختمان")))
		for construction in state.get("constructions", []):
			if str(construction.get("district_id", "")) == str(district.get("id", "")):
				names.append(str(engine.BUILDINGS.get(str(construction.get("id", "")), {}).get("name", "پروژه در حال ساخت"))+" (در حال ساخت)")
		for business in state.get("private_businesses", []):
			if bool(business.get("rented_municipal", false)):
				continue
			if str(business.get("district_id", "")) == str(district.get("id", "")):
				names.append(str(business.get("name", engine.BUILDINGS.get(str(business.get("building_id", "")), {}).get("name", "کسب‌وکار"))))
		var row = district.duplicate(true)
		row["building_names"] = names
		row["building_count"] = names.size()
		result.append(row)
	var industrial_names = []
	for building in state.get("buildings", []):
		if str(building.get("zone", "")) == "industrial":
			industrial_names.append(str(engine.BUILDINGS.get(str(building.get("id", "")), {}).get("name", "ساختمان")))
	for construction in state.get("constructions", []):
		if str(construction.get("zone", "")) == "industrial":
			industrial_names.append(str(engine.BUILDINGS.get(str(construction.get("id", "")), {}).get("name", "ساختمان"))+" (در حال ساخت)")
	for business in state.get("private_businesses", []):
		if bool(business.get("rented_municipal", false)):
			continue
		if str(business.get("zone", "")) == "industrial":
			industrial_names.append(str(business.get("name", "کسب‌وکار خصوصی")))
	return {"districts":result,"industrial_buildings":industrial_names,"district_count":result.size()}

static func get_district_capacity_summary(engine, district_id):
	var state = engine.state
	engine._ensure_building_locations()
	for district in state.get("districts", []):
		if str(district.get("id", "")) == str(district_id):
			return {
				"residential_count": int(district.get("residential_count", district.get("house_count", 0))),
				"service_count": int(district.get("service_count", 0)),
				"commercial_count": int(district.get("commercial_count", district.get("other_count", 0))),
				"building_count": int(district.get("building_count", 0)),
				"house_count": int(district.get("residential_count", district.get("house_count", 0))),
				"other_count": int(district.get("commercial_count", district.get("other_count", 0))),
				"emergency_count": 0,
				"building_type_counts": district.get("building_type_counts", {}).duplicate(true)
			}
	return {"residential_count":0,"service_count":0,"commercial_count":0,"building_count":0,"house_count":0,"other_count":0,"emergency_count":0,"building_type_counts":{}}
