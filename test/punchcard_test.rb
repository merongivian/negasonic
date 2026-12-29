# frozen_string_literal: true

require "test_helper"

# What the page needs to draw the punchcards: the notes of the cycles that ask for one, and when the bars start.
class PunchcardTest < Minitest::Test
  include SongHelpers

  def punchcard(code, now = 0.0) = run!("bpm 120\n#{code}", now)[:punchcard]

  def cards(code) = punchcard(code)[:cycles]

  # The notes of a cycle, each as [position, length, name], in bars.
  def drawn(notes, synth: :fm, **options)
    settings = { punchcard: true, **options }.map { |name, value| "#{name}: #{value}" }.join(", ")
    card = cards("with_synth(:#{synth}) { cycle(#{settings}) { play #{notes} } }").first
    card[:turns].first.map { |note| note.values_at(:at, :length, :name) }
  end

  # When the notes of the first 10 bars play, or are skipped.
  def times(messages, kind)
    all = messages.select { |message| message[:do] == kind }.map { |message| message[:at].round(4) }
    all.uniq.select { |at| at < 20.3 }
  end

  def test_only_the_cycles_that_ask_for_it
    assert_empty cards("play 60; cycle { play 60 }; cycle(punchcard: false) { play 60 }")
    assert_equal 1, cards("cycle(punchcard: true) { play 60 }; cycle { play 60 }").size
  end

  def test_the_option_can_be_a_number_too
    assert_equal 1, cards("cycle(punchcard: 1) { play 60 }; cycle(punchcard: 0) { play 60 }").size
  end

  def test_how_long_it_is_and_how_often_it_plays
    card = cards("with_synth(:drums) { cycle(expand: 2, every: 3, punchcard: true) { play :hat } }").first

    assert_equal [2, 3], card.values_at(:bars, :every)
  end

  # Counting from 0, like the editor. The first line is the tempo.
  def test_the_line_that_the_cycle_ends_on
    song = "cycle(punchcard: true) { play 60 }\ncycle(punchcard: true) do\n  play 60\nend\n"

    assert_equal([1, 4], cards(song).map { |card| card[:line] })
  end

  def test_cycles_made_by_a_loop_end_on_the_same_line
    song = "[60, 64].each do |note|\n  cycle(punchcard: true) do\n    play note\n  end\nend"

    assert_equal([4, 4], cards(song).map { |card| card[:line] })
  end

  # Ruby doesn't say which of the two this is.
  def test_two_cycles_on_a_line_when_only_one_is_made
    assert_equal 1, cards("true ? cycle(punchcard: true) { play 60 } : cycle { play 64 }").first[:line]
  end

  def test_the_notes_with_their_real_length
    assert_equal [[0, 0.25, "kick"], [0.5, 0.125, "hat"]], drawn("[:kick], [:hat, :rest]", synth: :drums)
    assert_equal [[0, 1.5, "c4"], [1.5, 0.5, "e4"]], drawn(":c4, :h, :h, :e4", expand: 2, sustain: 1)
  end

  def test_the_names_of_the_notes
    %i[analog fm fmx generator kicker spectra_voice].each do |synth|
      assert_equal %w[c4 cs3 a4], drawn(":c4, 49, 69", synth: synth).map(&:last), synth
    end
    assert_equal ["30"], drawn("30", synth: :drums).map(&:last)
  end

  def test_notes_that_may_be_skipped_are_there_too
    assert_equal(1, drawn("60", maybe: 0).size)
    assert_equal(2, drawn("60, maybe(64, 0)").size)
  end

  # So that the page can dim them. It shows a bar ahead, so it needs to know those of the next bar too.
  def test_the_skipped_notes_of_this_bar_and_the_next
    run!("bpm 120\ncycle(:punchcard) { play 60, maybe(64, 0) }")
    skipped = engine.tick(0.3).select { |message| message[:do] == "skip" }

    assert_equal([[41, 1.3, 1.8], [41, 3.3, 3.8]], skipped.map { |skip| skip.values_at(:note, :at, :off) })
  end

  # What a bar says about the next one is what then happens: every note either plays or is skipped.
  def test_what_is_skipped_in_the_next_bar_stays_skipped
    run!("bpm 120\ncycle(:maybe, :punchcard) { 16.times { play 60 } }")
    messages = (0..9).flat_map { |bar| engine.tick(bar * CYCLE) }
    skipped, played = %w[skip note].map { |kind| times(messages, kind) }

    assert_empty skipped & played
    assert_equal 160, (skipped | played).size
  end

  def test_only_punchcards_need_the_skipped_notes
    run!("cycle { play maybe(60, 0) }")

    assert_empty engine.tick(0.3)
  end

  def test_every_turn_of_alternate
    card = cards("cycle(punchcard: true) { play alternate(:c4, :e4), alternate(:g4, :rest, :b4) }").first

    assert_equal([%w[c4 g4], %w[e4], %w[c4 b4], %w[e4 g4], %w[c4], %w[e4 b4]],
                 card[:turns].map { |notes| notes.map { |note| note[:name] } })
  end

  def test_a_cycle_of_rests_has_no_card = assert_empty(cards("cycle(punchcard: true) { play :r }"))

  # What plays can be found in its card.
  def test_a_note_and_its_card_have_the_same_track_and_number
    card = cards("with_synth(:drums) { cycle(punchcard: true) { play :snare } }").first
    note = engine.tick(0.3).find { |message| message[:do] == "note" }

    assert_equal note.values_at(:track, :note), [card[:track], card[:turns].first.first[:note]]
  end

  def test_the_first_bar_and_its_length
    assert_equal [0.3, 2.0], punchcard("play 60").values_at(:start, :bar)
  end

  def test_a_change_keeps_counting_the_same_bars
    start = punchcard("play 60")[:start]
    (0..60).each { |i| engine.tick(i * 0.1) }

    assert_in_delta start, punchcard("play 64", 6.0)[:start]
  end
end
