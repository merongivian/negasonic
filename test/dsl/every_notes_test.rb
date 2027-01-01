# frozen_string_literal: true

require "test_helper"

# every(notes: 3) in the block of a play changes one of each 3 notes: play(:c4, :e4) { every(notes: 3) { it + 12 } }
class EveryNotesTest < Minitest::Test
  include SongHelpers

  # The notes of each cycle, with an x for those that went up an octave. 60 is the lowest one.
  def ups(block, cycles, notes: "60, 62, 64, 65")
    played = notes("play #{notes} do\n#{block}\nend", cycles: cycles).group_by { |at, _| at.floor }
    Array.new(cycles) { |bar| played.fetch(bar, []).map { |_, note| note >= 49 ? "x" : "." }.join }
  end

  def test_the_count_goes_on_in_the_next_cycle
    assert_equal ["x..x", "..x.", ".x..", "x..x"], ups("every(notes: 3) { it + 12 }", 4)
  end

  def test_at_says_which_ones
    { "at: 3" => ["..x.", ".x..", "x..x"], "at: [1, 2]" => ["xx.x", "x.xx", ".xx."],
      "at: 2..3" => [".xx.", "xx.x", "x.xx"], "at: [2, 2]" => [".x..", "x..x", "..x."],
      "at: 1..3" => %w[xxxx xxxx xxxx] }
      .each { |at, bars| assert_equal bars, ups("every(notes: 3, #{at}) { it + 12 }", 3), at }
  end

  def test_when_the_numbers_fit_nothing_moves
    assert_equal ["x.x."] * 3, ups("every(notes: 2) { it + 12 }", 3)
    assert_equal ["xxxx"] * 2, ups("every(notes: 1) { it + 12 }", 2)
  end

  def test_more_than_the_notes_there_are
    assert_equal ["x...", "....", "..x.", "....", "...."], ups("every(notes: 10) { it + 12 }", 5)
    assert_equal ["x", ".", ".", "x"], ups("every(notes: 3) { it + 12 }", 4, notes: "60")
    assert_equal ["x...", "...."], ups("every(notes: 1_000_000) { it + 12 }", 2)
  end

  def test_in_some_cycles
    assert_equal ["....", "....", "....", ".x.."], ups("every(cycle: 4, at: 4).every(notes: 3, at: 2) { it + 12 }", 4)
    assert_equal ["x..x", "....", "..x.", "....", ".x.."], ups("every(cycle: 2).every(notes: 3) { it + 12 }", 5)
    assert_equal ["x..x", "....", ".x.."], ups("every(notes: 3).every(cycle: 2) { it + 12 }", 3)
  end

  # Only the notes that get to it count.
  def test_in_a_part_and_in_the_next_notes
    assert_equal ["..x.", "..x."], ups("peek(at: 2, of: 2).every(notes: 2) { it + 12 }", 2)
    assert_equal ["x.x", ".x.", "x.x", ".x."], ups("steps(of: 3).every(notes: 2) { it + 12 }", 4)
  end

  def test_it_is_a_list_of_one
    block = "every(notes: 2) { it * 2 }"

    assert_equal [[0, 37], [0.25, 37], [0.5, 39]], notes("play(60, 62) { #{block} }")
    assert_equal notes("play(60, 62)"), notes("play(60, 62) { every(notes: 2) { |list| list.reverse } }")
    assert_equal notes("play(scale(:c4, :major).up(2))"),
                 notes("play(scale(:c4, :major)) { every(notes: 1) { it.up(2) } }")
  end

  def test_a_list_counts_as_one_note_and_a_rest_too
    assert_equal [[0, 49], [0.25, 53], [0.5, 39]], notes("play([60, 64], 62) { every(notes: 2) { it + 12 } }")
    assert_equal [[0, 49], [0.5, 51], [0.75, 41]], notes("play(60, :r, 62, 64) { every(notes: 2) { it + 12 } }")
  end

  # A hold belongs to the note before it.
  def test_a_hold_does_not_count
    assert_equal ["x.x"], ups("every(notes: 2) { it + 12 }", 1, notes: "60, :h, 62, 64")
  end

  def test_each_note_has_its_own_dice
    found = ups("every(notes: 2).maybe { it + 12 }", 80)

    assert_equal ["....", "..x.", "x...", "x.x."], found.uniq.sort
    assert_equal found.uniq.sort, ups("every(notes: 2) { choose(it, it + 12) }", 80).uniq.sort
  end

  def test_a_freeze_keeps_them
    song = "freeze(seed: 2, cycles: 3) { play(60, 62, 64, 65) { every(notes: 2).maybe { it + 12 } } }"
    first, again = notes(song, cycles: 6).map(&:last).each_slice(12).to_a

    assert_equal first, again
  end

  BOTH = "every takes cycle or notes, not both. One can follow the other: every(cycle: 4).every(notes: 3) { it + 12 }"
  ONLY_IN_PLAY = "every(notes: 3) goes in the block of a play: play(:c4, :e4) { every(notes: 3) { it + 12 } }"

  def test_not_cycle_and_notes_together
    ["play(60) { every(cycle: 4, notes: 3) { it + 12 } }", "play(60) { every(cycle: 4, notes: 3, at: 2) }",
     "play(60) { sometimes.every(notes: 3, cycle: 4) { it + 12 } }", "play every(60, cycle: 4, notes: 3)",
     "every(cycle: 4, notes: 3) { play 60 }"].each { |code| assert_equal BOTH, error_from(code)[:error], code }
  end

  def test_only_in_the_block_of_a_play
    ["play every(60, 62, notes: 3)", "every(notes: 3) { play 60 }", "every(cycle: 2).every(notes: 3) { play 60 }",
     "every(notes: 0) { play 60 }"].each { |code| assert_equal ONLY_IN_PLAY, error_from(code)[:error], code }
  end

  def test_mistakes
    { "every(notes: 0) { it }" => "notes must be a whole number, such as notes: 4",
      "every(notes: 1.5) { it }" => "notes must be a whole number, such as notes: 4",
      "every(notes: :c4) { it }" => "notes must be a whole number, such as notes: 4",
      "every(notes: 3, at: 4) { it }" => "at must be from 1 to 3, in whole numbers, because you wrote notes: 3",
      "every(notes: 3, at: []) { it }" => "at is empty. A range goes from the lowest to the highest, such as at: 1..3",
      "every(notes: 3) { |list| [] }" => "This block leaves no notes. For silence, use :rest" }
      .each { |code, message| assert_equal message, error_from("play(60, 62) { #{code} }")[:error], code }
    assert_match(/need a block of their own/, error_from("play(60, 62) { every(notes: 3) }")[:error])
    assert_match(/take no notes/, error_from("play(60, 62) { every(64, notes: 3) { it } }")[:error])
  end
end
