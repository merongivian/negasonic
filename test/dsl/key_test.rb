# frozen_string_literal: true

require "test_helper"

# up and down move notes along their scale: scale(:a3, :major).up(2)
class KeyTest < Minitest::Test
  include SongHelpers

  PENTATONIC = "scale(:a3, :minor_pentatonic)"

  def assert_plays_like(plain, moved)
    assert_equal notes("play #{plain}", cycles: 4), notes("play #{moved}", cycles: 4), moved
  end

  def test_notes_move_along_their_scale
    { "up(1)" => "[:c4, :d4, :e4, :g4, :a4, :c5]", "up(2)" => "[:d4, :e4, :g4, :a4, :c5, :d5]",
      "up(5)" => "#{PENTATONIC} + 12", "up(0)" => PENTATONIC, "up(-1)" => "#{PENTATONIC}.down(1)",
      "down(1)" => "[:g3, :a3, :c4, :d4, :e4, :g4]", "down(2)" => "[:e3, :g3, :a3, :c4, :d4, :e4]",
      "up(2).down(2)" => PENTATONIC }.each { |move, plain| assert_plays_like plain, "#{PENTATONIC}.#{move}" }
  end

  def test_they_keep_their_order
    assert_plays_like "#{PENTATONIC}.up(1).shuffle(seed: 5)", "#{PENTATONIC}.shuffle(seed: 5).up(1)"
    assert_plays_like "[:a3, :d4]", "#{PENTATONIC}.first(2).flat_map { [it, it.up(2)] }.first(2)"
  end

  def test_the_scale_moves_with_its_notes
    higher = "scale(:c4, :minor_pentatonic).up(2)"

    ["(#{PENTATONIC} + 3).up(2)", "#{PENTATONIC}.up(2) + 3", "#{PENTATONIC}.map { 3 + it }.up(2)",
     "(scale(:ds4, :minor_pentatonic) - 3).up(2)"].each { |moved| assert_plays_like higher, moved }
  end

  def test_other_notes_can_have_a_scale_too
    { "[:a3, :e4, 60]" => "[:c4, :g4, :d4]", "[:a3, [:e4, alternate(:c4, :d4)]]" => "[:c4, [:g4, alternate(:d4, :e4)]]",
      "chord(:a3, :minor)" => "[:c4, :d4, :g4]" }.each do |plain, moved|
      assert_plays_like moved, "#{plain}.up(1, scale: #{PENTATONIC})"
    end
    assert_plays_like "[:b3, :c4, :e4, :f4, :a4]",
                      "[:a3, :b3, :c4, :e4, :f4].up(1, scale: [:a3, :b3, :c4, :e4, :f4])"
    assert_plays_like "[:d4]", "[:a3].up(1, scale: #{PENTATONIC}).up(1)"
  end

  # As in Strudel, which also takes the higher one if two are as close.
  def test_a_note_out_of_the_scale_goes_first_to_the_closest_one
    assert_plays_like "[:c4, :e4, :d4]", "[:b3, :f4, :cs4].up(0, scale: #{PENTATONIC})"
  end

  def test_after_a_play
    { "every(cycle: 2).peek(at: 2, of: 2) { it.up(2) }" => "alternate([:a3, :c4, :d4, :a4, :c5, :d5], #{PENTATONIC})",
      "every(cycle: 1) { (it + 3).down(1) }" => "(#{PENTATONIC} + 3).down(1)",
      "up(1)" => "#{PENTATONIC}.up(1)" }.each do |change, plain|
      assert_equal notes("play #{plain}", cycles: 4), notes(changed(PENTATONIC, change), cycles: 4), change
    end
    assert_equal notes("play [:c4, :g4]"), notes(changed(":a3, :e4", "up(1, scale: #{PENTATONIC})"))
  end

  def test_every_synth_moves_the_same
    %i[fm generator kicker].each do |synth|
      up, plain = [".up(1)", ".rotate.first(5)"].map do |change|
        pitches("with_synth(:#{synth}) { play #{PENTATONIC}#{change} }").first(5)
      end
      assert_equal plain, up, synth
    end
  end

  def test_rests_holds_and_drums_stay
    assert_plays_like "[:c4, :r, :h, nil]", "[:a3, :r, :h, nil].up(1, scale: #{PENTATONIC})"
    ["play [:kick, :snare].up(1)", "play(:kick, :snare).every(cycle: 1) { it.up(1) }"].each do |moved|
      assert_equal pitches("with_synth(:drums) { play [:kick, :snare] }"), pitches("with_synth(:drums) { #{moved} }")
    end
  end

  MISSING = "up and down need to know the scale, such as up(1, scale: [:c, :major]). " \
            "The notes of scale(:c4, :major) know it"
  NO_SCALE = "scale must be the name of one, such as scale: [:c, :major], or a list of its notes"
  WRONG = {
    "[:a3].up(1)" => MISSING, "chord(:a3, :minor).down(1)" => MISSING,
    "#{PENTATONIC}.up(1.5)" => "up and down need a whole number, such as up(2)",
    "#{PENTATONIC}.down(:a)" => "up and down need a whole number, such as up(2)",
    "[:a3].up(1, scale: :minor)" => NO_SCALE,
    "[:a3].up(1, scale: [])" => NO_SCALE, "[:a3].up(1, scale: [:c, :majorr])" => NO_SCALE,
    "[:a3].up(1, scale: [:x, :major])" => NO_SCALE,
    "[:a3].up(1, scale: [:r])" => NO_SCALE
  }.freeze

  def test_mistakes
    WRONG.each { |code, message| assert_equal message, error_from("play #{code}")[:error], code }
  end

  def test_mistakes_after_a_play
    assert_equal MISSING, error_from(changed(":a3", "sometimes(chance: 0) { it.up(1) }"))[:error]
    assert_equal WRONG["#{PENTATONIC}.up(1.5)"],
                 error_from(changed(PENTATONIC, "every(cycle: 2) { it.up(nil) }"))[:error]
    assert_match(/out of range/, error_from("play #{PENTATONIC}.up(90)")[:error])
    assert_match(/out of range/, error_from("play(#{PENTATONIC}).every(cycle: 3) { it.up(90) }")[:error])
  end

  def test_the_editor_still_knows_where_each_note_is_written
    code = "play [60, :e4].up(1, scale: [:c4, :e4, :g4])"
    places = run!(code)[:places].map { |(_, from), (_, to)| code[from...to] }

    assert_includes places, "60"
    assert_includes places, ":e4"
  end
end
