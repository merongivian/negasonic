# frozen_string_literal: true

require "test_helper"

# The name of a setting alone turns it on: cycle(:punchcard) is cycle(punchcard: true).
class TurnedOnTest < Minitest::Test
  include SongHelpers

  def test_a_cycle
    assert_same_song "cycle(punchcard: true, expand: 2) { play 60 }", "cycle(:punchcard, expand: 2) { play 60 }"
    assert_same_song "cycle(sustain: true, punchcard: true) { play 60 }", "cycle(:sustain, :punchcard) { play 60 }"
  end

  def test_a_synth
    assert_same_song "with_synth(:kicker, no_click: true, volume: 50) { play 60 }",
                     "with_synth(:kicker, :no_click, volume: 50) { play 60 }"
  end

  def test_an_effect
    assert_same_song "with_fx(:reverb, freeze: true) { play 60 }", "with_fx(:reverb, :freeze) { play 60 }"
    assert_same_song "with_fx(:reverb, freeze: true, wet: 50) { play 60 }",
                     "with_fx(:reverb, :freeze, wet: 50) { play 60 }"
  end

  def test_it_belongs_to_the_effect_before_it
    several = "with_fx(delay: { inverse: true }, reverb: { freeze: true }, echo: { wet: 50 }) { play 60 }"

    assert_same_song several, "with_fx(:delay, :inverse, :reverb, :freeze, echo: { wet: 50 }) { play 60 }"
  end

  def test_the_effects_of_a_synth
    assert_same_song "with_synth(:fm, fx: [{ reverb: { wet: 50, freeze: true } }, :echo]) { play 60 }",
                     "with_synth(:fm, fx: [{ reverb: { wet: 50 } }, :freeze, :echo]) { play 60 }"
  end

  # A wave shaper has a dc_blocker too.
  def test_the_name_of_an_effect_is_always_the_effect
    assert_same_song "with_fx(wave_shaper: {}, dc_blocker: {}) { play 60 }",
                     "with_fx(:wave_shaper, :dc_blocker) { play 60 }"
  end

  def test_a_setting_that_is_not_on_or_off
    assert_equal error_from("with_synth(:generator, waveform: true) { play 60 }")[:error],
                 error_from("with_synth(:generator, :waveform) { play 60 }")[:error]
    assert_equal error_from("cycle(expand: true) { play 60 }")[:error],
                 error_from("cycle(:expand) { play 60 }")[:error]
  end

  private

  def assert_same_song(expected, code)
    assert_equal(*[expected, code].map { |song| outcome(song) })
  end

  def outcome(song)
    messages = note_messages(song).map { |note| note.except(:written) }
    result = Negasonic::Engine.new.run(song) { 0.0 }
    [messages, result[:messages].map { |message| message.except(:written) }, result[:punchcard]]
  end
end
