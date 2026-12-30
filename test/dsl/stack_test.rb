# frozen_string_literal: true

require "test_helper"

# stack(:c4, :e4) in a play: its notes at the same time.
# SunVox's numbers for the default synth's 60, 64, 67 and 71 are 37, 41, 44 and 48.
class StackTest < Minitest::Test
  include SongHelpers

  # Each note as [when it starts, its number, how long it sounds], in cycles.
  def held(notes, cycles: 1)
    note_messages("cycle(sustain: 1) { play #{notes} }", cycles: cycles).map do |m|
      [((m[:at] - @start) / CYCLE).round(4), m[:note], ((m[:off] - m[:at]) / CYCLE).round(4)]
    end
  end

  # Which notes play in each of 400 bars.
  def bars(code) = notes(code, cycles: 400).group_by { |at, _| at.floor }.values.map { |bar| bar.map(&:last) }

  def test_its_notes_play_at_the_same_time
    assert_equal [[0, 37, 1], [0, 41, 1], [0, 44, 1]], held("stack(60, 64, 67)")
    assert_equal [[0, 37], [0, 41], [0, 44]], notes("play stack(*chord(:c4, :major))")
  end

  def test_it_takes_the_time_of_one_note
    assert_equal [[0, 37, 0.5], [0, 41, 0.5], [0.5, 44, 0.5]], held("stack(60, 64), 67")
  end

  def test_a_list_is_one_of_its_notes
    assert_equal [[0, 37, 1], [0, 41, 0.5], [0.5, 44, 0.5]], held("stack(60, [64, 67])")
    assert_equal [[0, 37, 0.5], [0.5, 41, 0.5], [0, 44, 0.3333], [0.3333, 48, 0.3333], [0.6667, 44, 0.3333]],
                 held("stack([60, 64], [67, 71, 67])")
  end

  def test_a_hold_after_it_keeps_all_its_notes_going
    assert_equal [[0, 37, 0.6667], [0, 41, 0.6667], [0.6667, 44, 0.3333]], held("stack(60, 64), :h, 67")
    assert_equal [[0, 37, 1], [0, 41, 1]], held("stack(60, 64), [:h, :h]")
  end

  def test_a_hold_in_one_of_its_lists_is_for_that_list
    assert_equal [[0, 37, 0.5], [0.5, 41, 0.5], [0, 44, 1]], held("stack([60, 64], [67, :h])")
    assert_equal [[0, 37, 0.5], [0.5, 41, 0.5], [0.5, 44, 0.5]], held("stack([60, 64], [:h, 67])")
  end

  def test_a_hold_in_it_keeps_the_note_before_it_going
    assert_equal [[0, 37, 1], [0.5, 41, 0.5]], held("60, stack(:h, 64)")
  end

  def test_rests
    assert_equal [[0, 37], [0.5, 41]], notes("play stack([60, :r], [:r, 64])")
  end

  def test_with_the_other_patterns
    assert_equal [[0, 37], [0, 41], [1, 44], [1, 48]],
                 notes("play alternate(stack(60, 64), stack(67, 71))", cycles: 2)
    assert_equal [[0, 37], [0, 41], [1, 37], [1, 44]], notes("play stack(60, alternate(64, 67))", cycles: 2)
    assert_equal [[0, 37], [0, 41], [0.5, 44]], notes("play steps(stack(60, 64), 67, per_cycle: 2)")
    assert_equal [[37, 41], [44]], bars("play choose(stack(60, 64), 67)").uniq.sort
    assert_equal [[0, 37], [0, 41]], notes("play stack(stack(60, 64))")
  end

  def test_each_maybe_in_it_has_its_own_chance
    played = bars("play stack(maybe(60), maybe(64))")

    assert_equal [[37], [37, 41], [41]], played.uniq.sort
    assert_equal [[37], [37, 41], [41]], bars("cycle(:maybe) { play stack(60, 64) }").uniq.sort
  end

  def test_maybe_plays_a_whole_stack_or_none_of_it
    played = bars("play maybe(stack(60, 64))")

    assert_equal [[37, 41]], played.uniq
    assert_includes 140..260, played.size
  end

  def test_mistakes
    assert_equal "stack needs at least one note", error_from("play stack()")[:error]
    assert_match(/nope/, error_from("play stack(60, :nope)")[:error])
  end
end
