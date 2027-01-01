# frozen_string_literal: true

require "test_helper"

# What a song writes but would never play gives a mistake, and not silence.
class LostChangesTest < Minitest::Test
  include SongHelpers

  ONLY_LAST = "Only the last line of this block counts. Put them in one, such as it.reverse.plus(12)"
  NO_CHANGE = "This block does nothing. It needs a change, such as { it.reverse }, or a play, such as { play :c4 }"
  NO_NEW_NOTES = "A block can't add notes, silences or smaller lists, only use those in `it`. " \
                 "New ones go in the play"
  NO_ORDER = "The notes of a play can't be compared, so they have no sort, min or max"
  FREEZE = "freeze goes around a play: freeze(seed: 2) { play :c4, :e4 }"

  def no_block(name) = "#{name} takes no block. For what comes after it, use then: .then { it.reverse }"

  def assert_mistakes(expected)
    expected.each do |changes, message|
      assert_equal message, error_from("play(60, 62)#{changes}")[:error], changes
    end
  end

  def test_a_block_that_the_method_ignores
    %w[plus(12) minus(1) reverse rotate shuffle first(1) take(1) drop(1)].each do |change|
      name = change[/\w+/]

      assert_mistakes ".#{change} { it.reverse }" => no_block(name),
                      ".every(cycle: 2).#{change} { it }" => no_block(name),
                      ".then { it.#{change} { it } }" => no_block(name)
    end
  end

  def test_only_the_last_line_counts
    ["it.reverse\nit.plus(12)", "it * 2\nit", "alternate(it, it.reverse)\nit", "it.reverse if true\nit",
     "it.every(cycle: 2) { it.reverse }\nit.plus(1)", "it.map { it + 1 }\nit"].each do |lines|
      assert_mistakes ".then { #{lines} }" => ONLY_LAST, " { #{lines} }" => ONLY_LAST,
                      ".every(cycle: 2) { #{lines} }" => ONLY_LAST, " { every(cycle: 2) { #{lines} } }" => ONLY_LAST
    end
    assert_mistakes ".then { |notes| notes.reverse\nnotes }" => ONLY_LAST
  end

  def test_a_block_with_only_a_value
    [":c5", "72", "[:c5, :d5]", '"c5"'].each do |value|
      assert_mistakes ".every(cycle: 2) { #{value} }" => NO_CHANGE, " { #{value} }" => NO_CHANGE
    end
  end

  def test_the_line
    { ".reverse\n.plus(12) { it }" => 3, ".then do\nit.reverse\nit\nend" => 3, ".reverse\n.every(cycle: 2) { 5 }" => 3 }
      .each { |changes, line| assert_equal line, error_from("play(60, 62)\n#{changes}")[:line], changes }
  end

  def test_lines_that_lose_nothing
    { "high = it.plus(12)\nhigh.reverse" => ".plus(12).reverse", "it.shift\nit" => ".drop(1)",
      "it.pop if true\nit" => ".first(1)" }.each do |lines, same|
      assert_equal notes("play(60, 62)#{same}"), notes("play(60, 62).then { #{lines} }"), lines
    end
  end

  def test_plays_in_a_block_can_change_in_many_lines
    wanted = notes("play(60).reverse.plus(1)")

    assert_equal wanted, notes("[play(60)].each { it.reverse\nit.plus(1) }")
    ["cycle", "every(cycle: 1)", 'rhythm("x")'].each do |around|
      assert_equal wanted, notes("#{around} { m = play(60)\nm.reverse\nm.plus(1) }"), around
    end
  end

  def test_an_empty_block_changes_nothing
    assert_equal notes("play(60, 62)"), notes("play(60, 62).every(cycle: 1) { }")
  end

  def test_methods_that_change_nothing
    assert_mistakes ".freeze" => FREEZE, ".freeze(seed: 2)" => FREEZE,
                    ".each { it + 12 }" => "each changes no notes. Use map: .map { it + 12 }"
  end

  def test_new_notes
    ["it + [:c4]", "[it.first, :r]", "[it]", "[it.first, it.drop(1)]"].each do |list|
      assert_mistakes ".then { #{list} }" => NO_NEW_NOTES
    end
  end

  def test_a_change_without_its_notes
    { "reverse" => "reverse", "rotate(2)" => "rotate" }.each do |change, name|
      message = "#{name} needs notes before it, such as it.#{name} in a block, or play(:c4, :e4).#{name}"

      assert_mistakes ".every(cycle: 2) { #{change} }" => message, " { #{change} }" => message
      assert_equal message, error_from("play 60\n#{change}")[:error]
    end
  end

  def test_wrong_values
    assert_mistakes ".plus(:a)" => "plus takes a number, such as plus(12)",
                    ".minus(nil)" => "minus takes a number, such as minus(12)",
                    ".sort" => NO_ORDER, ".then { [it.max] }" => NO_ORDER
  end
end
