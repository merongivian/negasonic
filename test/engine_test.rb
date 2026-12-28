# frozen_string_literal: true

require "test_helper"

# Running, changing and stopping songs, and what happens after a mistake.
class EngineTest < Minitest::Test
  include SongHelpers

  def test_the_example_song_works = run!(File.read(File.expand_path("../browser/example.rb", __dir__)))

  def test_says_if_there_is_nothing_to_play
    ["", "# play 60", "with_synth(:fm) {}"].each { |code| assert run!(code)[:silent], code }
    refute run!("play 60")[:silent]
  end

  # The bars, counted from 0, in which a block starts: with_synth, with_fx or cycle.
  def bars_that_start(code, bars = 8)
    @engine = nil
    start = run!("bpm 120\n#{code}")[:startsAt]
    messages = (0...bars).flat_map { |bar| engine.tick(start + (bar * CYCLE) - 0.4) }
    messages.select { |message| message[:do] == "start" }.map { |message| ((message[:at] - start) / CYCLE).round }
  end

  def test_blocks_start_with_their_cycles
    assert_equal [0, 1, 2], bars_that_start("with_synth(:fm) { play 60 }", 3)
    assert_equal [0, 4], bars_that_start("with_fx(:eq) { cycle(expand: 4) { play 60 } }")
    assert_equal [0, 2, 4, 6], bars_that_start("cycle(every: 2) { play 60 }")
    assert_equal [0, 3, 4, 6], bars_that_start("cycle(expand: 4) { play 60 }; cycle(every: 3) { play 60 }", 7)
  end

  def test_a_song_without_blocks_has_no_starts = assert_empty(bars_that_start("2.times { play 60 }"))

  def test_blocks_that_start_together_come_once
    start = run!("with_fx(:eq) { with_synth(:fm) { play 60 }; cycle { play 60 } }")[:startsAt]
    starts = engine.tick(start).select { |message| message[:do] == "start" }

    assert_equal([6], starts.map { |message| message[:written].uniq.size })
  end

  def test_new_code_starts_on_the_next_cycle
    start = run!("bpm 120; play 60")[:startsAt]
    engine.tick(start)
    assert_in_delta start + CYCLE, run!("bpm 120; play 64", start + 0.7)[:startsAt]
    assert_equal([41], engine.tick(start + CYCLE - 0.1).map { |m| m[:note] })
  end

  def test_a_mistake_keeps_the_old_song
    start = run!("play 60")[:startsAt]
    error_from("playy 64")

    assert_equal([37], engine.tick(start - 0.1).map { |m| m[:note] })
  end

  def test_exit_keeps_the_old_song
    start = run!("play 60")[:startsAt]
    error_from("exit")

    assert_equal([37], engine.tick(start - 0.1).map { |m| m[:note] })
  end

  def test_exit_is_a_mistake
    result = error_from("play 60\nexit")

    assert_equal ["A song can't use exit. Press Stop to end it.", 2], result.values_at(:error, :line)
  end

  def test_says_which_line_has_the_mistake = assert_equal(2, error_from("play 60\nplayy 64")[:line])

  def test_a_syntax_error_says_what_is_wrong_and_where
    result = error_from("play 60\nplay (")

    assert_equal ["expected a matching `)` (SyntaxError)", 2], result.values_at(:error, :line)
  end

  def test_a_missing_end_points_to_where_the_block_starts
    assert_equal 2, error_from("bpm 120\ncycle do\n  play 60\n")[:line]
  end

  # Ruby colors some errors for a terminal, and the page isn't one.
  def test_errors_have_no_terminal_colors
    assert_equal "loud (RuntimeError)", error_from('raise "\e[1;31mloud\e[m"')[:error]
  end

  def test_stops_endless_loops
    ["loop { 1 }", "while true\n  1\nend", "def again = loop { 1 }\nagain", "cycle { loop { play 60 } }"].each do |code|
      assert_match(/endless loop/, error_from(code)[:error], code)
    end
  end

  def test_a_song_with_many_notes_is_not_an_endless_loop = assert_equal(50_000, pitches("play [60] * 50_000").size)

  def test_a_song_can_use_eval = assert_equal([37], pitches('eval("play 60")'))

  def test_limits_cycles_to_sunvox_tracks
    assert_match(/33 cycles/, error_from("33.times { cycle { play 60 } }")[:error])
  end

  def test_every_cycle_gets_its_own_track
    assert_equal([0, 1, 2], note_messages("play 60; 2.times { cycle { play 64 } }").map { |m| m[:track] })
  end

  def test_bpm
    first, second = note_messages("bpm 60; play 60", cycles: 4).map { |message| message[:at] }

    assert_in_delta 4.0, second - first
  end

  def test_does_not_drift
    start = run!("bpm 120; play 60")[:startsAt]
    times = (0..5000).flat_map { |i| engine.tick(i * 0.05) }.map { |m| m[:at] }
    assert_operator times.size, :>, 100
    times.each_with_index { |at, i| assert_in_delta start + (i * CYCLE), at, 1e-6 }
  end

  def test_carries_on_from_now_after_a_long_pause
    run!("bpm 120; play 60")
    late = (0..60).flat_map { |i| engine.tick(100 + (i * 0.05)) }.map { |m| m[:at] }
    assert_includes 1..2, late.size
    assert(late.all? { |at| at >= 100 })
  end

  def test_no_notes_after_stop
    run!("play 60")
    engine.stop(1)
    assert_empty engine.tick(10)
  end
end
