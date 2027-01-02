# frozen_string_literal: true

require "test_helper"

# alternate(:c4, :e4) in a play: another of its notes each time that the cycle plays.
# SunVox's number for the default synth's 60 is 37.
class AlternateTest < Minitest::Test
  include SongHelpers

  def test_another_note_each_time_and_then_from_the_start
    assert_equal [[0, 37], [1, 41], [2, 44], [3, 37]], notes("play alternate(60, 64, 67)", cycles: 4)
  end

  def test_its_short_name
    assert_equal notes("play 60, alternate(64, :hold)", cycles: 2), notes("play 60, alt(64, :h)", cycles: 2)
  end

  def test_it_takes_the_time_of_one_note
    assert_equal [[0, 37], [0.5, 41], [1, 37], [1.5, 44]], notes("play 60, alternate(64, 67)", cycles: 2)
  end

  def test_a_list_splits_the_time
    assert_equal [[0, 37], [0.5, 39], [1, 41]], notes("play alternate([60, 62], 64)", cycles: 2)
    assert_equal [[0, 37], [0.5, 39], [0.75, 41], [1, 37], [1.5, 39], [1.75, 42]],
                 notes("play 60, [62, alternate(64, 65)]", cycles: 2)
  end

  def test_rests_and_holds
    assert_equal [[0, 37], [2, 37]], notes("play alternate(60, :rest)", cycles: 3)
    held = note_messages("cycle(sustain: 1) { play 60, alternate(:h, :r) }", cycles: 2)

    assert_equal([2.0, 1.0], held.map { |note| (note[:off] - note[:at]).round(4) })
    assert_equal notes("play 60, alternate(:hold, :rest)", cycles: 2), notes("play 60, alternate(:h, :r)", cycles: 2)
  end

  # The inner one moves on each time that its turn comes.
  def test_one_inside_another
    assert_equal [37, 41, 37, 44, 37], notes("play alternate(60, alternate(64, 67))", cycles: 5).map(&:last)
  end

  def test_it_moves_on_when_the_cycle_plays_and_not_with_every_bar
    assert_equal [[0, 37], [2, 41], [4, 37]], notes("every(cycle: 2) { cycle { play alternate(60, 64) } }", cycles: 5)
    assert_equal [[0, 37], [1, 39], [2, 41], [3, 39]],
                 notes("cycle { expand(2) { play alternate(60, 64); play 62 } }", cycles: 4)
  end

  def test_drums_and_scales
    drums = notes("synth(:drums) { play alternate(:kick, :snare) }", cycles: 2).map(&:last)

    assert_equal(%i[kick snare], drums.map { |note| Negasonic::Sunvox::DrumSynth::DRUMS.key(note) })
    assert_equal [37, 39, 41], notes("play alternate(*scale(60, :major))", cycles: 3).map(&:last)
  end

  def test_mistakes_in_a_later_turn_show_right_away
    assert_match(/nope/, error_from("play alternate(60, :nope)")[:error])
  end

  def test_it_needs_a_note
    assert_equal "alternate needs at least one note", error_from("play alternate()")[:error]
  end
end
