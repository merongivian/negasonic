# frozen_string_literal: true

require "test_helper"

# Notes between the keys of a piano: 60.5 is between :c4 and :cs4.
class MicrotonesTest < Minitest::Test
  include SongHelpers

  def pitches(code) = notes(code).map(&:last)

  def test_a_note_between_two_keys
    assert_equal [37, 37.5, 38], pitches("play 60, 60.5, 61")
    assert_equal [61.5], pitches("with_synth(:fm) { play 60.5 }")
  end

  # SunVox has 256 places in each semitone.
  def test_as_fine_as_sunvox
    assert_equal [37.30078125, 37], pitches("play 60.3, 60.0001")
    assert_instance_of Integer, pitches("play 60.0").first
  end

  def test_moving_notes
    assert_equal [37.5, 41.5], pitches("play [60, 64] + 0.5")
    assert_equal [36.5, 41], pitches("play [60.5, 65] - 1")
    assert_equal [37.5, 39.5], pitches("play(:c4, :d4) { every(cycle: 1) { it + 0.5 } }")
    assert_equal [37, 37.5, 38], pitches("play(60) { it.repeat(3) { it + 0.5 } }")
  end

  def test_drums_stay
    assert_equal pitches("with_synth(:drums) { play :kick }"), pitches("with_synth(:drums) { play [:kick] + 0.5 }")
  end

  def test_scales_with_them
    assert_equal [39, 40.5, 42, 44, 46, 47, 49, 51], pitches("play scale(:d4, :bayati)")
    assert_equal [37, 37.5, 38], pitches("play scale(:c4, :quarter_tones).first(3)")
    assert_equal [37, 39.30078125, 41.80078125, 44.30078125, 46.6015625, 49], pitches("play scale(:c4, :slendro)")
  end

  # From their first note to the same one an octave higher.
  def test_every_scale_of_them_fills_an_octave
    Negasonic::NotesGeneration::Microtones::SCALES.each do |name, steps|
      assert_equal [0, steps.sort.uniq], [steps.first, steps], name
      assert_equal [37, 49], pitches("play scale(:c4, :#{name})").values_at(0, -1), name
      assert_operator steps.last, :<, 12, name
    end
  end

  def test_a_scale_of_the_song
    assert_equal pitches("play scale(:d4, :bayati)"), pitches("play scale(:d4, semitones: [0, 1.5, 3, 5, 7, 8, 10])")
    assert_equal [37, 38.5, 49, 50.5, 61], pitches("play scale(:c4, semitones: [0, 1.5], num_octaves: 2)")
    assert_equal [37, 49], pitches("play scale(:c4, semitones: [0])")
  end

  def test_along_the_scale
    assert_equal [40.5, 42, 44], pitches("play scale(:d4, :bayati).first(3).up(1)")
    assert_equal [39, 40.5, 42], pitches("play scale(:d4, :bayati).first(3).up(1).down(1)")
    assert_equal [37.5, 38], pitches("play(scale(:c4, :quarter_tones).first(2)) { every(cycle: 1) { it.up(1) } }")
    assert_equal [51, 52.5], pitches("play scale(:d4, semitones: [0, 1.5, 3]).first(2).up(3)")
    assert_equal [41, 42.5], pitches("play (scale(:d4, :bayati) + 0.5).first(2).up(1)")
  end

  def test_a_note_goes_to_the_closest_one_of_the_scale
    assert_equal [42], pitches("play [63.4].up(1, scale: scale(:d4, :bayati))")
    assert_equal [40.5], pitches("play [63].up(0, scale: [:d4, 63.5])")
    assert_equal [42], pitches("play [64.25].up(0, scale: [63.5, 65])") # the higher one of two
  end

  # In hundredths of a semitone.
  def test_their_names
    cards = run!("cycle(:punchcard) { play 60, 60.5, 62.3, 59.75 }")[:punchcard][:cards]
    names = cards.first[:notes].map { |note| note[:name] }

    assert_equal %w[c4 c4+50 d4+30 b3+75], names
    assert_equal "The note c4+50 +100 is out of range for analog_generator",
                 error_from("play(60.5) { it + 100 }")[:error]
  end

  NUMBERS = "semitones goes from 0 up to 12, from low to high, such as semitones: [0, 1.5, 3, 5, 7, 8, 10]"

  def test_mistakes
    ["[]", "[1, 2]", "[0, 2, 1]", "[0, 2, 2]", "[0, 12]", "[0, -1]", "[0, :c4]", "3", "0..3"].each do |wrong|
      assert_equal NUMBERS, error_from("play scale(:c4, semitones: #{wrong})")[:error], wrong
    end
    [":c4", ":c4, :major, semitones: [0, 2]"].each do |wrong|
      assert_equal "scale takes a name or semitones, such as scale(:c4, :major)",
                   error_from("play scale(#{wrong})")[:error]
    end
  end
end
