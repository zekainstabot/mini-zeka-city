extends RefCounted

# Retired city records and long-term project panels were removed.
static func build(owner, s):
	owner._add_progress_missions_tabs("progress")
	owner._add_label("پیشرفت شهر را از بخش مأموریت‌ها و رتبه‌بندی دنبال کن.", 16)
