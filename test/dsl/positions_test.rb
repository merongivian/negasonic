# frozen_string_literal: true

require "test_helper"

# Numbers that are positions in a scale: scale(:c4, :major) { play 1, 2, 3 } is c4 d4 e4
class PositionsTest < Minitest::Test
  include SongHelpers

  def assert_same(song, other) = assert_equal(notes(other, cycles: 4), notes(song, cycles: 4), song)
  def in_c(code) = "scale(:c4, :major) { #{code} }"

  def test_numbers_are_positions
    assert_same in_c("play 1, 2, 3"), "play :c4, :d4, :e4"
    assert_same in_c("play 5, [6, 8]; play stack(1, 3, 5)"), "play :g4, [:a4, :c5]; play stack(:c4, :e4, :g4)"
    assert_same "scale(:a3, :minor_pentatonic) { play 1, 5, 6, 11 }", "play :a3, :g4, :a4, :a5"
  end

  def test_below_the_first_one
    assert_same in_c("play -1, -2, -7, -8"), "play :b3, :a3, :c3, :b2"
  end

  def test_rests_holds_and_names_stay
    assert_same in_c("play 1, 0, :r, :h, :fs4"), "play :c4, :r, :r, :h, :fs4"
  end

  def test_the_option_of_play
    assert_same "play 1, 2, 3, scale: [:c4, :major]", "play :c4, :d4, :e4"
    assert_same "play 1, 2, scale: [:c, :major]; play 60", "play :c4, :d4; play :c4"
    assert_same in_c("play 1, 3, scale: [:a3, :minor]; play 1"), "play :a3, :c4; play :c4"
  end

  def test_a_list_of_notes_is_a_scale_too
    assert_same "play 1, 4, 5, scale: chord(:a3, :m7)", "play :a3, :g4, :a4"
    assert_same "play 1, 4, 5, scale: [:c4, :e4, :g4]", "play :c4, :c5, :e5"
    assert_same "play 1, 8, 9, scale: scale(:c4, :major)", "play :c4, :c5, :d5"
  end

  def test_the_same_phrase_in_two_scales
    riff = "riff = phrase { play 1, 3; play 5 }\n"

    assert_same "#{riff}scale(:c4, :major) { play riff }", "play :c4, :e4; play :g4"
    assert_same "#{riff}scale(:a3, :minor) { play(riff).reverse }", "play :e4; play :a3, :c4"
    assert_same "#{riff}play riff, scale: [:a3, :minor]", "play :a3, :c4; play :e4"
    assert_same "riff = phrase { #{in_c('play 1, 3')} }\nscale(:a3, :minor) { play riff }", "play :c4, :e4"
  end

  def test_up_moves_along_the_scale
    assert_same in_c("play(1, 2, 3).up(1)"), "play :d4, :e4, :f4"
    assert_same in_c("up(2) { play 1, 2 }"), "play :e4, :f4"
    assert_same "up(2) { #{in_c('play 1, 2')} }", "play :e4, :f4"
    assert_same in_c("play(1, 3).every(cycle: 2).down(1)"),
                "play(:c4, :e4).every(cycle: 2).down(1, scale: [:c, :major])"
    assert_same in_c("play(:c4, :e4).up(1)"), "play :d4, :f4"
  end

  def test_plus_moves_by_semitones
    assert_same in_c("play(1, 2, 3).plus(1)"), "play :cs4, :ds4, :f4"
    assert_same in_c("play(1, 2).plus(12).up(1)"), "play :d5, :e5"
    assert_same in_c("play(1, 2) { it + 12 }"), "play :c5, :d5"
  end

  def test_what_makes_notes_still_does
    assert_same in_c("play chord(:f4, :major)"), "play chord(:f4, :major)"
    assert_same in_c("play scale(:a3, :minor)"), "play scale(:a3, :minor)"
    assert_same in_c("play [:c4, :e4] + 12"), "play :c5, :e5"
    assert_same in_c("play(chord(:c4, :major)).up(1)"), "play :d4, :f4, :a4"
  end

  def test_numbers_can_change_before_they_are_played
    assert_same in_c("play [1, 2, 3].map { |one| one + 1 }"), "play :d4, :e4, :f4"
    assert_same in_c("play alternate(1, [3, 5])"), "play alternate(:c4, [:e4, :g4])"
    assert_same in_c("3.times { |step| play step + 1 }"), "play :c4; play :d4; play :e4"
  end

  def test_everything_goes_inside
    assert_same in_c("synth(:fm) { play 1 }; cycle { play 2 }; reverse { play 1, 2 }"),
                "synth(:fm) { play :c4 }; cycle { play :d4 }; play :d4, :c4"
    assert_same in_c("synth(:drums) { play :kick, 30 }"), "synth(:drums) { play :kick, 30 }"
    assert_same "scale(:c4, semitones: [0, 1.5, 3, 5, 7, 8, 10]) { play 2, 8 }", "play 61.5, :c5"
    assert_same "#{in_c('play 1')}; play 60", "play :c4; play :c4"
  end

  def test_numbers_that_are_not_a_position
    assert_includes error_from(in_c("play 60"))[:error], "60 is too high here. In a scale, numbers are positions"
    assert_includes error_from(in_c("play -60"))[:error], "-60 is too low here"
    assert_includes error_from(in_c("play 1.5"))[:error], "In a scale, a position is a whole number"
  end

  def test_what_is_not_a_scale
    assert_includes error_from("play 1, scale: :major")[:error], "scale must be the name of one"
    assert_includes error_from("play scale(:c4, :major) { it.reverse }")[:error], "This block isn't the play's"
  end
end
