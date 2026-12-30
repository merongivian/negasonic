# frozen_string_literal: true

require "test_helper"

# choose(:c4, :e4) in a play: one of its notes, at random, each time that the cycle plays.
# SunVox's numbers for the default synth's 60, 64 and 67 are 37, 41 and 44.
class ChooseTest < Minitest::Test
  include SongHelpers

  # The notes of each of 200 bars.
  def bars(code) = notes(code, cycles: 200).group_by { |at, _| at.floor }.transform_values { |bar| bar.map(&:last) }

  def test_one_of_its_notes_in_every_bar
    chosen = bars("play choose(60, 64)").values

    assert_equal 200, chosen.size
    assert_equal [[37], [41]], chosen.uniq.sort
    assert_includes 60..140, chosen.count([37])
  end

  def test_a_list_plays_whole_or_not_at_all
    chosen = bars("play choose([60, 64], :rest)").values

    assert_equal [[37, 41]], chosen.uniq
    assert_includes 60..140, chosen.size
  end

  def test_it_takes_the_time_of_one_note
    assert_equal [0.0, 0.5], notes("play 60, choose(64, 67)").map(&:first)
    assert_equal [0.0, 0.5, 0.75], notes("play 60, choose([64, 67], [67, 64])").map(&:first)
  end

  def test_a_hold
    lengths = note_messages("cycle(sustain: 1) { play 60, choose(:hold, :rest) }", cycles: 200)
              .map { |note| (note[:off] - note[:at]).round(4) }

    assert_equal [1.0, 2.0], lengths.uniq.sort
  end

  def test_each_one_rolls_its_own_dice
    assert_equal 4, bars("play choose(60, 64), choose(60, 64)").values.uniq.size
    assert_equal 4, bars("play [choose(60, 64)] * 2").values.uniq.size
  end

  def test_with_alternate_and_maybe
    in_turns = bars("play alternate(60, choose(64, 67))")

    assert_equal [[37]], in_turns.values_at(*0.step(198, 2)).uniq
    assert_equal [[41], [44]], in_turns.values_at(*1.step(199, 2)).uniq.sort
    assert_equal [[41]], bars("play choose(maybe(60, chance: 0), 64)").values.uniq
  end

  def test_mistakes
    assert_equal "choose needs at least one note", error_from("play choose()")[:error]
    assert_match(/nope/, error_from("play choose(60, :nope)")[:error])
  end
end
