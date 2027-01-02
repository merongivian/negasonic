# frozen_string_literal: true

require "test_helper"

# Patterns that last more or less than a cycle: play(:c4, :e4).expand(2), or expand(2) { play :c4, :e4 }
class ExpandTest < Minitest::Test
  include SongHelpers

  def lengths(code, cycles: 1)
    note_messages(code, cycles: cycles).map do |message|
      at, off = message.values_at(:at, :off).map { |time| (time - @start) / CYCLE }
      [at.round(4), (off - at).round(4)]
    end
  end

  def assert_same(song, other) = assert_equal(notes(song, cycles: 8), notes(other, cycles: 8))

  def test_each_cycle_plays_the_next_part
    assert_equal [[0, 37], [1, 41], [2, 37], [3, 41]], notes("play(60, 64).expand(2)", cycles: 4)
    assert_equal [[0, 37], [0.6667, 41], [1.3333, 44]], notes("play(60, 64, 67).expand(2)", cycles: 2)
  end

  def test_a_block_is_one_pattern
    assert_equal [[0, 37], [0.5, 41], [1, 44]], notes("expand(2) { play 60, 64; play 67 }", cycles: 2)
    assert_same "play(60, 64).expand(2)", "expand(2) { play 60, 64 }"
  end

  def test_decimals
    assert_equal [[0, 37], [0.75, 41], [1.5, 37], [2.25, 41], [3, 37], [3.75, 41]],
                 notes("play(60, 64).expand(1.5)", cycles: 4)
    assert_equal [0, 1.1, 2.2, 3.3, 4.4], notes("play(60).expand(1.1)", cycles: 5).map(&:first)
    assert_equal [[0, 37], [0.25, 41], [0.5, 37], [0.75, 41]], notes("play(60, 64).expand(0.5)")
    assert_equal [0, 0.4, 0.8, 1.2, 1.6], notes("expand(0.4) { play 60 }", cycles: 2).map(&:first)
  end

  def test_its_notes_are_longer
    assert_equal [[0, 1]], lengths("play(60).expand(2)", cycles: 2)
    assert_equal [[0, 1.5], [1.5, 1.5]], lengths("play(60, sustain: 1).expand(1.5)", cycles: 3)
    assert_equal [[0, 1.5], [1.5, 0.5]], lengths("play(60, :h, :h, 64, sustain: 1).expand(2)", cycles: 2)
  end

  def test_next_to_another_play_it_keeps_its_part
    assert_equal [[0, 37], [0.5, 44], [1, 41], [1.5, 44]], notes("play(60, 64).expand(2); play 67", cycles: 2)
  end

  def test_a_note_does_not_go_on_over_the_play_next_to_it
    assert_equal [[0, 0.5], [0.5, 0.25], [1.5, 0.25]], lengths("play(60).expand(2); play 67", cycles: 2)
    assert_equal [[0, 0.25], [0.5, 0.5], [1, 0.25]], lengths("play 67; play(60).expand(2)", cycles: 2)
  end

  def test_what_takes_turns_in_it_moves_on_when_it_starts_over
    assert_equal [[0, 37], [1, 44], [2, 41], [3, 44]], notes("play(alternate(60, 64), 67).expand(2)", cycles: 4)
    assert_equal [[0, 37], [1, 41]], notes("expand(2) { every(cycle: 2) { play 60, 64 } }", cycles: 4)
    assert_equal [[0, 37], [0.5, 41]], notes("expand(0.5) { play alternate(60, 64) }")
  end

  def test_the_changes_before_it_are_slower_too
    assert_equal [41, 37, 37, 41], notes("play(60, 64).every(cycle: 2).reverse.expand(2)", cycles: 4).map(&:last)
  end

  def test_the_changes_after_it_count_cycles
    assert_equal [49, 41, 49, 41], notes("play(60, 64).expand(2).every(cycle: 2) { it + 12 }", cycles: 4).map(&:last)
    assert_equal [[0.5, 37], [1, 44], [1.5, 41]],
                 notes("play(:r, 60, 64, 67).expand(2).every(cycle: 2, at: 2).reverse", cycles: 2)
  end

  def test_a_play_with_a_name
    assert_same "play(60, 64, 67, 69).expand(2).reverse", "low = play(60, 64, 67, 69)\nlow.expand(2)\nlow.reverse"
  end

  def test_in_some_cycles_it_goes_on_where_it_stopped
    slow = "play(60, 64).every(cycle: 2).expand(2)"

    assert_equal [[0, 37], [1, 37], [1.5, 41], [2, 41], [3, 37], [3.5, 41]], notes(slow, cycles: 4)
    assert_same slow, "play(60, 64).every(cycle: 2) { it.expand(2) }"
    assert_same slow, "every(cycle: 2).expand(2) { play 60, 64 }"
  end

  def test_inside_an_every_it_moves_on_when_it_plays
    assert_equal [[0, 37], [2, 41]], notes("every(cycle: 2) { expand(2) { play 60, 64 } }", cycles: 4)
  end

  def test_another_one_can_follow_it
    assert_equal [[0, 37], [1, 41]], notes("expand(2).every(cycle: 2) { play 60, 64 }", cycles: 4)
    assert_same "expand(2) { play 72, 76; play 79 }", "expand(2).plus(12) { play 60, 64; play 67 }"
  end

  def test_around_cycles_and_synths
    assert_equal [[0, 37], [0, 44], [1, 41], [1, 44]],
                 notes("expand(2) { cycle { play 60, 64 }; cycle { play 67, 67 } }", cycles: 2).sort
    assert_equal 2, notes("expand(2) { synth(:fm) { play 60, 64 } }", cycles: 2).size
  end

  def test_with_other_changes_around
    assert_same "play(:g4, :e4, :c4).expand(2)", "expand(2) { reverse { play :c4, :e4, :g4 } }"
    assert_same "play(72, 76).expand(2)", "plus(12) { play(60, 64).expand(2) }"
    assert_same "play(60, :r, 64).expand(2)", 'expand(2) { play(60, 64).rhythm("x.x") }'
    assert_same "expand(2) { play 60, 64 }", "riff = phrase { play 60; play 64 }\nplay(riff).expand(2)"
    assert_same "play(60, 64).expand(4)", "expand(2) { play(60, 64).expand(2) }"
  end

  def test_the_notes_of_a_maybe_play_together
    bars = notes("expand(2) { play maybe([60, 64]) }", cycles: 40).map { |at, _| at.floor }

    assert_operator bars.size, :>, 4
    assert_equal bars.select(&:even?).map { |bar| bar + 1 }, bars.select(&:odd?)
  end

  def test_mistakes
    wrong = "expand takes how many cycles it lasts, more than 0, such as expand(2)"
    ["play(60).expand(0)", "expand(-1) { play 60 }", "play(60).expand(:c4)", "play(60).every(cycle: 2).expand(0)"]
      .each { |song| assert_equal wrong, error_from(song)[:error], song }
    assert_includes error_from("expand(2)")[:error], "expand needs plays in a block, such as expand(2) { play :c4 }"
    assert_includes error_from("play(60) { expand(2) }")[:error], "goes around the play, or after it"
    assert_includes error_from("play(60).expand(2) { it.reverse }")[:error], "takes no block"
  end

  # For the editor, which turns it purple.
  def test_it_says_when_it_starts_over
    assert_equal [[0, "expand(2)", "{", "}"], [2, "expand(2)", "{", "}"]], starts("expand(2) { play 60 }", 4)
    assert_equal [0, 2], starts("play(60).expand(2)", 4).map(&:first)
    assert_equal [0, 2], starts("expand(2) { cycle { play 60 } }", 4).map(&:first)
    assert_empty starts("expand(0.5) { play 60 }", 4)
  end

  # The cycle in which each one starts, and its code.
  def starts(song, bars)
    @engine = nil
    made = run!("bpm 120\n#{song}")
    (0...bars).flat_map do |bar|
      found = engine.tick(made[:startsAt] + (bar * CYCLE) - 0.4).select { |message| message[:do] == "start" }
      found.map { |message| [bar, *code_of(message, made[:places], song.lines)] }
    end
  end

  def code_of(message, places, lines)
    message[:written].map { |number| places[number] }.map { |(line, from), (_, to)| lines[line - 2][from...to] }
  end
end
