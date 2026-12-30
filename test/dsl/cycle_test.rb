# frozen_string_literal: true

require "test_helper"

# When the notes in a cycle play, and what each cycle option does.
class CycleTest < Minitest::Test
  include SongHelpers

  def test_plays_share_the_cycle = assert_equal([[0, 37], [0.5, 41]], notes("play 60; play 64"))

  def test_notes_in_one_play_split_their_slot
    assert_equal([[0, 37], [0.5, 41], [0.75, 44]], notes("play 60; play 64, 67"))
  end

  def test_a_list_splits_its_own_share
    assert_equal([[0, 37], [0.5, 41], [0.75, 44]], notes("play 60, [64, 67]"))
  end

  def test_lists_inside_lists
    assert_equal([[0, 37], [0.5, 41], [0.75, 44], [0.875, 48]], notes("play [60, [64, [67, 71]]]"))
  end

  def test_a_list_alone_fills_its_play = assert_equal(notes("play 60, 64, 67"), notes("play [60, 64, 67]"))

  def test_a_note_in_a_list_sounds_for_a_share_of_its_own_time
    note = note_messages("cycle(sustain: 0.5) { play 60, [64, 67] }").last
    assert_in_delta CYCLE / 8, note[:off] - note[:at], 1e-6
  end

  def test_an_empty_list_is_silent = assert_equal([[0, 37], [0.5, 41]], notes("play [60, []], 64"))

  def test_rests = assert_equal([[0.25, 37]], notes("play 0; play 60; play :rest; play nil"))
  def test_short_rest = assert_equal([[0.5, 37]], notes("play :r, 60"))

  # Each note as [position, how long it sounds], in cycles.
  def lengths(code, cycles: 1)
    note_messages(code, cycles: cycles).map do |m|
      [m[:at] - @start, m[:off] - m[:at]].map { |time| (time / CYCLE).round(4) }
    end
  end

  def test_hold_makes_a_note_longer
    assert_equal([[0, 0.75], [0.75, 0.25]], lengths("cycle(sustain: 1) { play 60, :hold, :hold, 64 }"))
  end

  def test_short_hold = assert_equal(lengths("play 60, :hold, 64"), lengths("play 60, :h, 64"))

  def test_sustain_is_a_share_of_the_whole_held_note
    assert_equal([[0, 0.375], [0.75, 0.125]], lengths("play 60, :hold, :hold, 64"))
  end

  def test_hold_reaches_into_the_next_list_and_the_next_play
    assert_equal([[0, 0.25], [0.25, 0.5], [0.75, 0.25]],
                 lengths("cycle(sustain: 1) { play [60, 62], [:hold, 64] }"))
    assert_equal([[0, 0.75], [0.75, 0.25]], lengths("cycle(sustain: 1) { play 60; play :hold, 64 }"))
  end

  def test_hold_into_the_next_bar
    assert_equal([[0, 1.5], [1.5, 0.5]], lengths("cycle(expand: 2, sustain: 1) { play 60, :h, :h, 64 }", cycles: 2))
  end

  def test_holding_nothing_is_silent = assert_equal([[0.5, 37]], notes("play :hold, :rest, 60, :rest"))
  def test_cycles_play_together = assert_equal([[0, 37], [0, 41]], notes("cycle { play 60 }; cycle { play 64 }"))

  def test_expand_stretches_over_several_cycles
    assert_equal([[0, 37], [1, 41]], notes("cycle(expand: 2) { play 60; play 64 }", cycles: 2))
  end

  def test_expand_loops
    assert_equal([0, 1, 2, 3], notes("cycle(expand: 2) { play 60; play 64 }", cycles: 4).map(&:first))
  end

  def test_expand_with_decimals_starts_again_right_away
    assert_equal([[0, 37], [0.75, 41], [1.5, 37], [2.25, 41], [3, 37], [3.75, 41]],
                 notes("cycle(expand: 1.5) { play 60, 64 }", cycles: 4))
    assert_equal([0, 1.1, 2.2, 3.3, 4.4], notes("cycle(expand: 1.1) { play 60 }", cycles: 5).map(&:first))
  end

  def test_expand_below_one_plays_several_times_in_a_cycle
    assert_equal([[0, 37], [0.25, 41], [0.5, 37], [0.75, 41]], notes("cycle(expand: 0.5) { play 60, 64 }"))
    assert_equal([0, 0.4, 0.8, 1.2, 1.6], notes("cycle(expand: 0.4) { play 60 }", cycles: 2).map(&:first))
  end

  def test_the_choices_take_turns_each_time_that_it_starts_again
    assert_equal([[0, 37], [0.5, 41], [1, 37], [1.5, 41]],
                 notes("cycle(expand: 0.5) { play alternate(60, 64) }", cycles: 2))
    assert_equal([[0, 37], [1.5, 41], [3, 37]], notes("cycle(expand: 1.5) { play alternate(60, 64) }", cycles: 4))
  end

  def test_a_note_that_goes_on_into_the_next_cycle
    assert_equal([[0, 1.5], [1.5, 1.5]], lengths("cycle(expand: 1.5, sustain: 1) { play 60 }", cycles: 3))
  end

  def test_every_with_decimals_waits_a_part_of_a_cycle
    assert_equal([[0, 37], [0.5, 41], [1.5, 37], [2, 41], [3, 37], [3.5, 41]],
                 notes("cycle(every: 1.5) { play 60, 64 }", cycles: 4))
    assert_equal([0, 3, 6], notes("cycle(expand: 1.5, every: 2) { play 60 }", cycles: 7).map(&:first))
    assert_equal([0, 0.75, 1.5, 2.25], notes("cycle(expand: 0.5, every: 1.5) { play 60 }", cycles: 3).map(&:first))
  end

  def test_every_below_one_starts_before_the_last_one_ends
    assert_equal([[0, 37], [0.5, 41], [0.5, 37], [1, 41], [1, 37], [1.5, 41], [1.5, 37]].sort,
                 notes("cycle(every: 0.5) { play 60, 64 }", cycles: 2).sort)
  end

  # For the editor, which underlines the cycle.
  def test_a_long_cycle_says_when_it_starts_over
    first = run!("bpm 120\ncycle(expand: 1.5) { play 60 }")[:startsAt]
    messages = [0, 2, 4, 6].flat_map { |later| engine.tick(first + later - 0.4) }
    assert_equal([0, 3, 6], messages.filter_map { |m| (m[:at] - first).round(4) if m[:do] == "start" })
  end

  def test_every_skips_cycles = assert_equal([[0, 37], [3, 37]], notes("cycle(every: 3) { play 60 }", cycles: 4))

  def test_every_with_expand
    assert_equal([0, 4], notes("cycle(expand: 2, every: 2) { play 60 }", cycles: 6).map(&:first))
  end

  def test_sustain_is_a_share_of_the_slot
    note = note_messages("cycle(sustain: 0.25) { play 60; play 64 }").first
    assert_in_delta 0.25, note[:off] - note[:at], 1e-6
  end

  def test_a_play_can_have_its_own_sustain
    assert_equal([[0, 0.25], [0.25, 0.25], [0.5, 0.25]],
                 lengths("cycle(sustain: 0.5) { play 60, 62, sustain: 1; play 64 }"))
  end

  def test_sustain_from_a_list
    assert_equal(lengths("play 60, sustain: 1; play 60, sustain: 0.5"),
                 lengths("[1, 0.5].each { |share| play 60, sustain: share }"))
  end

  def test_sustain_takes_true_and_false
    assert_equal(lengths("play 60, sustain: 1"), lengths("play 60, sustain: true"))
    assert_equal([[0, 0]], lengths("play 60, sustain: false"))
    assert_equal(lengths("cycle(sustain: 1) { play 60 }"), lengths("cycle(sustain: true) { play 60 }"))
  end

  def test_a_sustain_of_the_wrong_kind_is_a_mistake
    assert_equal 2, error_from("play 60\nplay 64, sustain: 'long'")[:line]
  end

  # For the editor, which underlines them.
  def test_rests_and_holds_have_their_turn_too
    start = run!("bpm 120\nplay 60, :hold, :rest, 60")[:startsAt]
    turns = engine.tick(start).map { |m| [m[:do], *m.values_at(:at, :off).map { |time| (time - start).round(4) }] }

    assert_equal [["note", 0.0, 0.5], ["rest", 0.5, 0.75], ["rest", 1.0, 1.25], ["note", 1.5, 1.75]], turns
  end

  def test_humanize_stays_close_to_the_beat
    note_messages("cycle(humanize: true) { 50.times { play 60 } }").each_with_index do |m, i|
      assert_includes 0.0..0.0201, (m[:at] - @start - (i * CYCLE / 50)).round(6)
      assert_operator m[:off], :>, m[:at]
    end
  end

  def test_humanize_can_be_a_number_too
    [true, 1].each { |on| assert_operator loudnesses(on).size, :>, 1 }
    [false, 0].each { |off| assert_equal [129], loudnesses(off) }
  end

  def loudnesses(humanize)
    note_messages("cycle(humanize: #{humanize}) { 50.times { play 60 } }").map { |message| message[:vel] }.uniq
  end

  def test_an_option_that_cannot_work_is_a_mistake
    result = error_from("play 60\ncycle(expand: 0) { play 60 }")

    assert_equal ["divided by 0 (ZeroDivisionError)", 2], result.values_at(:error, :line)
  end

  def test_an_option_of_the_wrong_kind_keeps_the_old_song
    start = run!("play 60")[:startsAt]
    error_from('cycle(sustain: "long") { play 64 }')

    assert_equal([37], engine.tick(start - 0.1).map { |m| m[:note] })
  end

  def test_an_empty_cycle_is_fine = assert_equal([[0, 37]], notes("play 60; cycle {}"))

  def test_rejects_an_unknown_option
    assert_equal "unknown keyword: :evry (ArgumentError)", error_from("cycle(evry: 2) { play 60 }")[:error]
  end

  def test_play_needs_a_note = assert_equal("play needs at least one note", error_from("play")[:error])

  def test_cycle_needs_a_block
    assert_equal "cycle needs a block, like cycle { play :c4 }", error_from("cycle")[:error]
  end
end
