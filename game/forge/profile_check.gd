extends SceneTree

const Migration=preload("res://profile_migration.gd")
var failures=0

func check(ok,message):
	if not ok:
		failures+=1
		push_error(message)

func _init():
	check(ProjectSettings.get_setting("application/config/name")=="HELLBOUND","Application title")
	var scratch=OS.get_user_data_dir().path_join("migration-qa-"+str(Time.get_ticks_usec()))
	var from_dir=scratch.path_join("previous")
	var to_dir=scratch.path_join("new")
	DirAccess.make_dir_recursive_absolute(from_dir)
	DirAccess.make_dir_recursive_absolute(to_dir)
	for name in Migration.FILES:
		var file=FileAccess.open(from_dir.path_join(name),FileAccess.WRITE)
		file.store_string("fixture-"+name)
		file.close()
	var prefs=FileAccess.open(to_dir.path_join("preferences.cfg"),FileAccess.WRITE)
	prefs.store_string("current")
	prefs.close()
	check(Migration.migrate(from_dir,to_dir),"Import profile")
	for name in Migration.FILES:
		var expected="current" if name=="preferences.cfg" else "fixture-"+name
		check(FileAccess.get_file_as_string(to_dir.path_join(name))==expected,"Profile file "+name)
		check(FileAccess.get_file_as_string(from_dir.path_join(name))=="fixture-"+name,"Source untouched "+name)
	DirAccess.remove_absolute(to_dir.path_join("party.cfg"))
	check(Migration.migrate(from_dir,to_dir) and not FileAccess.file_exists(to_dir.path_join("party.cfg")),"Do not rejoin after an explicit leave")
	for folder in [from_dir,to_dir]:
		for name in Migration.FILES+[Migration.MARKER]:
			if FileAccess.file_exists(folder.path_join(name)): DirAccess.remove_absolute(folder.path_join(name))
		DirAccess.remove_absolute(folder)
	DirAccess.remove_absolute(scratch)
	print("HELLBOUND profile test failures ",failures)
	quit(failures)