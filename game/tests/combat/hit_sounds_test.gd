extends GdUnitTestSuite
## Criterion 6 of docs/specs/009-audio.md: which sounds belong to which outcome.

const R = Defender.Result
const I = HitSounds.Impact
const V = HitSounds.Voice


@warning_ignore("unused_parameter")
func test_every_outcome_has_exactly_its_own_sounds(result: R, dead: bool, impact: I, voice: V, test_parameters: Array = [
	[R.HURT, false, I.ARMOR, V.GRUNT],
	[R.HURT, true, I.ARMOR, V.LAST_BREATH],
	[R.BLOCKED, false, I.BLOCK, V.NONE],
	[R.PARRIED, false, I.PARRY, V.NONE],
	[R.GUARD_BROKEN, false, I.GUARD_BREAK, V.NONE],
	[R.EVADED, false, I.NONE, V.NONE],
]) -> void:
	assert_int(HitSounds.of_defence(result)).is_equal(impact)
	assert_int(HitSounds.voice(result, dead)).is_equal(voice)


func test_a_riposte_sounds_different_from_a_hit() -> void:
	assert_int(HitSounds.of_hit(false)).is_equal(I.BONE)
	assert_int(HitSounds.of_hit(true)).is_equal(I.STAB)
