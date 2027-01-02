extends GdUnitTestSuite
## Criterion 10 of docs/specs/009-audio.md with the real crypt, without playing anything.

const CRYPT: ZoneSounds = preload("res://assets/zones/gothic_crypt_sounds.tres")
const STEP: float = 1.0 / 60.0


func test_ten_minutes_in_the_crypt(random_seed: int, test_parameters: Array = [[1], [2], [3]]) -> void:
	var distant: DistantSounds = DistantSounds.new(CRYPT, _random(random_seed))
	var gap: float = 0.0
	var count: int = 0
	for i: int in 600 * 60:
		gap += STEP
		if not distant.advance(STEP):
			continue
		# It comes in the first step after its time.
		assert_float(gap).is_between(8.0 - 0.001, 20.0 + STEP + 0.001)
		assert_float(distant.offset.length()).is_between(10.0 - 0.001, 25.0 + 0.001)
		assert_float(distant.offset.y).is_greater_equal(-0.001)
		assert_bool(distant.sound in CRYPT.distant).is_true()
		gap = 0.0
		count += 1
	assert_int(count).is_between(30, 75)


func test_the_sounds_come_from_everywhere_and_the_bell_rarely() -> void:
	var distant: DistantSounds = DistantSounds.new(CRYPT, _random(5))
	var quarters: Dictionary[Vector2, bool] = {}
	var counts: Dictionary[String, int] = {}
	for i: int in 2000:
		distant.advance(1000.0)
		quarters[Vector2(signf(distant.offset.x), signf(distant.offset.z))] = true
		var name: String = distant.sound.resource_path.get_file().get_basename()
		counts[name] = counts.get(name, 0) + 1
	assert_int(quarters.size()).is_equal(4)
	assert_array(counts.keys()).contains_exactly_in_any_order(["crypt_drip", "crypt_chain", "crypt_stones", "crypt_bell"])
	assert_int(counts["crypt_bell"]).is_between(1, 120)


## The player may trust that steps, bones and weapons are always real enemies.
func test_no_far_sound_could_be_an_enemy() -> void:
	for sounds: SoundSet in CRYPT.distant:
		for variant: AudioStream in sounds.variants:
			assert_str(variant.resource_path).starts_with("res://assets/audio/crypt/")
	var list: String = FileAccess.get_file_as_string("res://assets/audio/LICENSES.md")
	for line: String in list.split("\n"):
		if line.begins_with("| crypt/"):
			for source: String in ["Footsteps", "Bone", "Bones", "Sword", "Weapon", "Shield"]:
				assert_str(line).not_contains(source)


func test_a_restart_waits_again_and_a_zone_may_have_no_far_sounds() -> void:
	var distant: DistantSounds = DistantSounds.new(CRYPT, _random(1))
	for i: int in 100:
		assert_bool(distant.advance(7.9)).is_false()
		distant.restart()
	assert_bool(DistantSounds.new(ZoneSounds.new()).advance(1000.0)).is_false()


func _random(random_seed: int) -> RandomNumberGenerator:
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = random_seed
	return random
