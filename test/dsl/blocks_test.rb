# frozen_string_literal: true

require "test_helper"

# with_synth and with_fx: which synth plays, what it goes through, and the errors for getting them wrong.
class BlocksTest < Minitest::Test
  include SongHelpers

  def added(code)
    @engine = nil
    run!(code)[:messages]
  end

  # The path of each note's sound, such as "FM > Reverb".
  def paths(code)
    blocks = added(code).to_h { |message| [message[:id], message] }
    engine.tick(0.3).select { |message| message[:do] == "note" }.map { |note| path(blocks, note[:id]).join(" > ") }
  end

  def path(blocks, block) = block ? [blocks[block][:type], *path(blocks, blocks[block][:to])] : []

  def test_every_synth_can_be_used
    Negasonic::Sunvox::SYNTHS.each do |name, synth|
      note = synth.is_a?(Negasonic::Sunvox::DrumSynth) ? ":kick" : "40"

      assert_equal [synth.type], paths("with_synth(:#{name}) { play #{note} }")
    end
  end

  def test_every_effect_can_be_used
    Negasonic::Sunvox::EFFECTS.each do |name, effect|
      assert_equal ["Analog generator > #{effect.type}"], paths("with_fx(:#{name}) { play 60 }")
    end
  end

  def test_the_inner_effect_comes_first
    assert_equal ["FM > Distortion > Reverb"],
                 paths("with_fx(:reverb) { with_fx(:distortion) { with_synth(:fm) { play 60 } } }")
  end

  def test_several_effects_are_like_nested_ones
    several = "with_fx(reverb: { wet: 9 }, echo: { wet: 7 }) { with_synth(:fm) { play 60 } }"
    nested = "with_fx(:reverb, wet: 9) { with_fx(:echo, wet: 7) { with_synth(:fm) { play 60 } } }"
    assert_equal ["FM > Echo > Reverb"], paths(several)
    assert_equal added(nested), added(several)
  end

  def test_several_effects_by_name
    assert_equal ["FM > Echo > Echo > Reverb"], paths("with_fx(:reverb, :echo, :echo) { with_synth(:fm) { play 60 } }")
  end

  def test_effects_with_and_without_settings
    several = "with_fx(:reverb, echo: { wet: 7 }) { play 60 }"
    assert_equal added("with_fx(:reverb) { with_fx(:echo, wet: 7) { play 60 } }"), added(several)
  end

  def test_suggests_an_effect_among_several
    assert_equal "key not found: :ecko (KeyError)\nDid you mean?  :echo",
                 error_from("with_fx(:reverb, :ecko) { play 60 }")[:error]
  end

  def test_a_synth_with_effects_goes_through_them_from_left_to_right
    assert_equal ["FM > Distortion > Reverb"], paths("with_synth(:fm, fx: [:distortion, :reverb]) { play 60 }")
    assert_equal ["FM > Echo"], paths("with_synth(:fm, fx: :echo) { play 60 }")
    assert_equal ["FM"], paths("with_synth(:fm, fx: []) { play 60 }")
  end

  def test_the_effects_of_a_synth_with_settings
    nested = added("with_fx(:reverb, wet: 9) { with_fx(:echo, wet: 7) { with_synth(:fm, volume: 50) { play 60 } } }")

    ["{ echo: { wet: 7 }, reverb: { wet: 9 } }", "[echo: { wet: 7 }, reverb: { wet: 9 }]"].each do |fx|
      assert_equal nested, added("with_synth(:fm, volume: 50, fx: #{fx}) { play 60 }")
    end
    assert_equal ["FM > Echo > Reverb"], paths("with_synth(:fm, fx: [:echo, reverb: { wet: 9 }]) { play 60 }")
  end

  def test_the_effects_of_a_synth_come_before_the_ones_around_it
    assert_equal ["FM > Echo > Reverb"], paths("with_fx(:reverb) { with_synth(:fm, fx: :echo) { play 60 } }")
    assert_equal ["Analog generator", "FM > Echo"], paths("with_synth(:fm, fx: :echo) { play 60 }; play 60").sort
  end

  def test_suggests_an_effect_of_a_synth
    assert_equal "key not found: :ecko (KeyError)\nDid you mean?  :echo",
                 error_from("with_synth(:fm, fx: [:ecko]) { play 60 }")[:error]
  end

  def test_an_effect_inside_a_synth
    assert_equal ["FM > Echo"], paths("with_synth(:fm) { with_fx(:echo) { play 60 } }")
  end

  def test_synths_share_the_effect_around_them
    code = "with_fx(:reverb) { with_synth(:fm) { play 60 }; with_synth(:generator) { play 60 } }"
    assert_equal ["FM > Reverb", "Generator > Reverb"], paths(code)
    assert_equal(1, added(code).count { |message| message[:type] == "Reverb" })
  end

  def test_effects_only_reach_what_is_inside
    assert_equal ["Analog generator > Echo", "Analog generator"], paths("with_fx(:echo) { play 60 }; play 64")
  end

  def test_the_synth_goes_back_after_the_block
    assert_equal ["FM", "Generator", "Analog generator"].sort,
                 paths("with_synth(:fm) { play 60; with_synth(:generator) { play 60 } }; play 60").sort
  end

  def test_plays_use_one_synth_for_the_whole_block
    assert_equal(1, added("with_synth(:fm) { play 60; play 64; cycle { play 67 } }").size)
  end

  def test_equal_synths_stay_apart = assert_equal(2, added("2.times { with_synth(:fm) { play 60 } }").size)

  def test_every_synth_block_has_its_own_bar
    assert_equal([[0, 37], [0, 61], [0.5, 64]], notes("play 60; with_synth(:fm) { play 60; play 63 }"))
  end

  def test_effects_only_change_the_sound
    assert_equal [[0, 37], [0.5, 41]], notes("with_fx(:echo) { play 60 }; play 64")
  end

  def test_an_effect_on_one_note_of_a_cycle
    assert_equal ["Analog generator", "Analog generator > Echo"], paths("cycle { play 60; with_fx(:echo) { play 64 } }")
  end

  def test_settings
    song = "with_fx(:reverb, wet: 80) { with_synth(:fm, m_volume: 90, volume: 50) { play 60 } }"
    reverb, synth = added(song).map { |message| message[:values].to_h }

    assert_equal [80, 256, 90, 128], [reverb[1], reverb[:volume], synth[1], synth[:volume]]
  end

  def test_suggests_a_synth
    assert_equal "key not found: :fmm (KeyError)\nDid you mean?  :fm\n               :fmx",
                 error_from("with_synth(:fmm) { play 60 }")[:error]
  end

  def test_suggests_an_effect
    assert_equal "key not found: :reverbb (KeyError)\nDid you mean?  :reverb",
                 error_from("with_fx(:reverbb) { play 60 }")[:error]
  end

  def test_suggests_a_control
    assert_equal "key not found: :wett (KeyError)\nDid you mean?  :wet",
                 error_from("with_fx(:reverb, wett: 1) { play 60 }")[:error]
  end

  def test_rejects_a_setting_out_of_range
    assert_equal "wet must be a number from 0 to 256, not 999",
                 error_from("with_fx(:reverb, wet: 999) { play 60 }")[:error]
  end

  def test_rejects_a_bad_volume
    assert_equal "volume must be from 0 to 400 (100 is normal)",
                 error_from("with_synth(:fm, volume: -1) { play 60 }")[:error]
  end

  def test_needs_a_block
    assert_equal "with_synth needs a block, like with_synth(:fm) { play :c4 }", error_from("with_synth :fm")[:error]
    assert_equal "with_fx needs a block, like with_fx(:reverb) { play :c4 }", error_from("with_fx :reverb")[:error]
  end
end
