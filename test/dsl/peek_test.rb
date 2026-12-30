# frozen_string_literal: true

require "test_helper"

# peek: cuts the time of its notes into equal parts, and plays only what starts in some of them.
# SunVox's numbers for the default synth's 60, 62, 64 and 67 are 37, 39, 41 and 44.
class PeekTest < Minitest::Test
  include SongHelpers

  def test_it_moves_to_the_next_part_in_each_cycle
    assert_equal [[0, 37], [1.25, 39], [2.5, 41], [3.75, 44], [4, 37]],
                 notes("play peek(60, 62, 64, 67, of: 4)", cycles: 5)
    assert_equal [[0, 37], [0.25, 39], [1.5, 41], [1.75, 44]], notes("play peek(60, 62, 64, 67, of: 2)", cycles: 2)
  end

  def test_at_stays_in_the_same_part
    assert_equal [[0.25, 39], [1.25, 39]], notes("play peek(60, 62, 64, 67, at: 2, of: 4)", cycles: 2)
    assert_equal [[0, 37], [0.25, 39]], notes("play peek(60, 62, 64, 67, at: 1, of: 2)")
  end

  def test_at_can_be_several_parts
    parts = { "[1, 3]" => [37, 41], "2..4" => [39, 41, 44], "1...3" => [37, 39], "1..4" => [37, 39, 41, 44] }
    parts.each do |at, played|
      assert_equal played, pitches("play peek(60, 62, 64, 67, at: #{at}, of: 4)"), at
    end
  end

  def test_the_parts_are_exact
    (1..12).each { |at| assert_equal 1, notes("play peek(#{(['60'] * 12).join(', ')}, at: #{at}, of: 12)").size, at }
  end

  def test_more_parts_than_notes_leaves_silent_cycles
    assert_equal [[0, 37], [2.5, 41]], notes("play peek(60, 64, of: 4)", cycles: 4)
  end

  def test_as_a_block_it_cuts_its_own_time
    assert_equal [[0, 37], [0.5, 41]], notes("play 60\npeek at: 1, of: 2 do\nplay 64\nplay 67\nend")
    assert_equal [[0, 37], [1.5, 41]], notes("peek(of: 2) { play 60; play 64 }", cycles: 2)
  end

  def test_around_cycles_and_synths
    assert_equal [[0, 37], [1, 37]], notes("peek(at: 1, of: 2) { cycle { play 60, 64 } }", cycles: 2)
    assert_equal [[0, 37], [3, 41]], notes("peek(of: 2) { cycle(expand: 2) { play 60, 64 } }", cycles: 4)
    assert_equal 1, notes("peek(at: 1, of: 2) { with_synth(:fm) { play 60, 64 } }").size
  end

  def test_an_alternate_inside_moves_on_in_every_cycle
    assert_equal [[0, 37], [1, 41], [2, 37]], notes("play peek(alternate(60, 64), 67, at: 1, of: 2)", cycles: 3)
  end

  def test_with_the_others
    assert_equal [[0, 37], [3.5, 41]], notes("play every(peek(60, 64, of: 2), cycle: 3)", cycles: 4)
    assert_equal [[0, 37], [2, 37]], notes("play peek(every(60, 64, cycle: 2), at: 1, of: 2)", cycles: 3)
    assert_equal [[0, 37]], notes("play peek(peek(60, 62, at: 1, of: 2), 64, at: 1, of: 2)")
    assert_equal [[0, 37], [0, 41]], notes("play peek(stack(60, 64), 67, at: 1, of: 2)").sort
  end

  def test_a_note_plays_whole_even_with_a_hold
    played = note_messages("cycle(sustain: 1) { play peek(60, :h, :h, 64, at: 1, of: 4) }")

    assert_equal([1.5], played.map { |m| (m[:off] - m[:at]).round(4) })
  end

  def test_the_punchcard_shows_what_does_not_play
    messages = run!("cycle(:punchcard) { play peek(60, 64, at: 1, of: 2) }") && engine.tick(0.3)
    bar = messages.find { |message| message[:do] == "bar" }

    assert_equal([true, false], bar[:notes].map { |note| note[:plays] })
  end

  # If it only failed while playing, it would stop the song.
  def test_mistakes
    ["0", "1.5", "'x'", "nil"].each do |of|
      assert_equal "of must be a whole number, as in peek(:c4, :e4, of: 2)",
                   error_from("peek(of: #{of}) { with_synth(:fm) { play 60 } }")[:error], of
    end
    ["0", "5", "[1, 5]", "2..5", "0..2", "3..1", "2..", "1.5", "[]", "'x'"].each do |at|
      assert_equal "at must be from 1 to 4, because of is 4", error_from("play peek(60, at: #{at}, of: 4)")[:error], at
    end
    assert_equal "Give the notes in brackets or in a block", error_from("play peek(of: 2)")[:error]
  end
end
