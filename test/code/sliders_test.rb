# frozen_string_literal: true

require "test_helper"

# slider(2) is just 2 for the song, and the page draws a slider for it. Its limits are those of what it changes.
class SlidersTest < Minitest::Test
  include SongHelpers

  def sliders(code) = run!(code)[:sliders]

  # As [lowest, highest, step].
  def limits(code) = sliders(code).map { |slider| slider.values_at(:min, :max, :step) }

  def assert_limits(expected) = expected.each { |code, limits| assert_equal [limits], limits(code), code }

  def test_it_is_its_number
    assert_equal pitches("play steps(60, 64, 67, of: 2)"), pitches("play steps(60, 64, 67, of: slider(2))")
    assert_equal pitches("play 60, [64, 67]"), pitches("play slider(60), [slider(64, 60..70), 67]")
  end

  def test_where_it_is
    slider, = sliders("play 60\nplay steps(60, 64, of: slider(12, 1..20))")

    assert_equal [1, 23], slider[:at]
    assert_equal [[1, 30], [1, 32]], slider[:number]
    assert_equal 12, slider[:value]
  end

  def test_the_limits_of_sunvox
    assert_limits "fx(:reverb, wet: slider(80)) { play 60 }" => [0, 256, 1],
                  "fx(:reverb, echo: { wet: slider(80) }) { play 60 }" => [0, 256, 1],
                  "synth(:fm, fx: [:distortion, { reverb: { wet: slider(9) } }]) { play 60 }" => [0, 256, 1],
                  "synth(:fm, attack: slider(80)) { play 60 }" => [0, 512, 1],
                  "synth(:fm) { play 60, release: slider(80) }" => [0, 512, 1],
                  "synth(:fm) { cycle(attack: slider(80)) { play 60 } }" => [0, 512, 1],
                  "play 60, attack: slider(80)" => [0, 256, 1]
  end

  def test_the_limits_of_negasonic
    assert_limits "synth(:fm, volume: slider(80)) { play 60 }" => [0, 400, 1],
                  "bpm slider(90)\nplay 60" => [20, 400, 1],
                  "play sometimes(60, chance: slider(1))" => [0, 1, 0.01],
                  "play 60, sustain: slider(0.5)" => [0, 2, 0.01],
                  "cycle(maybe: slider(0.5)) { play 60 }" => [0, 1, 0.01],
                  "play slider(60)" => [24, 96, 1],
                  "scale(:c4, :major) { play slider(3) }" => [1, 16, 1],
                  "play(60).every(cycle: 2) { it + slider(12) }" => [-24, 24, 1],
                  "play every(60, cycle: 4, at: slider(2))" => [1, 4, 1],
                  "play peek(60, 62, of: 2, parts: slider(1))" => [1, 2, 1]
  end

  def test_at_follows_the_slider_of_cycle
    assert_equal [[1, 16, 1], [1, 6, 1]], limits("play every(60, cycle: slider(6), at: slider(2))")
  end

  def test_what_has_no_limits
    assert_limits "play steps(60, of: slider(2))" => [1, 16, 1],
                  "play steps(60, of: slider(20))" => [1, 40, 1],
                  "play every(60, cycle: slider(4))" => [1, 16, 1],
                  "play [60, 64].shuffle(seed: slider(5))" => [1, 100, 1],
                  "x = slider(0.3)\nplay 60, sustain: x" => [0, 1, 0.01],
                  "play(60).expand(slider(1.5))" => [0, 3, 0.01],
                  "expand(slider(2)) { play 60 }" => [1, 16, 1]
  end

  def test_limits_of_its_own
    assert_limits "play steps(60, of: slider(2, 1..32))" => [1, 32, 1],
                  "play [60] + slider(0, -12..12)" => [-12, 12, 1],
                  "play 60, sustain: slider(1, 0.5..4)" => [0.5, 4, 0.01],
                  "fx(:reverb, wet: slider(80, 50..100)) { play 60 }" => [50, 100, 1]
  end

  def test_several_in_one_line
    code = "bpm slider 90\nplay 60, sustain: slider(1); play 60 # slider(3)\n  " \
           "play 60, sustain: slider( 0.5, 0..1 ), release: slider(9)"
    found = sliders(code)

    assert_equal([90, 1, 0.5, 9], found.map { |slider| slider[:value] })
    assert_equal([[0, 4], [1, 18], [2, 20], [2, 50]], found.map { |slider| slider[:at] })
  end

  # Wrong ones, with the start of their message.
  WRONG = {
    "steps(60, of: slider(:a))" => "slider needs a number, such as slider(2)",
    "steps(60, of: slider)" => "slider needs a number, such as slider(2)",
    "steps(60, of: slider(2, 1, 16))" => "The limits of a slider go from the lowest to the highest",
    "steps(60, of: slider(2, 16))" => "The limits of a slider go from the lowest to the highest",
    "steps(60, of: slider(2, 16..1))" => "The limits of a slider go from the lowest to the highest",
    "steps(60, of: slider(2, 2..2))" => "The limits of a slider go from the lowest to the highest",
    "steps(60, of: slider(2, 1..))" => "The limits of a slider go from the lowest to the highest",
    "steps(60, of: slider(2, 1...4))" => "The limits of a slider go from the lowest to the highest",
    "steps(60, of: slider(2, 'a'..'b'))" => "The limits of a slider go from the lowest to the highest",
    "steps(60, of: slider(2, by: 2))" => "The limits of a slider go from the lowest to the highest",
    "steps(60, of: slider(40, 1..32))" => "This slider starts at 40, outside its limits, 1..32",
    "steps(60, of: slider(2, 1..4.5))" => "of only takes whole numbers, so the limits of its slider",
    "steps(60, of: slider(1 + 1))" => "Write the number in the slider, such as slider(2)",
    "steps(60, of: slider(2, 1..[4].first))" => "Write the numbers of its limits in the slider",
    "sometimes(60, chance: slider(1, 0..2))" => "chance only goes from 0 to 1, so its slider can't have 0..2",
    "every(60, cycle: 4, at: slider(1, 1..8))" => "at only goes from 1 to 4, so its slider can't have 1..8"
  }.freeze

  def test_mistakes
    WRONG.each do |code, message|
      result = error_from("play 60\nplay #{code}")

      assert_operator result[:error], :start_with?, message, code
      assert_equal 2, result[:line], code
    end
  end

  def test_limits_that_a_setting_does_not_have
    assert_equal "wet only goes from 0 to 256, so its slider can't have 0..500",
                 error_from("fx(:reverb, wet: slider(80, 0..500)) { play 60 }")[:error]
    assert_equal "bpm only goes from 20 to 400, so its slider can't have 0..100",
                 error_from("bpm slider(90, 0..100)\nplay 60")[:error]
  end

  def test_a_mistake_in_a_slider_keeps_the_old_song
    start = run!("bpm 120\nplay 60")[:startsAt]
    error_from("play 72, sustain: slider(9, 0..2)")
    error_from("x = 1\nplay 72, sustain: slider(x)")

    assert_equal([37], engine.tick(start - 0.4).filter_map { |message| message[:note] })
  end
end
