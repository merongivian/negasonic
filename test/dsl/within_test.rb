# frozen_string_literal: true

require "test_helper"

# within and part: only the notes that start in one part of the time play. The others are silent.
# SunVox's numbers for the default synth's 60, 62, 64 and 67 are 37, 39, 41 and 44.
class WithinTest < Minitest::Test
  include SongHelpers

  def test_within_plays_what_starts_in_its_time
    assert_equal [[0, 37], [0.25, 39]], notes("play within(60, 62, 64, 67, time: [0, 0.5])")
    assert_equal [[0.5, 41], [0.75, 44]], notes("play within(60, 62, 64, 67, time: [0.5, 1])")
    assert_equal [[0.3333, 39]], notes("play within(60, 62, 64, time: [1/3.0, 2/3.0])")
  end

  def test_its_time_is_the_one_of_its_notes
    assert_equal [[0, 37], [0.5, 39], [1, 37], [1.5, 39]],
                 notes("play 60, within(62, [64, 67], time: [0, 0.5])", cycles: 2)
  end

  def test_part_plays_the_next_part_in_each_cycle
    assert_equal [[0, 37], [1.25, 39], [2.5, 41], [3.75, 44], [4, 37]],
                 notes("play part(60, 62, 64, 67, of: 4)", cycles: 5)
    assert_equal [[0, 37], [0.25, 39], [1.5, 41], [1.75, 44]], notes("play part(60, 62, 64, 67, of: 2)", cycles: 2)
  end

  def test_as_a_block
    assert_equal [[0, 37], [0.5, 41]], notes("play 60\nwithin time: [0, 0.5] do\nplay 64\nplay 67\nend")
    assert_equal [[0, 37], [1.5, 41]], notes("part(of: 2) { play 60; play 64 }", cycles: 2)
  end

  def test_around_cycles_and_synths
    assert_equal [[0, 37], [1, 37]], notes("within(time: [0, 0.5]) { cycle { play 60, 64 } }", cycles: 2)
    assert_equal [[0, 37], [3, 41]], notes("part(of: 2) { cycle(expand: 2) { play 60, 64 } }", cycles: 4)
    assert_equal 1, notes("within(time: [0, 0.5]) { with_synth(:fm) { play 60, 64 } }").size
  end

  def test_an_alternate_inside_moves_on_in_every_cycle
    assert_equal [[0, 37], [1, 41], [2, 37]],
                 notes("play within(alternate(60, 64), 67, time: [0, 0.5])", cycles: 3)
  end

  def test_with_the_others
    assert_equal [[0, 37], [3.5, 41]], notes("play every(part(60, 64, of: 2), cycle: 3)", cycles: 4)
    assert_equal [[0, 37], [2, 37]], notes("play within(every(60, 64, cycle: 2), time: [0, 0.5])", cycles: 3)
    assert_equal [[0, 37]], notes("play within(within(60, 62, time: [0, 0.5]), 64, time: [0, 0.5])")
    assert_equal [[0, 37], [0, 41]], notes("play within(stack(60, 64), 67, time: [0, 0.5])").sort
  end

  def test_a_note_plays_whole_even_with_a_hold
    played = note_messages("cycle(sustain: 1) { play within(60, :h, :h, 64, time: [0, 0.25]) }")

    assert_equal([1.5], played.map { |m| (m[:off] - m[:at]).round(4) })
  end

  def test_the_punchcard_shows_what_does_not_play
    messages = run!("cycle(:punchcard) { play within(60, 64, time: [0, 0.5]) }") && engine.tick(0.3)
    bar = messages.find { |message| message[:do] == "bar" }

    assert_equal([true, false], bar[:notes].map { |note| note[:plays] })
  end

  # If it only failed while playing, it would stop the song.
  def test_mistakes
    ["[0.5, 0]", "[0, 2]", "[-1, 1]", "[0]", "0.5", "[0, 'x']", "nil"].each do |time|
      assert_equal "within needs two times from 0 to 1, as in within(:c4, :e4, time: [0, 0.5])",
                   error_from("play within(60, time: #{time})")[:error], time
    end
    ["0", "1.5", "'x'", "nil"].each do |of|
      assert_equal "part needs a whole number, as in part(:c4, :e4, of: 2)",
                   error_from("part(of: #{of}) { with_synth(:fm) { play 60 } }")[:error], of
    end
    assert_equal "Give the notes in brackets or in a block", error_from("play part(of: 2)")[:error]
  end
end
