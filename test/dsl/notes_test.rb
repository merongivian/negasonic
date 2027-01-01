# frozen_string_literal: true

require "test_helper"

# Note names, scales, chords and drums, and the SunVox notes they become.
class NotesTest < Minitest::Test
  include SongHelpers

  def test_note_names = assert_equal([37, 38, 37, 25], pitches("play :c4; play 'Cs4'; play :c; play :c3"))
  def test_scale = assert_equal([37, 39, 41, 42, 44, 46, 48, 49], pitches("play scale(:c, :major)"))
  def test_chord = assert_equal([39, 42, 46], pitches("play chord(:d, :minor)"))
  def test_seventh_chord = assert_equal([37, 41, 44, 48], pitches("play chord(:c, :maj7)"))
  def test_altered_ninth_chord = assert_equal([37, 41, 45, 47, 51], pitches("play chord(:c, '9+5')"))
  def test_minor_altered_ninth_chord = assert_equal([37, 40, 45, 47, 51], pitches("play chord(:c, 'm9+5')"))

  def test_lydian_dominant_scale
    assert_equal([37, 39, 41, 43, 44, 46, 47, 49], pitches("play scale(:c, :lydian_dominant)"))
  end

  def test_chord_degree_high_in_the_scale_has_all_its_notes
    assert_equal([56, 60, 63, 66], pitches("play chord_degree(:xii, :c4, :major, 4)"))
  end

  def test_chord_degree_can_be_text = assert_equal([42, 46, 49], pitches("play chord_degree('IV', :c4, :major, 3)"))

  def test_scales_are_plain_lists = assert_equal([49, 48], pitches("play scale(:c, :major).reverse.first(2)"))
  def test_scale_inside_a_synth = assert_equal(8, pitches("synth(:fm) { play scale(:c, :major) }").size)

  def test_drum_names
    assert_equal([25, 28, 43, 79, 46],
                 pitches("synth(:drums) { play :kick, :tom, :hat, :open_hat, :snare }"))
  end

  # Measured from SunVox: these notes all sound at 261 Hz.
  def test_middle_c_is_the_same_pitch_on_every_synth
    { analog: 37, generator: 37, fm: 61, fmx: 49 }.each do |synth, note|
      assert_equal [note], pitches("synth(:#{synth}) { play 60 }"), synth
    end
  end

  def test_rejects_unknown_notes = assert_match(/\AInvalid note: :h9/, error_from("play :h9")[:error])

  def test_rejects_what_is_not_a_note
    assert_equal "I can't play true", error_from("play true")[:error]
  end

  def test_rejects_notes_out_of_range
    assert_equal "Note 500 is out of range for analog_generator", error_from("play 500")[:error]
  end

  def test_suggests_a_drum
    [":snar", ":c4", '"kick"', "60.5"].each do |note|
      assert_equal "I can't play #{note} on the drums. They have: :kick, :tom, :hat, :open_hat, :snare",
                   error_from("synth(:drums) { play #{note} }")[:error]
    end
  end

  def test_drums_need_their_synth
    assert_equal "I can't play :kick on fm, because it's a drum. Write it like this: synth(:drums) { play :kick }",
                 error_from("synth(:fm) { play :kick }")[:error]
  end
end
