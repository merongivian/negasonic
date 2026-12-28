# frozen_string_literal: true

require "test_helper"

# What happens to the blocks that are already loaded when a changed song arrives.
class RackTest < Minitest::Test
  include SongHelpers

  # The messages for changing one song into another, without their times.
  def changes(before, after)
    @engine = nil
    @ids = run!(before)[:messages].to_h { |message| [message[:id], message[:type]] }
    messages = run!(after, 0.1)[:messages].reject { |message| %w[change note].include?(message[:do]) }
    messages.map { |message| message.except(:at, :fade, :values) }
  end

  def connect(block, target) = { do: "connect", id: block, to: target }
  def release(block) = { do: "release", id: block }

  FM = "with_synth(:fm) { play 60 }"
  BASS = "with_synth(:analog) { play 40 }"

  def test_the_same_song_changes_nothing = assert_empty(changes("with_fx(:echo) { #{FM} }", "with_fx(:echo) { #{FM} }"))

  def test_only_notes_changed = assert_empty(changes(FM, "with_synth(:fm) { play 64, 67 }"))

  def test_a_new_setting_keeps_the_block
    assert_equal [{ do: "control", id: 1, control: 1, value: 90 }],
                 changes("with_fx(:reverb, wet: 10) { #{FM} }", "with_fx(:reverb, wet: 90) { #{FM} }")
  end

  def test_a_new_volume_keeps_the_block
    assert_equal [{ do: "control", id: 1, control: :volume, value: 128 }],
                 changes(FM, "with_synth(:fm, volume: 50) { play 60 }")
  end

  def test_another_synth_replaces_it
    assert_equal [{ do: "add", id: 2, type: "Generator", to: nil }, release(1)],
                 changes(FM, "with_synth(:generator) { play 60 }")
  end

  def test_an_effect_around_a_synth_keeps_the_synth
    assert_equal [{ do: "add", id: 2, type: "Echo", to: nil }, connect(1, 2)], changes(FM, "with_fx(:echo) { #{FM} }")
  end

  def test_removing_an_effect_keeps_the_synth
    assert_equal [connect(2, nil), release(1)], changes("with_fx(:echo) { #{FM} }", FM)
  end

  def test_removing_one_synth_keeps_the_effect_it_shared
    assert_equal [release(2)], changes("with_fx(:echo) { #{FM}; #{BASS} }", "with_fx(:echo) { #{BASS} }")
  end

  def test_moving_blocks_changes_nothing = assert_empty(changes("#{FM}; #{BASS}", "#{BASS}; #{FM}"))

  # From the outside in, so that two effects never feed each other.
  def test_swapping_two_effects
    assert_equal [connect(2, nil), connect(1, 2), connect(3, 1)],
                 changes("with_fx(:echo) { with_fx(:reverb) { #{FM} } }",
                         "with_fx(:reverb) { with_fx(:echo) { #{FM} } }")
  end

  def test_a_second_synth_of_the_same_kind_above_the_first
    assert_equal [{ do: "add", id: 2, type: "FM", to: nil }],
                 changes("with_synth(:fm, m_volume: 9) { play 60 }",
                         "with_synth(:fm, m_volume: 70) { play 64 }; with_synth(:fm, m_volume: 9) { play 60 }")
  end

  def test_stop_releases_everything
    run!("with_fx(:echo) { #{FM} }")
    assert_equal [{ do: "stop" }, { do: "release", id: 1, at: 1, fade: 3 }, { do: "release", id: 2, at: 1, fade: 3 }],
                 engine.stop(1)
  end
end
