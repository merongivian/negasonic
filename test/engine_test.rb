# frozen_string_literal: true

require "test_helper"

# Running, changing and stopping songs, and what happens after a mistake.
class EngineTest < Minitest::Test
  include SongHelpers

  def actions(messages) = messages.map { |m| m[:do] }

  def test_the_example_song_works
    assert_equal(%w[drums bass lead],
                 run!(File.read(File.expand_path("../browser/example.rb", __dir__)))[:instruments])
  end

  def test_changing_a_control_keeps_the_sound
    code = "with_instrument(:a, synth: :fm, fx: fx { reverb wet: %d }) { play 60 }"
    run!(code % 10)
    changed = run!(code % 90, 0.1)[:messages]
    assert_equal ["control"], actions(changed)
    assert_equal 90, changed.first[:value]
  end

  def test_changing_the_synth_replaces_it
    run!("with_instrument(:a, synth: :fm) { play 60 }")
    assert_equal %w[build release], actions(run!("with_instrument(:a, synth: :generator) { play 60 }", 0.1)[:messages])
  end

  def test_removing_an_instrument_releases_it
    run!("with_instrument(:a) { play 60 }; with_instrument(:b) { play 64 }")
    assert_equal ["release"], actions(run!("with_instrument(:a) { play 60 }", 0.1)[:messages])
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

  def test_stops_endless_loops = assert_match(/endless loop/, error_from("loop { 1 }")[:error])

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

  def test_stop
    run!("play 60")
    engine.stop(0)
    assert_empty engine.tick(10)
  end

  def test_the_song_goes_on_while_it_fades_out
    run!("bpm 120; play 60")
    engine.tick(0)
    messages = engine.stop(2)
    assert_equal %w[note stop], actions(messages)
    assert_in_delta 2.3, messages.first[:at]
    assert_in_delta 0.5, messages.last[:fade]
  end

  def test_stop_without_a_song = assert_equal(%w[stop], actions(engine.stop(0)))
end
