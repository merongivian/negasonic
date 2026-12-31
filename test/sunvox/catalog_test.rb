# frozen_string_literal: true

require "test_helper"

# The synths and effects from SunVox: finding them by name, their controls, and their notes.
class CatalogTest < Minitest::Test
  include Negasonic
  include Negasonic::Sunvox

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

  def test_values_can_have_sunvox_names
    waveform = SYNTHS.fetch(:generator).controls.fetch(:waveform)

    assert_equal %i[triangle saw square noise drawn sin hsin asin psin], waveform.names
    assert_equal([1, 1, 5], [:saw, 1, :sin].map { |value| waveform.check(value) })
  end

  def test_names_belong_to_their_own_module
    assert_equal %i[lp hp bp notch], names(EFFECTS[:filter], :type)
    assert_equal %i[amplitude panning], names(EFFECTS[:lfo], :type)
    assert_equal %i[stereo mono], names(SYNTHS[:generator], :mode)
    assert_equal %i[hq hq_mono lq lq_mono], names(EFFECTS[:reverb], :mode)
  end

  def names(unit, control) = unit.controls.fetch(control).names

  def test_every_value_has_a_name_of_its_own_that_a_song_can_write
    assert_operator named_controls.size, :>, 90
    named_controls.each do |control|
      assert_equal control.range.to_a, control.names.map { |name| control.check(name) }, control.name
      assert_empty control.names.grep_v(/\A[a-z]\w*\z/), control.name
    end
  end

  def named_controls
    controls = [*SYNTHS.values, *EFFECTS.values].flat_map { |one| one.controls.values }
    controls.reject { |control| control.names.empty? }
  end

  def test_a_name_from_a_list_of_the_song
    assert_equal 1, SYNTHS.fetch(:generator).controls.fetch(:waveform).check(Code::WrittenNote.new(:saw, []))
  end

  def test_an_unknown_name_shows_the_ones_there_are
    vowel = EFFECTS.fetch(:vocal_filter).controls.fetch(:vowel1)

    [:y, 1.5].each do |wrong|
      message = message_from { vowel.check(wrong) }

      assert_equal "vowel1 must be :a, :e, :i, :o, :u or a number from 0 to 4, not #{wrong.inspect}", message
    end
  end

  def test_what_can_be_on_or_off_also_takes_true_and_false
    freeze, wet, filter = EFFECTS.fetch(:reverb).controls.values_at(:freeze, :wet, :all_pass_filter)

    assert_equal([1, 0, 1, 0, 1, 0], [true, false, 1, 0, :on, :off].map { |value| freeze.check(value) })
    assert_equal([1, 0, 2], [true, false, :on_improved].map { |value| filter.check(value) })
    assert_equal("freeze must be true, false, 1 or 0, not 0.5", message_from { freeze.check(0.5) })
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

  # SunVox's own is 0, which cuts the wave at the end of each note, and that clicks.
  def test_the_generator_ends_its_notes_without_a_click
    release = SYNTHS.fetch(:generator).controls.fetch(:release)

    assert_equal [5, 0], [release.default, release.check(0)]
  end

  def test_a_device_is_a_unit_with_settings
    device = EFFECTS.fetch(:reverb).with({ wet: 80 })

    assert_equal :reverb, device.name
    assert_equal [[1, 80]], device.changes_from(EFFECTS.fetch(:reverb).with({}))
  end
end
