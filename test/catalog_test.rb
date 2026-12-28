# frozen_string_literal: true

require "test_helper"

# The synths and effects from SunVox: finding them by name, their controls, and their notes.
class CatalogTest < Minitest::Test
  include Negasonic

  def message_from(&) = assert_raises(SongError, &).message

  def test_lists_synths_and_effects_by_name
    assert_equal %w[FM Reverb], [SYNTHS.fetch(:fm).type, EFFECTS.fetch(:reverb).type]
  end

  def test_synths_can_have_short_names
    assert_same SYNTHS.fetch(:analog_generator), SYNTHS.fetch(:analog)
    assert_same SYNTHS.fetch(:drum_synth), SYNTHS.fetch(:drums)
  end

  def test_a_control_knows_its_limits
    wet = EFFECTS.fetch(:reverb).controls.fetch(:wet)

    assert_equal [1, 40, 80], [wet.index, wet.default, wet.check(80.2)]
    assert_equal("wet must be a number from 0 to 256, not 999", message_from { wet.check(999) })
    assert_equal('wet must be a number from 0 to 256, not "loud"', message_from { wet.check("loud") })
  end

  def test_what_is_on_or_off_also_takes_true_and_false
    freeze, wet = EFFECTS.fetch(:reverb).controls.values_at(:freeze, :wet)

    assert_equal([1, 0, 1, 0], [true, false, 1, 0].map { |value| freeze.check(value) })
    assert_equal("wet must be a number from 0 to 256, not true", message_from { wet.check(true) })
  end

  def test_a_synth_turns_notes_into_sunvox_notes
    assert_equal 61, SYNTHS.fetch(:fm).sunvox_note(:c4)
    assert_equal 37, SYNTHS.fetch(:analog).sunvox_note(60)
  end

  def test_the_drum_synth_knows_its_drums
    drums = SYNTHS.fetch(:drums)

    assert_equal [25, 46, 30], [drums.sunvox_note(:kick), drums.sunvox_note(:snare), drums.sunvox_note(30)]
  end

  def test_a_device_is_a_module_with_settings
    device = EFFECTS.fetch(:reverb).with({ wet: 80 })

    assert_equal :reverb, device.name
    assert_equal [[1, 80]], device.changes_from(EFFECTS.fetch(:reverb).with({}))
  end
end
