# frozen_string_literal: true

require "test_helper"

# Forwards and then backwards, in the time of the play: play(:c4, :e4, :g4).palindrome
class PalindromeTest < Minitest::Test
  include SongHelpers

  RIFF = "riff = phrase { play :c4, :e4\nplay :g4, :b4 }\n"

  def assert_same(wanted, code, cycles: 6)
    assert_equal notes(wanted, cycles: cycles).sort, notes(code, cycles: cycles).sort, code
  end

  def test_after_a_play
    ["play(:c4, :e4, :g4).palindrome", "play(:c4, :e4, :g4) { palindrome }", "play(:c4, :e4, :g4) { it.palindrome }",
     "play [:c4, :e4, :g4].palindrome"].each do |code|
      assert_same "play :c4, :e4, :g4, :g4, :e4, :c4", code
    end
  end

  # The plays, and the notes in them.
  def test_after_a_phrase
    ["play(riff).palindrome", "play riff do\npalindrome\nend", "play(riff) { it.palindrome }",
     "play(riff).then { it + it.reverse.reverse(:each) }"].each do |code|
      assert_same "play :c4, :e4, :g4, :b4, :b4, :g4, :e4, :c4", "cycle { #{RIFF}#{code} }"
    end
  end

  def test_plays_with_other_numbers_of_notes
    assert_same "play [:c4, :e4, :g4], :a4, :a4, [:g4, :e4, :c4]",
                "riff = phrase { play :c4, :e4, :g4\nplay :a4 }\nplay(riff).palindrome"
  end

  def test_a_phrase_inside_another
    assert_same "play [:c4, :e4], [:g4, :b4], :a4, :a4, [:b4, :g4], [:e4, :c4]",
                "#{RIFF}both = phrase { play riff\nplay :a4 }\nplay(both).palindrome"
  end

  def test_plays_do_their_changes_first
    assert_same "alternate { play [:d4, :f4], :a4, :a4, [:f4, :d4]\nplay [:c4, :e4], :a4, :a4, [:e4, :c4] }",
                "riff = phrase { play(:c4, :e4).every(cycle: 2).up(1, scale: [:c, :major])\nplay :a4 }\n" \
                "play(riff).palindrome"
  end

  def test_each_play_on_its_own
    ["play(riff).palindrome(:each)", "play(riff) { it.palindrome(:each) }"].each do |code|
      assert_same "play :c4, :e4, :e4, :c4\nplay :g4, :b4, :b4, :g4", "#{RIFF}#{code}"
    end
  end

  def test_after_conditions
    assert_same "alternate { play :c4, :e4, :e4, :c4\nplay :c4, :e4 }", "play(:c4, :e4).every(cycle: 2).palindrome"
    assert_same "play :c4, [:e4, :e4]", "play(:c4, :e4).peek(at: 2, of: 2).palindrome"
    assert_same "cycle { expand(2) { play :c4, :e4, :e4, :c4 } }", "cycle { expand(2) { play(:c4, :e4).palindrome } }"
  end

  def test_not_around_plays
    ["palindrome { play :c4, :e4 }", "every(cycle: 2).palindrome { play :c4 }", "palindrome"].each do |code|
      assert_equal "palindrome goes after a play, or after a phrase with several: riff = phrase { play :c4, :e4 } " \
                   "and then play(riff).palindrome", error_from(code)[:error], code
    end
  end

  def test_it_takes_no_block
    assert_equal "palindrome takes no block. For what comes after it, use then: .then { it.reverse }",
                 error_from("play(:c4).palindrome { it + 1 }")[:error]
  end
end
