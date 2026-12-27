# frozen_string_literal: true

require "test_helper"

# The synth, effects and volume of an instrument, and the errors for getting them wrong.
class InstrumentTest < Minitest::Test
  include SongHelpers

  def devices(code) = run!(code)[:messages].first[:devices]
  def types(code) = devices(code).map { |d| d[:type] }

  def test_every_synth_can_be_used
    Negasonic::SYNTHS.each do |name, synth|
      @engine = nil

      assert_equal synth.type, types("with_instrument(:a, synth: :#{name}) {}").first
    end
  end

  def test_every_effect_can_be_used
    Negasonic::EFFECTS.each do |name, effect|
      @engine = nil

      assert_equal effect.type, types("with_instrument(:a, fx: :#{name}) {}")[1]
    end
  end

  def test_effects_run_in_order_and_end_with_volume
    assert_equal %w[FM Distortion Reverb Amplifier],
                 types("with_instrument(:a, synth: :fm, fx: [:distortion, :reverb]) {}")
  end

  def test_effects_in_a_block_run_in_order
    assert_equal %w[FM Reverb Echo Amplifier],
                 types("with_instrument(:a, synth: :fm, fx: fx { reverb; echo }) {}")
  end

  def test_tremolo
    assert_equal ["Analog generator", "LFO", "Amplifier"], types("with_instrument(:a, fx: fx { lfo freq: 40 }) {}")
  end

  def test_settings
    song = "with_instrument(:a, synth: synth(:fm, m_volume: 90), fx: fx { reverb wet: 80 }, volume: 50) {}"
    synth, reverb, volume = devices(song).map { |device| device[:values].to_h }

    assert_equal [90, 80, 128], [synth[1], reverb[1], volume[0]]
  end

  def test_play_without_an_instrument_uses_a_default_one
    assert_equal ["default"], run!("play 60; cycle { play 64 }")[:instruments]
  end

  def test_suggests_an_effect
    assert_equal "key not found: :reverbb (KeyError)\nDid you mean?  :reverb",
                 error_from("with_instrument(:a, fx: :reverbb) {}")[:error]
  end

  def test_suggests_an_effect_inside_fx
    assert_match(/undefined .*'reverbb'.*\nDid you mean\?  reverb/, error_from("fx { reverbb }")[:error])
  end

  def test_suggests_a_control
    assert_equal "key not found: :wett (KeyError)\nDid you mean?  :wet",
                 error_from("fx { reverb wett: 1 }")[:error]
  end

  def test_suggests_a_synth_with_settings
    assert_equal "key not found: :fmm (KeyError)\nDid you mean?  :fm\n               :fmx",
                 error_from("synth(:fmm, m_volume: 90)")[:error]
  end

  def test_rejects_a_setting_out_of_range
    assert_equal "wet must be a number from 0 to 256, not 999", error_from("fx { reverb wet: 999 }")[:error]
  end

  def test_rejects_a_bad_volume
    assert_equal "volume must be from 0 to 400 (100 is normal)",
                 error_from("with_instrument(:a, volume: -1) {}")[:error]
  end

  def test_rejects_two_instruments_with_one_name
    assert_equal "There are two instruments called :a",
                 error_from("with_instrument(:a) {}; with_instrument(:a) {}")[:error]
  end

  def test_fx_needs_a_block
    assert_equal "fx needs a block, like fx { reverb wet: 80 }", error_from("fx")[:error]
  end
end
