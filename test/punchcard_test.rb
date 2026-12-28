# frozen_string_literal: true

require "test_helper"

# What the page needs to draw the punchcard: the notes of every cycle, and when its bars start.
class PunchcardTest < Minitest::Test
  include SongHelpers

  def punchcard(code, now = 0.0) = run!("bpm 120\n#{code}", now)[:punchcard]

  def cards(code) = punchcard(code)[:cycles]

  # Each note as [position, length, name], in bars.
  def drawn(code) = cards(code).map { |card| card[:notes].map { |note| note.values_at(:at, :length, :name) } }

  def test_one_card_for_each_cycle
    song = "with_synth(:drums) { play :kick; cycle(expand: 2, every: 3) { play :hat } }; with_synth(:fm) { play :c4 }"

    assert_equal([[:drums, 1, 1], [:drums, 2, 3], [:fm, 1, 1]],
                 cards(song).map { |card| card.values_at(:synth, :bars, :every) })
  end

  def test_the_notes_with_their_real_length
    assert_equal [[[0, 0.25, "kick"], [0.5, 0.125, "hat"]]],
                 drawn("with_synth(:drums) { play :kick; play :hat, :rest }")
    assert_equal [[[0, 1.5, "c4"], [1.5, 0.5, "e4"]]], drawn("cycle(expand: 2, sustain: 1) { play :c4, :h, :h, :e4 }")
  end

  def test_the_names_of_the_notes
    %i[analog fm fmx generator kicker spectra_voice].each do |synth|
      notes = drawn("with_synth(:#{synth}) { play :c4, 49, 69 }").first

      assert_equal %w[c4 cs3 a4], notes.map(&:last), synth
    end
    assert_equal "30", drawn("with_synth(:drums) { play 30 }").dig(0, 0, 2)
  end

  def test_notes_that_may_be_skipped_are_there_too = assert_equal(1, drawn("cycle(probability: 0) { play 60 }").size)

  def test_a_cycle_of_rests_has_no_card = assert_empty(cards("cycle { play :r }"))

  # What plays can be found in its card.
  def test_a_note_and_its_card_have_the_same_track_and_number
    card = cards("with_synth(:drums) { play :snare }").first
    note = engine.tick(0.3).find { |message| message[:do] == "note" }

    assert_equal note.values_at(:track, :note), [card[:track], card[:notes].first[:note]]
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
