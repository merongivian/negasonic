# frozen_string_literal: true

require "test_helper"

# plus, minus, up, down and repeat around plays change each play in their block: plus(12) { play :c4, :e4 }
class ChangesAroundTest < Minitest::Test
  include SongHelpers

  SCALE = "scale(:c4, :major).first(3)"
  ALL = { "plus(12)" => ".plus(12)", "minus(5)" => ".minus(5)", "up(1)" => ".up(1)", "down(2)" => ".down(2)",
          "repeat(2)" => ".repeat(2)" }.freeze

  def assert_same(wanted, code, cycles: 4)
    assert_equal notes(wanted, cycles: cycles), notes(code, cycles: cycles), code
  end

  def test_each_play_in_it_changes
    ALL.each do |around, change|
      assert_same "play(#{SCALE})#{change}\nplay(#{SCALE}).reverse#{change}\nplay 50",
                  "#{around} do\nplay #{SCALE}\nplay(#{SCALE}).reverse\nend\nplay 50"
    end
  end

  def test_the_inner_ones_go_first
    assert_same 'play(60, 62).rhythm("x.x").repeat(2)', 'repeat(2) { rhythm("x.x") { play 60, 62 } }'
    assert_same 'play(60, 62).repeat(2).rhythm("x.x")', 'rhythm("x.x") { repeat(2) { play 60, 62 } }'
    assert_same "play(60).plus(1).repeat(2).minus(3)", "minus(3) { repeat(2) { plus(1) { play 60 } } }"
  end

  def test_with_patterns_synths_and_cycles
    assert_same "alternate { play 72; play 74 }", "plus(12) { alternate { play 60; play 62 } }"
    assert_same "with_synth(:fm) { play 72 }\ncycle(expand: 2) { play 74 }",
                "plus(12) { with_synth(:fm) { play 60 }; cycle(expand: 2) { play 62 } }"
    assert_same "every(cycle: 2) { play 72 }", "every(cycle: 2) { plus(12) { play 60 } }"
    assert_same "play(60).every(cycle: 2) { it + 1 }.plus(12)", "plus(12) { play(60).every(cycle: 2) { it + 1 } }"
  end

  def test_as_a_line_in_the_block_of_a_play
    ALL.each do |line, change|
      assert_same "play(#{SCALE}).every(cycle: 2) { it.reverse }#{change}.peek(of: 3) { it + 1 }",
                  "play(#{SCALE}) do\nevery(cycle: 2) { it.reverse }\n#{line}\npeek(of: 3) { it + 1 }\nend"
      assert_same "play(#{SCALE}).every(cycle: 2)#{change}", "play(#{SCALE}).every(cycle: 2) { #{line} }"
    end
    assert_same "play(60).repeat(3) { it + 12 }", "play(60) { repeat(3) { it + 12 } }"
  end

  def test_up_and_down_with_the_name_of_a_scale
    { "up(1, scale: [:c, :major]) { play :c4, :e4; play :g4 }" => "play :d4, :f4; play :a4",
      "down(1, scale: [:c, :major]) { play :c4, :e4 }" => "play :b3, :d4",
      "play(:c4, :e4).up(1, scale: [:c, :major])" => "play :d4, :f4",
      "play(:c4, :e4) { up(1, scale: [:c, :major]) }" => "play :d4, :f4",
      "play [:c4, :e4].up(1, scale: [:c, :major])" => "play :d4, :f4",
      "play(:d4).up(1, scale: [:c, :minor])" => "play :ds4", "play(:d4).up(1, scale: [:c5, :minor])" => "play :ds4",
      "play(:c4, :e4).up(1, scale: scale(:c4, :major))" => "play :d4, :f4" }
      .each { |code, wanted| assert_same wanted, code }
  end

  def test_the_editor_lights_it_up
    result = run!("plus(12) do\nplay 60\nend")
    note = (result[:messages] + engine.tick(0.0)).find { |message| message[:do] == "note" }

    assert_includes note[:written].map { |one| result[:places][one] }, [[0, 0], [0, 8]]
  end

  INSIDE = "A play, a cycle or a synth can't go inside another play. Write it on its own line, outside of this one"

  def test_no_plays_inside_plays
    ["play(60).plus(12) { play 64 }", "play(60).repeat(2) { play 64 }", "play(60).every(cycle: 2) { play 64 }",
     "play(60) { play 64 }", "play(60) { repeat(2) { play 64 } }", "play(60) { with_synth(:fm) { play 64 } }",
     "play(60).then { it.reverse { play 64 } }", "play(60).then { cycle { play 64 } }",
     "play(60).reverse { cycle { play 64 } }"].each { |code| assert_equal INSIDE, error_from(code)[:error], code }
  end

  MISSING = "up and down need to know the scale, such as up(1, scale: [:c, :major]). " \
            "The notes of scale(:c4, :major) know it"
  MISTAKES = {
    "plus(12)" => "plus needs plays in a block, such as plus(12) { play :c4 }, or notes before it, such as " \
                  "play(:c4).plus(12)",
    "play(60).then { |notes| up(1) }" => "up needs its notes before it, such as it.up(1)",
    "play(60) { plus(12) { it } }" => "In the block of a play, plus takes no block, such as plus(12). " \
                                      "Other plays can't go inside",
    "plus(:a) { play 60 }" => "plus takes a number, such as plus(12)",
    "up(1) { play :c4 }" => MISSING,
    "plus(12) { it }" => "{ |notes| ... } goes after a play: " \
                         "play(:c4, :e4).every(cycle: 4) { |notes| notes.reverse }"
  }.freeze

  def test_mistakes
    MISTAKES.each { |code, message| assert_equal message, error_from(code)[:error], code }
  end

  def test_the_line_of_a_mistake
    assert_equal 2, error_from("play 50\nplus(:a) do\nplay 60\nend")[:line]
    assert_equal 2, error_from("play 60 do\nup(1)\nend")[:line]
  end
end
