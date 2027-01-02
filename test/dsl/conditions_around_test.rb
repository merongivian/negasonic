# frozen_string_literal: true

require "test_helper"

# A change around plays that only happens some of the times: every(cycle: 2).up(1) { play :c4, :e4 }
# The plays always sound, and it's the change that has the condition.
class ConditionsAroundTest < Minitest::Test
  include SongHelpers

  SCALE = "scale(:c4, :major).first(4)"
  CHANGES = ["plus(12)", "minus(5)", "up(1)", "down(2)", "repeat(2)", "up(1, scale: [:c, :minor])"].freeze
  CONDITIONS = ["every(cycle: 2)", "every(cycle: 3, at: [1, 3])", "rhythm(3, of: 4)"].freeze
  CHOICES = ["every(notes: 3, at: 2)", "peek(of: 2)", "peek(at: 2, of: 2)", "steps(of: 3)", "peek(at: 2..3, of: 4)",
             "every(cycle: 2).peek(at: 1, of: 2)", "every(cycle: 2)\n.every(notes: 2)"].freeze

  def assert_same(wanted, code, cycles: 6)
    assert_equal notes(wanted, cycles: cycles), notes(code, cycles: cycles), code
  end

  def test_each_play_has_it_as_after_a_dot
    CONDITIONS.product(CHANGES).each do |condition, change|
      assert_same "play(#{SCALE}).#{condition}.#{change}\nplay(#{SCALE}).reverse.#{condition}.#{change}\nplay 50",
                  "#{condition}.#{change} do\nplay #{SCALE}\nplay(#{SCALE}).reverse\nend\nplay 50"
    end
  end

  # These choose some of the notes: those of all the plays, as one list.
  def test_choices_are_from_all_the_plays
    CHOICES.product([*CHANGES, "synth(:fm)", "fx(:reverb)"]).each do |choice, change|
      assert_same "play([*#{SCALE}, *#{SCALE}.reverse]).#{choice}.#{change}",
                  "#{choice}.#{change} do\nplay #{SCALE}\nplay(#{SCALE}).reverse\nend"
    end
  end

  def test_plays_keep_their_time_in_a_choice
    assert_same "play 50\nplay 60, 62\nplay 76", "play 50\npeek(at: 2, of: 2).plus(12) { play 60, 62\nplay 64 }"
  end

  def test_each_cycle_has_a_choice_of_its_own
    assert_equal notes("cycle { play 60, 74 }\ncycle { play 64\nplay 77 }").sort,
                 notes("peek(at: 2, of: 2).plus(12) { cycle { play 60, 62 }\ncycle { play 64\nplay 65 } }").sort
  end

  def test_a_choice_lights_up
    places = run!("peek(at: 2, of: 2).plus(12) do\nplay 60\nplay 62\nend")[:places]

    assert_includes places, [[0, 0], [0, 18]]
  end

  def test_with_others_around
    assert_same "play(60).every(cycle: 2).plus(1).minus(12)", "minus(12) { every(cycle: 2).plus(1) { play 60 } }"
    assert_same "play(60).minus(12).every(cycle: 2).repeat(2)", "every(cycle: 2).repeat(2) { minus(12) { play 60 } }"
    assert_same "synth(:fm) { play(60).every(cycle: 2).plus(1) }",
                "every(cycle: 2).plus(1) { synth(:fm) { play 60 } }"
    assert_same "alternate { play(60).every(cycle: 3).plus(1); play(62).every(cycle: 3).plus(1) }",
                "every(cycle: 3).plus(1) { alternate { play 60; play 62 } }"
  end

  # Whether each of the two plays went up, in each cycle.
  def went_up(condition)
    notes("#{condition}.plus(12) do\nplay 60\nplay 60\nend", cycles: 40).map(&:last).each_slice(2).to_a
  end

  def test_sometimes_is_for_all_of_them_together
    assert_equal [[37, 37], [49, 49]], went_up("sometimes").uniq.sort
    assert_equal [[37, 37], [49, 49]], went_up("every(cycle: 2).sometimes").uniq.sort
    assert_equal [[37, 37]], went_up("sometimes(chance: 0)").uniq
  end

  def test_maybe_is_for_each_note
    assert_equal [[37, 37], [37, 49], [49, 37], [49, 49]], went_up("maybe").uniq.sort
  end

  def test_it_can_freeze
    song = "freeze(seed: 2, cycles: 4) { sometimes.plus(12) { play 60\nplay 62 } }"
    first, again = notes(song, cycles: 16).map(&:last).each_slice(8).to_a

    assert_equal first, again
  end

  def test_the_condition_lights_up_in_its_turn
    result = run!("every(cycle: 2).plus(12) do\nplay 60\nend")
    lit = (result[:messages] + engine.tick(2.0)).select { |message| message[:do] == "note" }.first(2).map do |note|
      note[:written].map { |one| result[:places][one] }.include?([[0, 0], [0, 15]])
    end

    assert_equal [true, false], lit
  end

  MISTAKES = {
    "every(cycle: 2).plus(12)" => "plus needs plays in a block, such as plus(12) { play :c4 }, or notes before it, " \
                                  "such as play(:c4).plus(12)",
    "every(cycle: 2).plus(:a) { play 60 }" => "plus takes a number, such as plus(12)",
    "every(cycle: 2).plus(12) { 5 }" =>
        "This block does nothing. It needs a change, such as { it.reverse }, or a play, such as { play :c4 }",
    "every(cycle: 2).plus(12) { it }" => "{ |notes| ... } goes after a play: " \
                                         "play(:c4, :e4).every(cycle: 4) { |notes| notes.reverse }",
    "play(60) { every(cycle: 2).plus(12) { play 64 } }" =>
        "A play, a cycle or a synth can't go inside another play. Write it on its own line, outside of this one",
    "every(cycle: 2).shuffle { play 60 }" =>
        "shuffle goes after a play, and the play needs parentheses: play(:c4, :e4).shuffle"
  }.freeze

  def test_mistakes
    MISTAKES.each { |code, message| assert_equal message, error_from(code)[:error], code }
  end
end
