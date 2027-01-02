# frozen_string_literal: true

require "test_helper"

# Changing the song while it plays: the new one carries on right away, from the same place in the bar.
class ChangeTest < Minitest::Test
  include SongHelpers

  FOUR = "bpm 120\n4.times { play 60 }"

  # Runs `before`, and changes it to `after` some seconds into the song. Returns the messages of the change.
  def change(before, after, seconds)
    @start = run!(before)[:startsAt]
    now = @start + seconds
    0.step(now, 0.05) { |time| engine.tick(time) }
    run!(after, now)[:messages]
  end

  # As [seconds into the song, SunVox note].
  def played(messages)
    messages.select { |m| m[:do] == "note" }.map { |m| [(m[:at] - @start).round(3), m[:note]] }
  end

  def find(messages, kind) = messages.select { |message| message[:do] == kind }

  def test_the_new_song_carries_on_in_the_same_bar
    messages = change(FOUR, "bpm 120\n4.times { play 64 }", 0.7)

    assert_equal [[1.0, 41], [1.5, 41]], played(messages)
    assert_equal [[2.0, 41], [2.5, 41], [3.0, 41], [3.5, 41]], played(engine.tick(@start + 1.6))
  end

  def test_the_old_notes_are_forgotten_from_the_change_on
    change, = messages = change(FOUR, FOUR, 0.7)

    assert_equal "change", change[:do]
    assert_in_delta @start + 0.9, change[:at]
    assert(find(messages, "note").all? { |note| note[:at] >= change[:at] })
  end

  # Reading a big song can take longer than the time until the change, and then its first notes would be late.
  def test_it_asks_for_the_time_once_the_song_is_read
    change(FOUR, FOUR, 0.7)

    assert_equal(false, engine.run("play :c4\nplay :nothing") { flunk "asked too soon" }[:ok])
  end

  # Nothing is sent while it reads, so the old song still owes the notes until the change.
  def test_the_old_song_plays_until_the_change
    @start = run!(FOUR)[:startsAt]
    engine.tick(@start + 1.45)
    messages = run!("bpm 120\n4.times { play 64 }", @start + 1.85)[:messages]
    old, new = messages.slice_before { |message| message[:do] == "change" }.map { |part| played(part) }

    assert_equal [2.0, 37], old.first
    assert_equal [[2.5, 41], [3.0, 41], [3.5, 41]], new
  end

  # Moving a slider plays the song again, and its melody has to stay.
  def test_playing_it_again_keeps_the_random_notes
    code = "play *scale(:c4, :major).shuffle"
    first = played_from(engine.run(code) { 0.0 })
    again = Array.new(5) { played_from(engine.run("#{code} ", again: true) { 0.0 }) }

    assert_equal [first], again.uniq
    refute_equal [first], Array.new(5) { played_from(engine.run(code) { 0.0 }) }.uniq
  end

  def played_from(result)
    engine.tick(result[:startsAt] + 3.8).select { |m| m[:do] == "note" }.last(8).map { |m| m[:note] }
  end

  # The next bar was sent already, so the new song has to send it again.
  def test_just_before_the_next_bar
    assert_equal [[2.0, 41], [2.5, 41], [3.0, 41], [3.5, 41]], played(change(FOUR, "bpm 120\n4.times { play 64 }", 1.7))
  end

  def test_a_long_cycle_keeps_its_place
    long = "bpm 120\ncycle { expand(4) { play 60; play 62; play 64; play 65 } }"
    change(long, long.sub("65", "67"), 4.5)

    assert_equal [[6.0, 44]], played(engine.tick(@start + 5.6))
  end

  # At 2.9 it was 0.45 into the second bar, which is 1.8 seconds into a slower one.
  def test_another_tempo_keeps_the_place_in_the_bar
    messages = change(FOUR, "bpm 60\n4.times { play 60 }", 2.7)

    assert_equal [[3.1, 37], [4.1, 37]], played(messages)
    assert_equal [[5.1, 37], [6.1, 37], [7.1, 37], [8.1, 37]], played(engine.tick(@start + 4.7))
  end

  def test_changes_do_not_move_the_beat
    start = run!(FOUR)[:startsAt]
    300.times { |i| run!(FOUR, start + (i * 0.37)) }

    engine.tick(start + 111).each { |note| assert_in_delta 0, ((note[:at] - start + 0.25) % 0.5) - 0.25, 1e-6 }
  end

  def test_after_stop_a_song_starts_from_the_beginning
    change(FOUR, FOUR, 0.7)
    engine.stop(@start + 1)

    assert_empty find(run!(FOUR, 9)[:messages], "change")
    assert_equal [9.3, 9.8], find(engine.tick(9), "note").map { |note| note[:at].round(3) }.first(2)
  end
end
