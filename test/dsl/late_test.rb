# frozen_string_literal: true

require "test_helper"

# Notes that start some time later: play(:c4, :e4).late(0.125). What passes the end comes back at the start.
class LateTest < Minitest::Test
  include SongHelpers

  PLAY = "play(:c4, :e4, :g4, :b4)"

  def assert_same(wanted, code, cycles: 6)
    assert_equal notes(wanted, cycles: cycles).sort, notes(code, cycles: cycles).sort, code
  end

  def test_between_the_notes
    assert_same "play :r, :c4, :r, :e4, :r, :g4, :r, :b4", "#{PLAY}.late(0.125)"
    assert_same "play :b4, :c4, :e4, :g4", "#{PLAY}.late(0.25)"
    assert_same "#{PLAY}.rotate(2)", "#{PLAY}.late(0.5)"
    assert_same PLAY, "#{PLAY}.late(0)"
    assert_same PLAY, "#{PLAY}.late(1)"
  end

  def test_notes_keep_their_length
    assert_equal [0.125], lengths("#{PLAY}.late(0.125)")
    assert_equal [0.25], lengths("play(:c4, :e4, :g4, :b4, sustain: 1).late(0.1)")
    assert_equal [0.25], lengths("play(:c4, :hold, :e4, :hold).late(0.3)")
  end

  # The hold is only for the last note of the list.
  def test_holds_next_to_lists
    assert_equal [0.125, 0.375], lengths("play(:r, [:c4, :e4], :hold, :r, sustain: 1).late(0.25)")
    assert_equal [0.5], lengths("play(:c4, [:hold, :hold], :r, :r, sustain: 1).late(0.25)")
  end

  def lengths(code)
    @engine = nil
    note_messages(code).map { |note| ((note[:off] - note[:at]) / 2).round(4) }.uniq
  end

  def test_as_an_echo
    assert_same "stack { play :c4, :e4, :g4, :b4\nplay :r, :c5, :r, :e5, :r, :g5, :r, :b5 }",
                "#{PLAY}.stack { it.late(0.125) + 12 }"
  end

  def test_lists_and_chords
    assert_same "play :g4, :c4, :hold, :e4", "play(:c4, [:e4, :g4]).late(0.25)"
    assert_same "play [:r, :c4], [:r, :e4]", "play(stack(:c4), :e4).late(0.25)"
    assert_same "stack { play :e4, :c4\nplay [:f4, :c5], [:d5, :e5] }",
                "riff = phrase { stack { play :c4, :e4\nplay [:d5, :e5], [:f4, :c5] } }\nplay(riff).late(0.5)"
    assert_same "alternate { play :e4, :c4\nplay :g4, :c4 }", "play(:c4, alternate(:e4, :g4)).late(0.5)"
  end

  def test_in_the_time_of_the_play
    assert_same "play :a3\nplay :g4, :c4, :e4, :g4", "play :a3\nplay(:c4, :e4, :g4, :g4).late(0.25)"
  end

  def test_after_a_phrase
    riff = "riff = phrase { play :c4, :e4\nplay :g4, :b4 }\n"

    ["play(riff).late(0.25)", "play(riff) { late 0.25 }", "play(riff) { it.late(0.25) }"].each do |code|
      assert_same "play :b4, :c4\nplay :e4, :g4", "#{riff}#{code}"
    end
    assert_same "play :e4, :c4\nplay :b4, :g4", "#{riff}play(riff).late(0.5, :each)"
  end

  CONDITIONS = ["", "peek(at: 2, of: 2).", "every(cycle: 2).", "steps(of: 3).", "every(cycle: 2).peek(of: 2)."].freeze

  def test_around_plays
    plays = "play :c4, :e4\nplay :g4, :b4\n"

    CONDITIONS.product([0.1, 0.125, 0.5, 0.8]).each do |condition, time|
      wanted = ["play(:c4, :e4)", "play(:g4, :b4)"].map { |play| "#{play}.#{condition}late(#{time})" }.join("\n")

      assert_same "#{PLAY}.#{condition}late(#{time})", "#{condition}late(#{time}) do\n#{plays}end"
      assert_same wanted, "#{condition}late(#{time}, :each) do\n#{plays}end"
    end
  end

  def test_other_changes_after_it
    assert_same "play :b4, :g4, :hold, :e4, :hold, :c4, :hold, :r", "#{PLAY}.late(0.125).reverse"
    assert_same "play :b4, :c4, :e5, :g5", "#{PLAY}.late(0.25).peek(at: 2, of: 2).plus(12)"
  end

  def test_mistakes
    wrong = "late takes a part of the time, from 0 to 1, such as late(0.125)"

    assert_equal wrong, error_from("#{PLAY}.late(2)")[:error]
    assert_equal wrong, error_from("#{PLAY}.late(:a)")[:error]
    assert_equal "late goes after a play, and the play needs parentheses: play(:c4, :e4).late",
                 error_from("play [:c4, :e4].late(0.5)")[:error]
    assert_match(/\Alate needs plays in a block, such as late\(0.125\) { play :c4 }/, error_from("late(0.5)")[:error])
  end
end
