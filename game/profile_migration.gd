extends RefCounted

# A project rename changes Godot's user:// directory. Only import known data,
# never logs or screenshots. The marker prevents a forgotten party reappearing.
const FILES=["attempt.txt","oath.txt","preferences.cfg","party.cfg"]
const MARKER=".profile-imported"

static func run():
	var current=OS.get_user_data_dir()
	var previous=current.get_base_dir().path_join("Прах и Клятва")
	if not migrate(previous,current):
		push_warning("Не удалось перенести все данные профиля. Повторим при следующем запуске.")

static func migrate(previous:String,current:String)->bool:
	var marker=current.path_join(MARKER)
	if FileAccess.file_exists(marker) or not DirAccess.dir_exists_absolute(previous): return true
	for name in FILES:
		var source=previous.path_join(name)
		var dest=current.path_join(name)
		if FileAccess.file_exists(dest) or not FileAccess.file_exists(source): continue
		var tmp=dest+".importing"
		if DirAccess.copy_absolute(source,tmp)!=OK: return false
		if DirAccess.rename_absolute(tmp,dest)!=OK: return false
	var done=FileAccess.open(marker,FileAccess.WRITE)
	if done==null: return false
	done.store_line("1")
	done.close()
	return true