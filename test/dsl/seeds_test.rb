# frozen_string_literal: true

require "test_helper"

# The seed of Ruby's own random methods: shuffle(seed: 30) gives the same order each time that the song loads.
class SeedsTest < Minitest::Test
  include SongHelpers

  LIST = "scale(:c4, :major)"

  def test_the_same_seed_gives_the_same_notes
    ["play *#{LIST}.shuffle(seed: 30)", "play *#{LIST}.sample(4, seed: 30)", "play #{LIST}.sample(seed: 30)",
     "a = #{LIST}\na.shuffle!(seed: 30)\nplay *a", "play rand(60..90, seed: 30)",
     "play(60, 62, 64, 67) { every(cycle: 1) { it.shuffle(seed: 30) } }"].each do |code|
      assert_equal 1, Array.new(8) { pitches(code) }.uniq.size, code
    end
  end

  def test_another_seed_gives_others
    ["play *#{LIST}.shuffle(seed: %d)", "play *#{LIST}.sample(4, seed: %d)",
     "play rand(60..90, seed: %d)"].each do |code|
      assert_operator (1..20).map { |seed| pitches(format(code, seed)) }.uniq.size, :>, 10, code
    end
  end

  def test_without_a_seed_they_change_each_time
    ["play *#{LIST}.shuffle", "play *#{LIST}.sample(4)", "play rand(60..90)"].each do |code|
      assert_operator Array.new(20) { pitches(code) }.uniq.size, :>, 5, code
    end
  end

  def test_shuffle_gives_the_same_melody_as_freeze
    assert_equal pitches("freeze(seed: 2000) { play *#{LIST}.shuffle }"), pitches("play *#{LIST}.shuffle(seed: 2000)")
  end

  def test_only_that_list_is_frozen
    code = "play *#{LIST}.shuffle(seed: 30), choose(*60..90)"
    played = Array.new(20) { pitches(code) }

    assert_equal 1, played.map { |notes| notes.first(8) }.uniq.size
    assert_operator played.map(&:last).uniq.size, :>, 5
  end

  def test_a_wrong_seed
    ["play *#{LIST}.shuffle(seed: 1.5)", "play #{LIST}.sample(seed: :a)",
     "play rand(60..90, seed: 'a')"].each do |wrong|
      assert_equal "seed must be a whole number, such as seed: 30", error_from(wrong)[:error], wrong
    end
  end
end
