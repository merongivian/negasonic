# frozen_string_literal: true

require "test_helper"

# Everything in a block, backwards: reverse { play :c4, :e4; play :g4 }
class ReverseAroundTest < Minitest::Test
  include SongHelpers

  PLAYS = "play :c4, :d4, :e4, :f4\nplay :g4, :a4, :b4, :c5\n"

  ONLY_4 = "Only 4 blocks that change all their notes as one list can be inside each other, such as " \
           "reverse { play :c4 } or peek(of: 2).plus(12) { play :c4, :e4 }"

  def assert_same(wanted, code, cycles: 6)
    assert_equal notes(wanted, cycles: cycles).sort, notes(code, cycles: cycles).sort, code
  end

  def test_all_the_plays_are_one_list
    assert_same "play :c5, :b4, :a4, :g4\nplay :f4, :e4, :d4, :c4", "reverse do\n#{PLAYS}end"
    assert_same "play :g4\nplay :e4\nplay :c4", "reverse do\nplay :c4\nplay :e4\nplay :g4\nend"
    assert_same "play [:g4, :e4]\nplay :c4", "reverse do\nplay :c4\nplay :e4, :g4\nend"
  end

  def test_it_keeps_its_time
    assert_same "play :a3\nplay [:g4, :e4]\nplay :c4\nplay :b3",
                "play :a3\nreverse do\nplay :c4\nplay :e4, :g4\nend\nplay :b3"
    assert_same "cycle { expand(2) { play :g4, :e4, :c4 } }", "cycle { expand(2) { reverse { play :c4, :e4, :g4 } } }"
  end

  def test_what_is_inside_lists_too
    assert_same "play [:g4, [:f4, :e4]], :c4", "reverse { play :c4, [[:e4, :f4], :g4] }"
    assert_same "play :a4, stack(:c4, :e4)", "reverse { play stack(:c4, :e4), :a4 }"
    assert_same "stack { play :g4, :e4, :c4\nplay :c3, :a3 }", "reverse { stack { play :c4, :e4, :g4\nplay :a3, :c3 } }"
    assert_same "play :e4, :g4, :hold, :c4", "reverse { play :c4, :g4, :hold, :e4 }"
    assert_same "play :r, :e4, :r, :c4", "reverse { play :c4, :r, :e4, :r }"
  end

  def test_plays_do_their_own_changes_first
    assert_same "alternate {\nplay :a4, :b5, :g5\nplay :a4, :g4, :b4\n}",
                "reverse do\nplay(:g4, :b4, :a4) do\nevery(cycle: 2).peek(at: 1..2, of: 3).plus(12)\n" \
                "every(cycle: 2, at: 2).peek(at: 1..2, of: 3).reverse\nend\nend"
    assert_same "play :g5, :e5, :c5", "plus(12) { reverse { play :c4, :e4, :g4 } }"
    assert_same "play :g5, :e5, :c5", "reverse { plus(12) { play :c4, :e4, :g4 } }"
    assert_same PLAYS, "reverse { reverse {\n#{PLAYS}} }"
  end

  def test_patterns_inside
    assert_same "alternate { play :a4, :g4\nplay [:d4, :c4], :g4 }", "reverse { play :g4, alternate(:a4, [:c4, :d4]) }"
    assert_same "alternate { play :e4, :c4\nplay :g4 }", "reverse { alternate { play :c4, :e4\nplay :g4 } }"
    assert_same "alternate { play [:g4, :e4], :c4\nplay :r, :c4 }",
                "reverse do\nplay :c4\nevery(cycle: 2) { play :e4, :g4 }\nend"
    assert_same "alternate { play :r, :c4\nplay :e4, :r }", "reverse { peek(of: 2) { play :c4, :e4 } }"
    assert_same "riff = 1\nplay :g4, [:e4, :c4]", "riff = phrase { play :c4, :e4\nplay :g4 }\nreverse { play riff }"
  end

  def test_notes_of_a_sometimes_play_together
    played = notes("reverse { sometimes { play :c4, :e4\nplay :g4, :b4 } }", cycles: 40).group_by { |at,| at.floor }

    assert_equal [[48, 44, 41, 37]], played.values.map { |cycle| cycle.map(&:last) }.uniq
    assert_includes 5..35, played.size
  end

  def test_each_maybe_has_its_own_chance
    played = notes("reverse { play [maybe(:c4)] * 4 }", cycles: 40).group_by { |at,| at.floor }.values.map(&:size)

    assert_operator played.uniq.size, :>, 2
  end

  def test_conditions_choose_from_all_the_plays
    assert_same "play :c4, :d4, :e4, :f4\nplay :c5, :b4, :a4, :g4", "peek(at: 2, of: 2).reverse do\n#{PLAYS}end"
    assert_same "alternate { play :c5, :b4, :a4, :g4, :f4, :e4, :d4, :c4\n" \
                "play :c4, :d4, :e4, :f4, :g4, :a4, :b4, :c5 }",
                "every(cycle: 2).reverse do\n#{PLAYS}end"
    all = "play(:c4, :d4, :e4, :f4, :g4, :a4, :b4, :c5)"
    ["steps(of: 6).peek(at: 3, of: 3)", "every(cycle: 3).peek(of: 4)", "rhythm('x.xx')"].each do |conditions|
      assert_same "#{all}.#{conditions}.reverse", "#{conditions}.reverse do\n#{PLAYS}end"
    end
  end

  def test_cycles_and_synths_inside
    assert_same "cycle { play(:c4, :e4, :g4).expand(2).reverse }\ncycle { play :b4, :a4 }",
                "reverse do\ncycle { expand(2) { play :c4, :e4, :g4 } }\ncycle { play :a4; play :b4 }\nend"
    assert_same "synth(:fm) { every(cycle: 2) { play :e4, :c4 } }",
                "reverse { synth(:fm) { every(cycle: 2) { play :c4, :e4 } } }"
    assert_same "every(cycle: 2) { synth(:fm) { play :e4, :c4 } }",
                "every(cycle: 2) { reverse { synth(:fm) { play :c4, :e4 } } }"
  end

  def test_as_a_line_of_a_play
    assert_same "play(:c4, :e4, :g4).every(cycle: 2).plus(1).reverse",
                "play :c4, :e4, :g4 do\nevery(cycle: 2) { plus 1 }\nreverse\nend"
    assert_same "play(:c4, :e4, :g4).every(cycle: 2).reverse", "play(:c4, :e4, :g4).every(cycle: 2) { reverse }"
  end

  def test_its_conditions_light_up
    [PLAYS, "cycle {\n#{PLAYS}}\n"].each do |inside|
      code = "every(cycle: 2).reverse do\n#{inside}end"
      @engine = nil
      places = run!(code)[:places]

      assert_includes places, [[0, 0], [0, 15]], code
    end
  end

  def test_only_4_inside_each_other
    assert_same "play :c4, :e4", "#{'reverse { ' * 4}play :c4, :e4#{' }' * 4}"
    assert_equal ONLY_4,
                 error_from("#{'reverse { ' * 5}play :c4#{' }' * 5}")[:error]
    assert_equal ONLY_4, error_from("#{'peek(of: 1).plus(1) { ' * 5}play :c4#{' }' * 5}")[:error]
  end

  def test_mistakes
    assert_equal "reverse needs plays in a block, such as reverse { play :c4 }, or notes before it, such as " \
                 "play(:c4).reverse", error_from("reverse")[:error]
    result = error_from("play 60\npeek(at: 1, of: 3).reverse do\nplay :c4, :e4\nend")
    assert_equal ["These 2 notes can't be cut into 3 equal parts, as of: 3 asks", 2], result.values_at(:error, :line)
  end
end
