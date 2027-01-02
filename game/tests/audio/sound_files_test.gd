extends GdUnitTestSuite
## Criteria 16 and 17 of docs/specs/009-audio.md, and that every agreed sound has its files.

const FOLDER: String = "res://assets/audio"
const ALLOWED: Array[String] = ["CC0 1.0"]
const MAX_BYTES: int = 40 * 1000 * 1000
## -1 dBFS.
const MAX_PEAK: float = 0.8913
## Sounds heard all the time need at least four variants.
const COMMON: Array[String] = [
	"player/step_run", "player/step_sprint", "player/swing_light", "player/swing_heavy", "player/hit_bone",
	"player/hit_armor", "player/block", "skeleton/step", "skeleton/swing", "skeleton/swing_big",
]
const OTHERS: Array[String] = [
	"player/roll", "player/stab", "player/parry", "player/guard_break", "player/grunt", "player/last_breath",
	"skeleton/stagger", "skeleton/collapse", "crypt/drip", "crypt/chain", "crypt/stones", "crypt/bell",
]
const LOOPS: Array[String] = ["player/panting.ogg", "crypt/air.ogg", "crypt/torch.ogg"]


func test_every_sound_file_has_an_allowed_licence() -> void:
	assert_array(_files()).is_not_empty()
	assert_array(_licence_problems(_files(), FileAccess.get_file_as_string(FOLDER + "/LICENSES.md"))).is_empty()


func test_a_missing_or_forbidden_licence_is_reported_by_name() -> void:
	var list: String = "| Made | From |\n|---|---|\n| a/step_?.wav | Good |\n| a/song.ogg | Good; Bad |\n| a/lost.wav | Nowhere |\n" \
		+ "## Sources\n| Good | Someone | CC0 1.0 | https://x |\n| Bad | Other | CC-BY 4.0 | https://y |\n"
	assert_array(_licence_problems(["a/step_1.wav"], list)).is_empty()
	assert_array(_licence_problems(["a/steps_1.wav"], list)).is_equal(["a/steps_1.wav is not listed"])
	# The row of a shorter name must not cover a longer one.
	assert_array(_licence_problems(["a/step_big_1.wav"], list)).is_equal(["a/step_big_1.wav is not listed"])
	assert_array(_licence_problems(["a/song.ogg"], list)).is_equal(["a/song.ogg: licence of Bad is CC-BY 4.0"])
	assert_array(_licence_problems(["a/lost.wav"], list)).is_equal(["a/lost.wav: unknown source Nowhere"])


func test_no_file_is_louder_than_the_limit() -> void:
	for file: String in _files():
		var peak: float = _peak(FOLDER + "/" + file)
		# Silence would mean that the file is broken, or that it was not measured.
		assert_float(peak).override_failure_message("%s peaks at %.3f" % [file, peak]).is_between(0.1, MAX_PEAK)


func test_all_files_together_stay_small() -> void:
	var total: int = 0
	for file: String in _files():
		total += FileAccess.get_file_as_bytes(FOLDER + "/" + file).size()
	assert_int(total).is_between(1, MAX_BYTES)


func test_every_agreed_sound_is_there_with_enough_variants() -> void:
	var files: Array[String] = _files()
	for sound: String in COMMON + OTHERS:
		var count: int = files.filter(func(file: String) -> bool: return file.match(sound + "_?.wav")).size()
		assert_int(count).override_failure_message("%s has %d variants" % [sound, count]).is_greater_equal(4 if sound in COMMON else 1)
	for loop: String in LOOPS:
		var stream: AudioStreamOggVorbis = load(FOLDER + "/" + loop)
		assert_bool(stream.loop).override_failure_message("%s does not loop" % loop).is_true()


func test_capital_letters_do_not_hide_a_file() -> void:
	assert_bool(_is_sound("hit.WAV")).is_true()
	assert_bool(_is_sound("hit.wav.import")).is_false()


## The air of the crypt is only a bed, so single knocks or drips in it would repeat with every loop.
func test_nothing_stands_out_of_the_air() -> void:
	var peak: float = 0.0
	var squares: float = 0.0
	var frames: PackedVector2Array = _frames(FOLDER + "/crypt/air.ogg")
	for frame: Vector2 in frames:
		peak = maxf(peak, maxf(absf(frame.x), absf(frame.y)))
		squares += frame.length_squared() / 2.0
	assert_float(peak / sqrt(squares / frames.size())).is_less(8.0)


## Otherwise the grunt would come noticeably later than the wound.
func test_grunts_begin_at_once() -> void:
	for file: String in _files("player"):
		if not file.match("player/grunt_?.wav"):
			continue
		var loud: float = 0.0
		for frame: Vector2 in _frames(FOLDER + "/" + file).slice(0, roundi(AudioServer.get_mix_rate() * 0.05)):
			loud = maxf(loud, absf(frame.x))
		assert_float(loud).override_failure_message("%s starts too quietly" % file).is_greater(0.25)


func _is_sound(file: String) -> bool:
	return file.get_extension().to_lower() in ["wav", "ogg", "mp3"]


## Paths relative to the folder.
func _files(folder: String = "") -> Array[String]:
	var found: Array[String] = []
	var path: String = FOLDER.path_join(folder)
	for file: String in DirAccess.get_files_at(path):
		if _is_sound(file):
			found.append(folder.path_join(file))
	for inner: String in DirAccess.get_directories_at(path):
		found.append_array(_files(folder.path_join(inner)))
	return found


func _licence_problems(files: Array[String], list: String) -> Array[String]:
	var made_from: Dictionary[String, String] = {}
	var licences: Dictionary[String, String] = {}
	for line: String in list.split("\n"):
		var cells: PackedStringArray = line.strip_edges().trim_prefix("|").trim_suffix("|").split("|")
		if cells.size() == 2:
			made_from[cells[0].strip_edges()] = cells[1].strip_edges()
		elif cells.size() == 4:
			licences[cells[0].strip_edges()] = cells[2].strip_edges()
	var problems: Array[String] = []
	for file: String in files:
		var rows: Array[String] = made_from.keys().filter(func(pattern: String) -> bool: return file.match(pattern))
		if rows.is_empty():
			problems.append("%s is not listed" % file)
			continue
		for source: String in made_from[rows[0]].split("; "):
			if not licences.has(source):
				problems.append("%s: unknown source %s" % [file, source])
			elif licences[source] not in ALLOWED:
				problems.append("%s: licence of %s is %s" % [file, source, licences[source]])
	return problems


func _peak(path: String) -> float:
	var peak: float = 0.0
	for frame: Vector2 in _frames(path):
		peak = maxf(peak, maxf(absf(frame.x), absf(frame.y)))
	return peak


func _frames(path: String) -> PackedVector2Array:
	var stream: AudioStream = null
	if path.get_extension().to_lower() == "wav":
		stream = AudioStreamWAV.load_from_file(path)
	else:
		stream = AudioStreamOggVorbis.load_from_file(path)
	var playback: AudioStreamPlayback = stream.instantiate_playback()
	playback.start()
	var frames: PackedVector2Array = []
	var left: int = ceili(stream.get_length() * AudioServer.get_mix_rate())
	while left > 0:
		frames.append_array(playback.mix_audio(1.0, mini(left, 16384)))
		left -= 16384
	return frames
