# frozen_string_literal: true

require "test_helper"

# A list plus a number moves its notes up, in semitones: [:c4, :e4] + 12. Minus moves them down.
class TransposeTest < Minitest::Test
  include SongHelpers

  def assert_plays_like(plain, moved)
    assert_equal notes("play #{plain}", cycles: 4), notes("play #{moved}", cycles: 4), moved
  end

  def test_any_list_of_notes_moves
    { "[60, 64] + 12" => "[72, 76]", "[60, 64] - 12" => "[48, 52]", "[:c4, 'e4', :g] + 1" => "[:cs4, :f4, :gs4]",
      "scale(:a3, :minor_pentatonic) + 12" => "scale(:a4, :minor_pentatonic)",
      "chord(:a3, :minor) - 12" => "chord(:a2, :minor)",
      "chord_degree(:i, :a3, :minor) + 12" => "chord_degree(:i, :a4, :minor)",
      "scale(:a3, :major).shuffle(seed: 5) + 12" => "scale(:a4, :major).shuffle(seed: 5)",
      "*[60, 64] + 12" => "72, 76", "([60, 64] + 12).reverse * 2" => "[76, 72, 76, 72]" }.each do |moved, plain|
      assert_plays_like plain, moved
    end
  end

  def test_what_is_inside_moves_too
    assert_plays_like "[72, [76, :g5]]", "[60, [64, :g4]] + 12"
    assert_plays_like "[alternate(72, [76, 79]), every(:c5, cycle: 2)]",
                      "[alternate(60, [64, 67]), every(:c4, cycle: 2)] + 12"
  end

  def test_rests_holds_and_drums_stay
    assert_plays_like "[72, :r, :h, nil, 0, :rest, 76]", "[60, :r, :h, nil, 0, :rest, 64] + 12"
    assert_equal pitches("with_synth(:drums) { play [:kick, :snare] }"),
                 pitches("with_synth(:drums) { play [:kick, :snare] + 12 }")
  end

  def test_a_list_still_joins_another_and_repeats
    assert_plays_like "[60, 64, 67]", "[60, 64] + [67]"
    assert_plays_like "[60, 67]", "[60, 64, 67] - [64]"
    assert_plays_like "[60, 64, 60, 64]", "[60, 64] * 2"
  end

  def test_the_editor_still_knows_where_each_note_is_written
    code = "play [60, :e4] + 12"
    places = run!(code)[:places].map { |(_, from), (_, to)| code[from...to] }

    assert_includes places, "60"
    assert_includes places, ":e4"
  end

  def test_out_of_range
    assert_match(/out of range/, error_from("play [60] + 100")[:error])
    assert_match "Invalid note: :foo", error_from("play [:foo] + 12")[:error]
  end
end
