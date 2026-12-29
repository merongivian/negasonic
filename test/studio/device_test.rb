# frozen_string_literal: true

require "test_helper"

# A synth or effect with the settings of a song.
class DeviceTest < Minitest::Test
  include Negasonic
  include Negasonic::Sunvox

  WET = 1 # SunVox's number for the reverb's wet

  def reverb = EFFECTS.fetch(:reverb).with({ wet: 80 })

  def test_a_copy_with_other_settings_leaves_the_first_one_as_it_was
    first = reverb
    copy = first.with({ wet: 20 })

    assert_equal [80, 20], [first.values[WET], copy.values[WET]]
    assert_equal [[WET, 20]], copy.changes_from(first)
  end

  def test_a_copy_inside_an_effect_leaves_the_first_one_outside
    synth = SYNTHS.fetch(:fm).with
    copy = synth.into(first = reverb)

    assert_nil synth.inside
    assert_same first, copy.inside
    assert_empty copy.changes_from(synth)
  end

  def test_its_volume
    { 0 => 0, 50 => 128, 100 => 256, 400 => 1024 }.each do |percent, value|
      assert_equal value, SYNTHS.fetch(:fm).with(volume: percent).values[:volume]
    end
  end

  def test_a_volume_out_of_range
    [-1, 401, "loud"].each do |volume|
      error = assert_raises(SongError) { SYNTHS.fetch(:fm).with(volume: volume) }

      assert_equal "volume must be from 0 to 400 (100 is normal)", error.message
    end
  end

  def test_it_answers_for_its_synth
    synth = SYNTHS.fetch(:fm).with

    assert_equal [:fm, "FM", 61, "c4"], [synth.name, synth.type, synth.sunvox_note(60), synth.note_name(61)]
  end
end
