# frozen_string_literal: true

require "test_helper"

# attack and release: how fast a note comes in, and how long it rings after its end. They can be set on
# with_synth, cycle and play, and the closest one to the note counts.
class EnvelopeTest < Minitest::Test
  include SongHelpers

  ATTACK = 3 # their numbers in SunVox's Generator
  RELEASE = 4

  # The [attack, release] of the synth that plays each note.
  def envelopes(code, attack: ATTACK, release: RELEASE)
    @engine = nil
    synths = run!(code)[:messages].to_h { |message| [message[:id], message[:values].to_h] }
    notes = engine.tick(0.3).select { |message| message[:do] == "note" }
    notes.map { |note| synths[note[:id]].values_at(attack, release) }
  end

  def test_the_closest_one_to_the_note_counts
    assert_equal [[1, 2], [1, 3], [4, 3]], envelopes(<<~SONG)
      with_synth(:generator, attack: 1, release: 2) do
        play 60
        cycle(release: 3) { play 60; play 60, attack: 4 }
      end
    SONG
  end

  # These are the normal ones of the generator.
  def test_a_cycle_inside_another_has_its_own
    assert_equal [[0, 5]], envelopes("with_synth(:generator) { cycle(attack: 9) { cycle { play 60 } } }")
  end

  def test_it_goes_through_the_same_effects
    messages = run!("with_fx(:echo) { with_synth(:generator) { play 60; play 60, release: 9 } }")[:messages]

    assert_equal([nil, 1, 1], messages.map { |message| message[:to] })
  end

  # Another synth would let a note ring on, but SunVox can only load so many.
  def test_notes_with_the_same_values_share_a_synth
    song = "with_synth(:generator, release: 9) { 4.times { play 60, release: 9; play 60; play 60, attack: 5 } }"

    assert_equal 2, run!(song)[:messages].size
  end

  def test_the_same_names_on_every_synth_that_has_them
    assert_equal [[7, 8]], envelopes("with_synth(:fm) { play 60, attack: 7, release: 8 }", attack: 6, release: 9)
    assert_equal [[7, 8]], envelopes("with_synth(:fm, attack: 7, release: 8) { play 60 }", attack: 6, release: 9)
    assert_equal [[7, 8]], envelopes("with_synth(:fmx) { play 60, attack: 7, release: 8 }", attack: 18, release: 33)
    %i[analog generator kicker spectra_voice].each do |synth|
      refute error_line("with_synth(:#{synth}) { play 40, attack: 1, release: 1 }")
    end
  end

  def error_line(code) = engine.run(code) { 0.0 }[:line]

  def test_mistakes
    assert_equal "attack must be a number from 0 to 512, not 900",
                 error_from("with_synth(:fm) { play 60, attack: 900 }")[:error]
    assert_equal 2, error_line("bpm 120\nwith_synth(:drums) { play :kick, release: 9 }")
  end
end
