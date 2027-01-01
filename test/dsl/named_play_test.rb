# frozen_string_literal: true

require "test_helper"

# A play with a name can change later, such as with an if: melody = play(:c4, :e4); melody.reverse if high
class NamedPlayTest < Minitest::Test
  include SongHelpers

  def test_it_can_change_later
    assert_equal notes("play(60, 62).reverse.plus(1)\nplay 50"),
                 notes("m = play(60, 62)\nplay 50\nm.reverse\nm.plus(1)")
  end

  # The cycle has been tried out by then, with its first turn.
  def test_after_its_cycle
    ["", ".reverse"].each do |change|
      assert_equal notes("cycle { play(60, 62)#{change}.plus(12) }", cycles: 3),
                   notes("m = nil\ncycle { m = play(60, 62)#{change} }\nm.plus(12)", cycles: 3), change
    end
  end

  def test_after_the_block_of_a_pattern
    result = error_from("m = nil\nsteps(of: 1) { m = play(60, 62) }\nm.plus(12)")

    assert_equal ["The block of this play has ended. Its changes go in that block too", 3],
                 result.values_at(:error, :line)
  end

  def test_a_condition_that_never_gets_its_change
    result = error_from("m = play(60, 62)\nplay 50\nm.every(cycle: 2)\nplay 50")

    assert_match(/need to know what to change/, result[:error])
    assert_equal 3, result[:line]
  end

  def test_a_typo_offers_only_what_songs_use
    assert_match(/Did you mean\?  play\Z/, error_from("playy 64")[:error])
  end

  def test_it_is_not_a_note
    assert_equal "I can't play a play", error_from("m = play(60, 62)\nplay m")[:error]
  end
end
