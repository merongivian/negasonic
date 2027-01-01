# frozen_string_literal: true

require "test_helper"

# The other way to write what follows a play: a block with a change in each line.
class PlayBlockTest < Minitest::Test
  include SongHelpers

  NOTES = "60, 62, 64, 67"

  # In the block, and after the dot.
  SAME = {
    "every(cycle: 2) { it.reverse }" => ".every(cycle: 2) { it.reverse }",
    "every(cycle: 2) { it.reverse }\n\npeek(at: 2, of: 2) { it + 12 }" =>
      ".every(cycle: 2) { it.reverse }.peek(at: 2, of: 2) { it + 12 }",
    "every(cycle: 2).peek(at: 2, of: 2).reverse\nrhythm(3, of: 8)" =>
      ".every(cycle: 2).peek(at: 2, of: 2).reverse.rhythm(3, of: 8)",
    "every(cycle: 2) do\npeek(at: 2, of: 2) { it.reverse }\nsteps(of: 3) { it + 12 }\nend" =>
      ".every(cycle: 2) { it.peek(at: 2, of: 2) { it.reverse }.steps(of: 3) { it + 12 } }",
    "maybe { every(cycle: 2) { it + 12 } }" => ".maybe.every(cycle: 2) { it + 12 }",
    "sometimes { maybe(it + 1, chance: 0.5) }" => ".sometimes { maybe(it + 1, chance: 0.5) }",
    "it.reverse" => ".reverse", "|notes| notes.reverse" => ".reverse",
    "alternate(it, it.reverse)" => ".then { alternate(it, it.reverse) }",
    "every(cycle: 2) { it + 12 } if true\n2.times { |i| every(cycle: i + 1) { it + 1 } }" =>
      ".every(cycle: 2) { it + 12 }.plus(1).every(cycle: 2).plus(1)"
  }.freeze

  def frozen(play) = notes("freeze(seed: 4, cycles: 9) { #{play} }", cycles: 9)

  def test_it_is_the_same_as_after_a_dot
    SAME.each do |block, dots|
      assert_equal frozen("play(#{NOTES})#{dots}"), frozen("play(#{NOTES}) {#{block}\n}"), block
      assert_equal frozen("play(#{NOTES})#{dots}.plus(1)"), frozen("play(#{NOTES}) {#{block}\n}.plus(1)"), block
    end
    assert_equal notes("play(60, 62).reverse"), notes("play 60, 62 do\nevery(cycle: 1) { it.reverse }\nend")
  end

  def test_an_empty_block_changes_nothing
    assert_equal notes("play 60, 62"), notes("play(60, 62) { }")
  end

  def test_the_lines_light_up
    code = "play 60 do\n  every(cycle: 1) { it + 12 }\nend"
    result = run!(code)
    note = (result[:messages] + engine.tick(0.0)).find { |message| message[:do] == "note" }

    assert_includes note[:written].map { |one| result[:places][one] }, [[1, 2], [1, 17]]
  end

  WAITING = "every, sometimes, maybe, peek and steps need to know what to change, such as " \
            ".every(cycle: 4) { it.reverse }"
  MISTAKES = {
    "every(cycle: 2)" => WAITING, "every(cycle: 4)\nsometimes { it.reverse }" => WAITING,
    "every(cycle: 2) { |notes| nil }" => "This block must give back a list",
    "every(4) { it }" => "every, sometimes, maybe, peek and steps take no notes", "play 64" => "A block after a play",
    "every(cycle: 2) { |notes| peek(of: 2) { it } }" => "A block after a play"
  }.freeze

  def test_mistakes_show_their_line
    MISTAKES.each do |line, message|
      result = error_from("play 60, 62 do\n#{line}\nend")

      assert_equal [message, 2], [result[:error][0, message.size], result[:line]], line
    end
  end

  def test_after_the_block_the_patterns_go_around_lines_again
    assert_equal [[0, 49], [0.5, 39]], notes("play(60) { every(cycle: 1) { it + 12 } }\nevery(cycle: 2) { play 62 }")
  end
end
