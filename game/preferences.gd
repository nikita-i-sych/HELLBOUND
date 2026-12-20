extends RefCounted

var file="user://preferences.cfg"
var show_fps=false
var fullscreen=false
var volume=80
var shake=80
var numbers=true

func restore():
	var cfg=ConfigFile.new()
	if FileAccess.file_exists(file) and cfg.load(file)==OK:
		for key in ["show_fps","fullscreen","volume","shake","numbers"]:
			var v=cfg.get_value("local",key,get(key))
			if typeof(v)==typeof(get(key)): set(key,v)
	apply(false)

func apply(save=true):
	volume=clampi(volume,0,100)
	shake=clampi(shake,0,100)
	AudioServer.set_bus_mute(0,volume==0)
	AudioServer.set_bus_volume_db(0,linear_to_db(maxf(.001,volume*.01)))
	if DisplayServer.get_name()!="headless":
		var desired=DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
		if fullscreen!=(DisplayServer.window_get_mode() in [DisplayServer.WINDOW_MODE_FULLSCREEN,DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN]):
			DisplayServer.window_set_mode(desired)
	if not save or file.is_empty(): return
	var cfg=ConfigFile.new()
	for key in ["show_fps","fullscreen","volume","shake","numbers"]:
		cfg.set_value("local",key,get(key))
	if cfg.save(file)!=OK: push_warning("Не удалось сохранить настройки")
