# frozen_string_literal: true

require "test_helper"

# maybe: a note that plays only some of the times. maybe(:hat) is for one note, and cycle(:maybe) for all of them.
# SunVox's number for the default synth's 60 is 37.
class MaybeTest < Minitest::Test
  include SongHelpers

  def test_a_note_with_its_chance
    assert_equal [[0, 37]], notes("play 60, maybe(64, 0)")
    assert_equal [[0, 37], [0.5, 41]], notes("play 60, maybe(64, 1)")
  end

  def test_half_of_the_times
    assert_includes 50..150, notes("200.times { play maybe(60) }").size
    assert_includes 50..150, notes("cycle(:maybe) { 200.times { play 60 } }").size
    assert_includes 5..50, notes("200.times { play maybe(60, 0.1) }").size
  end

  def test_a_cycle_with_its_chance
    assert_equal([0, 1, 1], [0, 1, false].map { |chance| notes("cycle(maybe: #{chance}) { play 60 }").size })
  end

  def test_both_together
    assert_empty notes("cycle(maybe: 1) { play maybe(60, 0) }")
    assert_empty notes("cycle(maybe: 0) { play maybe(60, 1) }")
    assert_includes 20..90, notes("cycle(:maybe) { 200.times { play maybe(60) } }").size
  end

  # Each note of a list has its own chance.
  def test_with_lists_and_alternate
    assert_equal [[0, 37], [0.5, 41]], notes("play maybe([60, 64], 1)")
    assert_includes 50..150, notes("play maybe([60] * 200)").size
    assert_equal [[0, 37], [2, 37]], notes("play alternate(60, maybe(64, 0))", cycles: 3)
    assert_equal [[0, 37], [1, 41]], notes("play maybe(alternate(60, 64), 1)", cycles: 2)
  end

  def test_only_notes_are_skipped
    run!("cycle(maybe: 0) { play 60, :rest }")

    assert_equal(["rest"], engine.tick(0.3).map { |message| message[:do] })
  end
end
