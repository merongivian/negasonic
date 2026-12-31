# frozen_string_literal: true

require "test_helper"

# Notes from a list in the song know where they are written. Apart from that, they are like any other value.
class WrittenNoteTest < Minitest::Test
  include SongHelpers

  def test_lists_work_as_usual
    { "[60, 64].map { |n| 2 * n - n }" => [37, 41], "[64, 60].sort" => [37, 41], "[60, 64].max" => [41],
      "[60, 60, 64].uniq" => [37, 41], "[60, 64] - [60]" => [41], "[[0, 60].sum, 64]" => [37, 41],
      "[:c4, :e4].index(:e4) + 60" => [38], "[60, 64][[1].first]" => [41], "{ c4: 60 }[[:c4].first]" => [37],
      "[60].first == 60 && 60 == [60].first ? 64 : 0" => [41], "[60].first.is_a?(Integer) ? 64 : 0" => [41],
      "(1..[2].first).map { |n| n + 59 }" => [37, 38], "[60, *[62], 64]" => [37, 39, 41],
      "[60, [:rest, 0]].flatten" => [37] }.each do |code, expected|
      assert_equal expected, pitches("play(#{code})"), code
    end
  end

  def test_lists_of_settings
    code = <<~SONG
      [[:fm, 80, :echo, 9], [:analog, 90, :reverb, 7]].each do |synth, volume, effect, wet|
        with_fx(effect, wet: wet) do
          with_synth(synth, volume: volume) do
            cycle(every: [1].first, expand: [2].first, sustain: 0.5) { [2].first.times { play 60 } }
          end
        end
      end
    SONG
    assert_equal [[0, 61], [0, 37]], notes(code)
  end

  def test_settings_from_a_list_are_the_same_as_before
    run!("[9].each { |wet| with_fx(:reverb, wet: wet) { play 60 } }")
    engine.tick(0.0)
    messages = run!("with_fx(:reverb, wet: 9) { play 60 }")[:messages]
    assert_equal(%w[change note], messages.map { |message| message[:do] })
  end

  def test_mistakes_mention_the_real_value
    assert_equal "Note 500 is out of range for analog_generator", error_from("play [500]")[:error]
    assert_match(/undefined method 'foo' for an instance of Integer/, error_from("[60].each { |n| n.foo }")[:error])
  end
end
