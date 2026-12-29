# frozen_string_literal: true

require "test_helper"

# scale, chord and chord_degree, with their options.
class ScalesTest < Minitest::Test
  # The notes as MIDI numbers.
  def list(code) = Negasonic::DSL::Song.new.instance_eval(code).map(&:to_i)

  def test_scale
    assert_equal [60, 62, 64, 65, 67, 69, 71, 72], list("scale(:c4, :major)")
    assert_equal [57, 60, 62, 64, 67, 69], list("scale(57, 'minor_pentatonic')")
  end

  def test_scale_over_several_octaves
    assert_equal [60, 62, 64, 67, 69, 72, 74, 76, 79, 81, 84], list("scale(:c4, :major_pentatonic, num_octaves: 2)")
  end

  def test_chord
    assert_equal [60, 64, 67], list("chord(:c4, :major)")
    assert_equal [60, 64, 67, 72, 76, 79], list("chord(:c4, :major, num_octaves: 2)")
  end

  def test_inverted_chord
    assert_equal [64, 67, 72], list("chord(:c4, :major, invert: 1)")
    assert_equal [67, 72, 76], list("chord(:c4, :major, invert: 2)")
    assert_equal [55, 60, 64], list("chord(:c4, :major, invert: -1)")
    assert_equal [64, 67, 72, 72, 76, 79], list("chord(:c4, :major, num_octaves: 2, invert: 1)")
  end

  def test_chord_degree
    assert_equal [62, 65, 69, 72], list("chord_degree(:ii, :c4, :major)")
    assert_equal [62, 65, 69], list("chord_degree(:ii, :c4, :major, 3)")
    assert_equal [65, 69, 74], list("chord_degree(:ii, :c4, :major, 3, invert: 1)")
  end

  def test_an_inverted_chord_degree_with_the_normal_number_of_notes
    assert_equal [65, 69, 72, 74], list("chord_degree(:ii, :c4, :major, invert: 1)")
  end

  def test_an_option_that_does_not_exist_is_a_mistake
    ["scale(:c4, :major, num_octave: 2)", "chord(:c4, :major, inver: 1)",
     "chord_degree(:i, :c4, :major, 3, inver: 1)"].each do |code|
      assert_raises(ArgumentError, code) { list(code) }
    end
  end
end
