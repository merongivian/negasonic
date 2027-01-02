# frozen_string_literal: true

require "test_helper"

# What follows a play: every, sometimes and peek say when and where its notes change.
# SunVox's numbers for the default synth's 60, 62, 64 and 67 are 37, 39, 41 and 44.
class ChangesTest < Minitest::Test
  include SongHelpers

  SAME = [37, 39, 41, 44].freeze
  BACK = SAME.reverse.freeze

  # The notes of each cycle.
  def bars(block, count, notes: "60, 62, 64, 67")
    played = notes(changed(notes, block), cycles: count).group_by { |at, _| at.floor }
    (0...count).map { |bar| played.fetch(bar, []).map(&:last) }
  end

  def one_bar(block, notes: "60, 62, 64, 67") = notes(changed(notes, block))

  def test_every_changes_the_notes_in_some_cycles
    assert_equal [BACK, SAME, SAME, BACK], bars("every(cycle: 3) { |notes| notes.reverse }", 4)
    assert_equal [SAME, SAME, BACK, BACK, SAME], bars("every(cycle: 4, at: 3..4) { |notes| notes.reverse }", 5)
  end

  def test_sometimes_changes_them_by_chance
    played = bars("sometimes(chance: 0.5) { |notes| notes.reverse }", 200)

    assert_equal [SAME, BACK], played.uniq.sort
    assert_includes 50..150, played.count(BACK)
    assert_equal [SAME] * 5, bars("sometimes(chance: 0) { |notes| notes.reverse }", 5)
    assert_equal [BACK] * 5, bars("sometimes(chance: 1) { |notes| notes.reverse }", 5)
  end

  def test_peek_changes_one_part
    assert_equal [[37, 39, 44, 41]] * 2, bars("peek(at: 2, of: 2) { |notes| notes.reverse }", 2)
    assert_equal [[39, 37, 41, 44], [37, 39, 44, 41], [39, 37, 41, 44]],
                 bars("peek(of: 2) { |notes| notes.reverse }", 3)
  end

  def test_parts_next_to_each_other_are_one_list
    assert_equal [[41, 39, 37, 44]], bars("peek(at: 1..3, of: 4) { |notes| notes.reverse }", 1)
    assert_equal [SAME], bars("peek(at: [1, 3], of: 4) { |notes| notes.reverse }", 1)
    assert_equal [[39, 37, 41, 44], [37, 41, 39, 44], [37, 39, 44, 41], SAME],
                 bars("peek(parts: 2, of: 4) { |notes| notes.reverse }", 4)
  end

  def test_the_changed_notes_fill_the_same_time
    assert_equal [[0, 37], [0.5, 39]], one_bar("every(cycle: 1) { |notes| notes.take(2) }")
    assert_equal [*0..7].map { |n| [n / 8.0, SAME[n % 4]] }, one_bar("every(cycle: 1) { |notes| notes * 2 }")
    assert_equal [[0, 37], [0.25, 39], [0.5, 41], [0.625, 44], [0.75, 41], [0.875, 44]],
                 one_bar("peek(at: 2, of: 2) { |notes| notes * 2 }")
    assert_equal [[0, 37], [0.25, 39], [0.5, 41]], one_bar("peek(at: 2, of: 2) { |notes| notes.take(1) }")
  end

  def test_a_note_that_fills_more_time_sounds_for_longer
    played = note_messages("play(60, 64, sustain: 1).every(cycle: 2) { |notes| notes.take(1) }", cycles: 2)

    assert_equal([2.0, 1.0, 1.0], played.map { |m| (m[:off] - m[:at]).round(4) })
  end

  # The notes from the peek are half as long, and keep that when they move.
  def test_from_top_to_bottom
    both = "every(cycle: 2) { |notes| notes.reverse }\nevery(cycle: 3) { |notes| notes.rotate }"

    assert_equal [BACK.rotate, SAME, BACK, SAME.rotate], bars(both, 4)
    assert_equal [[0, 44], [0.125, 41], [0.25, 44], [0.375, 41], [0.5, 37], [0.75, 39]],
                 one_bar("peek(at: 2, of: 2) { |notes| notes.reverse * 2 }\n" \
                         "every(cycle: 1) { |notes| notes.rotate(2) }")
  end

  def test_a_peek_cuts_the_time_and_not_the_number_of_notes
    assert_equal [[0, 37], [0.125, 37], [0.25, 39], [0.5, 41], [0.75, 44], [0.875, 44]],
                 one_bar("peek(at: 1, of: 4) { |notes| notes * 2 }\npeek(at: 4, of: 4) { |notes| notes * 2 }")
  end

  def test_one_inside_the_other
    half = [37, 39, 44, 41]
    ["every(cycle: 2, at: 2) { it.peek(at: 2, of: 2) { |notes| notes.reverse } }",
     "peek(at: 2, of: 2) { it.every(cycle: 2, at: 2) { |notes| notes.reverse } }"].each do |nested|
      assert_equal [SAME, half, SAME, half], bars(nested, 4), nested
    end
    assert_equal [BACK, SAME], bars("every(cycle: 2) { it.peek(of: 1) { |notes| notes.rotate }" \
                                    ".peek(of: 1) { |notes| notes.rotate(-1).reverse } }", 2)
  end

  def test_one_after_the_other_is_like_one_inside_the_other
    { "every(cycle: 4).peek(at: 3, of: 4) { it * 2 }" => "every(cycle: 4) { it.peek(at: 3, of: 4) { it * 2 } }",
      "sometimes.steps(of: 3) { it.reverse }" => "sometimes { it.steps(of: 3) { it.reverse } }",
      "every(cycle: 2)\n.sometimes(chance: 0.6)\n.peek(of: 2) { it.reverse }" =>
        "every(cycle: 2) { it.sometimes(chance: 0.6) { it.peek(of: 2) { it.reverse } } }",
      "peek(of: 2).every(cycle: 3) { it.peek(at: 1, of: 2) { it * 3 } }" =>
        "peek(of: 2) { it.every(cycle: 3) { it.peek(at: 1, of: 2) { it * 3 } } }" }.each do |dotted, nested|
      songs = [dotted, nested].map { |block| "freeze(cycles: 9) { #{changed('60, 62, 64, 67', block)} }" }

      assert_equal(*songs.map { |song| notes(song, cycles: 9) }, dotted)
    end
  end

  def test_two_in_one_line_change_what_the_line_before_left
    assert_equal [[44, 41, 37, 39], SAME],
                 bars("every(cycle: 2) { it.reverse }\nevery(cycle: 2).peek(at: 2, of: 2) { it.reverse }", 2)
  end

  def test_one_after_the_other_without_a_block
    ["every(cycle: 4).peek(of: 2)", "sometimes.every(cycle: 4).steps"].each do |wrong|
      result = error_from(changed("60, 62", wrong))

      assert_match(/need to know what to change/, result[:error], wrong)
      assert_equal 2, result[:line], wrong
    end
    assert_match(/take no notes/, error_from("play(60, 62).every(cycle: 4).peek(60, of: 2) { it.reverse }")[:error])
  end

  def test_steps_changes_the_next_notes_of_each_cycle
    assert_equal [[41, 39, 37], [39, 37, 44], [37, 44, 41], [44, 41, 39], [41, 39, 37]],
                 bars("steps(of: 3) { it.reverse }", 5)
    assert_equal [[39, 37, *BACK], [*BACK, 44, 41]], bars("steps(of: 6) { it.reverse }", 2)
    assert_equal notes("play steps(60, 62, 64, 67, of: 6)", cycles: 5),
                 notes("play(60, 62, 64, 67).steps(of: 6) { |notes| notes }", cycles: 5)
  end

  def test_steps_with_the_others
    assert_equal [[39, 37], [41, 44], [37, 39], [44, 41]],
                 bars("steps(of: 2) { it.every(cycle: 3) { it.reverse } }", 4)
    assert_equal [[37, 39, 44, 41]], bars("steps { it.peek(at: 2, of: 2) { it.reverse } }", 1)
    assert_equal [[39, 37], SAME, SAME, [44, 41]], bars("every(cycle: 3) { it.steps(of: 2) { it.reverse } }", 4)
    assert_equal [[0, 37], [0.25, 39], [0.5, 41], [0.6667, 44], [0.8333, 41]],
                 one_bar("peek(at: 2, of: 2) { it.steps(of: 3) { it.reverse } }")
  end

  def test_a_play_can_change_its_notes_always
    assert_equal BACK, pitches("play(60, 62, 64, 67).reverse")
    assert_equal BACK, pitches("play(60, 62, 64, 67).reverse")
  end

  def test_only_one_list_is_like_its_notes
    assert_equal [BACK], bars("every(cycle: 1) { |notes| notes.reverse }", 1, notes: "[60, 62, 64, 67]")
  end

  def test_a_list_or_a_pattern_is_one_note
    assert_equal [[0, 44], [0.5, 37], [0.75, 39]],
                 one_bar("every(cycle: 1) { |notes| notes.reverse }", notes: "[60, 62], 67")
    assert_equal [[44, 37], [39, 44], [44, 41], [37, 44]],
                 bars("every(cycle: 2) { |notes| notes.reverse }", 4, notes: "alternate(60, 62, 64), 67")
  end

  # In the same song it stays, because each run has the same random numbers.
  def test_shuffle_is_the_same_in_every_cycle
    code = "every(cycle: 1) { |notes| notes.shuffle }"

    assert_equal 1, bars(code, 20).uniq.size
    assert_operator Array.new(20) { bars(code, 1) }.uniq.size, :>, 1
  end

  def test_inside_the_other_blocks
    changing = "play(60, 64).every(cycle: 2) { |notes| notes.reverse }"

    assert_equal [41, 37, 44, 37, 41, 44], notes("alternate do\n#{changing}\nplay 67\nend", cycles: 4).map(&:last)
    assert_equal [[0, 41], [0, 44], [0.5, 37]],
                 notes("stack do\n#{changing}\nplay 67\nend").sort
    assert_equal [[0, 41], [1, 37], [2, 37], [3, 41]],
                 notes("cycle { expand(2) { #{changing} } }", cycles: 4)
  end

  def test_the_editor_underlines_each_note_where_it_is_written
    code = "play(60, 64).every(cycle: 1) { |notes| notes.reverse }"
    result = run!(code)
    texts = result[:places].map { |(_, from), (_, to)| code[from...to] }
    first, second = engine.tick(result[:startsAt] - 0.4).filter_map { |message| message[:written] }

    assert_includes texts.values_at(*first), "64"
    assert_includes texts.values_at(*second), "60"
  end

  # The pieces of the changes that light up with each note, by cycle.
  def lit(block, cycles)
    @engine = nil
    code = changed("60, 62, 64, 67", block)
    result = run!(code)
    pieces = pieces_in(code.lines, result[:places])
    (0...cycles).map do |cycle|
      written(result[:startsAt] + (cycle * CYCLE)).map { |places| pieces.values_at(*places).compact.sort }
    end
  end

  # Without those of the play, which are in the first line.
  def pieces_in(lines, places)
    places.map { |(line, from), (_, to)| lines[line][from...to] if line >= 1 }
  end

  def written(start) = engine.tick(start - 0.4).filter_map { |message| message[:written] }

  def test_a_change_lights_up_with_the_notes_that_it_changes
    every = [".every(cycle: 2)", "{", "}"].sort
    peek = [".peek(at: 2, of: 2)", "{", "}"].sort

    assert_equal [[every] * 4, [[]] * 4, [every] * 4], lit("every(cycle: 2) { it.reverse }", 3)
    assert_equal [[[], [], peek, peek]], lit("peek(at: 2, of: 2) { it.reverse }", 1)
    assert_equal [[[]] * 4], lit("sometimes(chance: 0) { it.reverse }", 1)
    assert_equal [[[".sometimes(chance: 1)", "{", "}"].sort] * 4], lit("sometimes(chance: 1) { it.reverse }", 1)
  end

  def test_a_list_of_places_lights_up_too
    song = "play(60, 62) do\nevery(cycle: 3, at: [1, 3]).peek(at: [2], of: 2).plus(1)\nend"
    pieces = pieces_in(song.lines, run!(song)[:places])

    assert_includes pieces, "every(cycle: 3, at: [1, 3])"
    assert_includes pieces, ".peek(at: [2], of: 2)"
  end

  def test_changes_that_follow_each_other_light_up_too
    around = [".every(cycle: 2)", ".sometimes(chance: 1)"]
    changed = [*around, ".peek(at: 2, of: 2)", "{", "}"].sort

    assert_equal [[around, around, changed, changed], [[]] * 4],
                 lit("every(cycle: 2).sometimes(chance: 1).peek(at: 2, of: 2) { it.reverse }", 2)
  end

  def test_two_lines_that_change_the_same_notes_light_up_together
    first, second = lit("every(cycle: 2) { it.reverse }\npeek(at: 1, of: 2) { it.reverse }", 2)

    assert_equal [".every(cycle: 2)", ".peek(at: 1, of: 2)", "{", "{", "}", "}"], first.first
    assert_equal [".every(cycle: 2)", "{", "}"], first.last
    assert_equal [".peek(at: 1, of: 2)", "{", "}"], second.first
    assert_empty second.last
  end

  def test_notes_that_cannot_be_cut
    assert_equal "These 3 notes can't be cut into 2 equal parts, as of: 2 asks",
                 error_from("play(60, 62, 64).peek(of: 2) { |notes| notes.reverse }")[:error]
  end

  def test_a_block_that_gives_no_list_of_notes
    ["notes.first", "nil", "[60]", "notes.each_slice(2)"].each do |wrong|
      assert_equal "This block must give back a list of its notes, such as { |notes| notes.reverse }",
                   error_from("play(60, 62).every(cycle: 4) { |notes| #{wrong} }")[:error], wrong
    end
    assert_equal "This block leaves no notes. For silence, use :rest",
                 error_from("play(60, 62).every(cycle: 4) { |notes| notes.drop(2) }")[:error]
  end

  HIGHER = "every(cycle: 2) { |notes| notes.map { it + 12 } }"

  def test_notes_go_up_and_down
    assert_equal [SAME.map { it + 12 }, SAME], bars(HIGHER, 2)
    assert_equal [[36, 38, 40, 43]], bars("every(cycle: 1) { |notes| notes.map { it - 1 } }", 1)
    assert_equal [[0, 49], [0.5, 41]],
                 one_bar("peek(at: 1, of: 2) { |notes| notes.map { it + 12 } }", notes: ":c4, :e4")
    assert_equal [[37, 49, 41, 53]],
                 bars("every(cycle: 1) { |notes| notes.flat_map { [it, it + 12] } }", 1, notes: ":c4, :e4")
  end

  def test_everything_in_a_list_or_a_pattern_goes_up
    assert_equal [[49, 53, 56], [37, 41, 44]], bars(HIGHER, 2, notes: "[60, 64], 67")
    assert_equal [[49, 56], [41, 44]], bars(HIGHER, 2, notes: "alternate(60, 64), 67")
    assert_equal [[49, 53], [37, 41]], bars(HIGHER, 2, notes: "stack(60, 64)").map(&:sort)
    assert_equal [[49], []], bars(HIGHER, 2, notes: "every(60, cycle: 2)")
    assert_equal [[49], [41]], bars(HIGHER, 2, notes: "peek(60, 64, of: 2)")
    assert_equal [[49], [37]], bars(HIGHER, 2, notes: "maybe(60, chance: 1)")
  end

  def test_a_random_melody_stays_the_same_when_it_goes_up
    random = (["choose(60, 62, 64, 67)"] * 8).join(", ")
    higher, normal = notes("freeze { play(#{random}).#{HIGHER} }", cycles: 2).map(&:last).each_slice(8).to_a

    assert_equal(higher, normal.map { |note| note + 12 })
  end

  # In which cycles the notes went up, as true or false.
  def went_up(block, options)
    code = "freeze(#{options}) do\n#{changed('60, 62, 64, 67', block)}\nend"
    notes(code, cycles: 16).group_by { |at, _| at.floor }.values.map { |bar| bar.map(&:last).max > 44 }
  end

  # Like in Strudel: every(4, rev) before a someCyclesBy doesn't change its cycles.
  def test_sometimes_falls_the_same_way_whatever_the_other_lines_do
    up = "sometimes { it.map { |note| note + 12 } }"
    ["every(cycle: 4) { it.reverse }\n#{up}", "every(cycle: 3) { it.rotate }\nevery(cycle: 4) { it.reverse }\n#{up}",
     "every(cycle: 4) { it.reverse }\npeek(at: 1..2, of: 2) { it.#{up} }",
     "peek(of: 2) { it.#{up} }", "steps(of: 3) { it.#{up} }"].each do |block|
      (1..8).each { |seed| assert_equal 1, went_up(block, "seed: #{seed}").uniq.size, block }
    end
    assert_equal went_up(up, "seed: 3, cycles: 16"),
                 went_up("#{up}\nevery(cycle: 4) { it.reverse }", "seed: 3, cycles: 16")
  end

  def test_two_sometimes_have_dice_of_their_own
    up, back = ["{ it.map { |note| note + 12 } }", "{ it.reverse }"].map { |change| "sometimes #{change}" }

    assert_equal 4, bars("#{up}\n#{back}", 100).uniq.size
  end

  def test_rests_holds_and_drums_stay
    assert_equal [[0, 49], [0.75, 53]], one_bar(HIGHER, notes: ":c4, :h, :r, :e4")
    assert_equal pitches("synth(:drums) { play :kick, :snare }"),
                 pitches("synth(:drums) { play(:kick, :snare).map { it + 12 } }")
  end

  def test_a_note_that_goes_too_far
    { "+ 100" => "+100", "- 100" => "-100" }.each do |move, written|
      assert_equal "The note c4 #{written} is out of range for fm",
                   error_from("synth(:fm) { play(:c4).map { it #{move} } }")[:error]
    end
  end

  def test_what_a_note_cannot_do
    ["it * 2", "it + :c4", "it + nil", "it - nil", "it.succ"].each do |wrong|
      assert_equal "A note in this block can only go up or down, in semitones, such as it + 12",
                   error_from("play(60, 62).every(cycle: 4) { |notes| notes.map { #{wrong} } }")[:error], wrong
    end
    assert_match(/into Integer/, error_from("play(60, 62).take(:c4)")[:error])
  end

  def test_moving_all_the_notes
    { "it + 12" => "it.map { |note| note + 12 }", "it - 12" => "it.map { |note| note - 12 }",
      "it.reverse + 12" => "it.map { |note| note + 12 }.reverse" }.each do |short, long|
      assert_equal one_bar("peek(at: 2, of: 2) { #{long} }"), one_bar("peek(at: 2, of: 2) { #{short} }"), short
    end
    assert_equal [*SAME, *BACK], one_bar("every(cycle: 1) { it + it.reverse }").map(&:last)
  end

  def test_other_mistakes_keep_the_words_of_ruby
    assert_match(/undefined method 'revers'/,
                 error_from("play(60, 62).every(cycle: 4) { |notes| notes.revers }")[:error])
  end

  def test_the_mistake_is_in_the_line_of_the_change
    assert_equal 2, error_from(changed("60, 62", "every(cycle: 4) { |notes| nil }"))[:line]
  end

  def test_a_change_without_a_play
    assert_equal "{ |notes| ... } goes after a play: " \
                 "play(:c4, :e4).every(cycle: 4) { |notes| notes.reverse }",
                 error_from("every(cycle: 4) { |notes| notes.reverse }")[:error]
  end

  def test_what_cannot_go_in_a_change
    ["every(4)", "every(60, cycle: 4)", "steps(60, of: 4)", "steps(4)", "maybe(60)"].each do |wrong|
      assert_equal "every, sometimes, maybe, peek and steps take no notes after a dot. " \
                   "An option needs its name, such as cycle: 4",
                   error_from("play(60, 62).#{wrong} { it }")[:error], wrong
    end
  end

  def test_what_cannot_go_in_the_block_of_a_change
    ["every(cycle: 2) { it }", "sometimes", "steps { it }"].each do |wrong|
      assert_equal "A block after a play changes its notes, which are in `it`, such as { it.reverse } " \
                   "or { it.peek(at: 2, of: 2) { it + 12 } }",
                   error_from("play(60, 62).every(cycle: 4) { |notes| #{wrong} }")[:error], wrong
    end
  end

  def test_a_change_needs_a_block
    ["every(cycle: 4)", "sometimes", "peek(of: 2)", "steps(of: 2)", "steps"].each do |wrong|
      assert_equal "every, sometimes, maybe, peek and steps need to know what to change, " \
                   "such as .every(cycle: 4) { it.reverse }", error_from("play(60, 62).#{wrong}")[:error], wrong
    end
    assert_equal "stack needs the notes to put on top, such as .stack { it + 12 }",
                 error_from("play(60, 62).stack")[:error]
  end

  # A condition without a block is for the next change, and no more.
  def test_where_a_change_ends
    assert_equal [BACK, SAME], bars("every(cycle: 2).reverse", 2)
    assert_equal [BACK.rotate, SAME.rotate], bars("every(cycle: 2).reverse.rotate", 2)
    assert_equal bars("every(cycle: 2) { it.peek(of: 2).reverse }", 4), bars("every(cycle: 2).peek(of: 2).reverse", 4)
  end

  def test_any_method_of_a_list_can_follow_a_play
    { "values_at(3, 0)" => [44, 37], "uniq" => SAME, "filter_map { it + 1 }" => [38, 40, 42, 45],
      "drop_while { false }" => SAME, "slice(1, 2)" => [39, 41] }.each do |change, wanted|
      assert_equal [wanted, wanted.reverse], bars("#{change}.every(cycle: 2, at: 2).reverse", 2), change
      assert_equal [wanted, SAME], bars("every(cycle: 2).#{change}", 2), change
    end
  end

  # Such as reverse!, which would change the notes of the next turns too.
  def test_a_method_that_changes_the_list_itself
    ["reverse!", "every(cycle: 1) { it.reverse! }"].each do |change|
      assert_equal [BACK] * 4, bars(change, 4), change
    end
  end

  def test_a_method_that_gives_no_list
    %w[size first sum(0) each_slice(2)].each do |wrong|
      assert_match(/must give back a list|into Integer/, error_from("play(60, 62).#{wrong}")[:error], wrong)
    end
    assert_match(/undefined method 'revers'/, error_from("play(60, 62).revers")[:error])
  end

  def test_plus_and_minus
    assert_equal [SAME.map { it + 12 }, SAME], bars("every(cycle: 2).plus(12)", 2)
    assert_equal [BACK.map { it + 1 }, SAME.map { it + 1 }], bars("every(cycle: 2).reverse\nplus(1)", 2)
    assert_equal bars("minus(12)", 1), bars("plus(-12)", 1)
    assert_equal bars("map { it - 2 }", 1), bars("maybe(chance: 1) { it.minus(2) }", 1)
  end

  def test_plus_on_a_list_and_on_one_note
    assert_equal notes("play scale(:c4, :major) + 2"), notes("play scale(:c4, :major).plus(2)")
    assert_equal notes("play 61, 63"), notes("play [60, 62].map { it.plus(1) }")
  end

  def test_stack_as_a_line
    assert_equal notes("play(60, 62).stack { it + 12 }.reverse.plus(1)"),
                 notes("play 60, 62 do\nstack { it + 12 }\nevery(cycle: 1) { it.reverse }\nplus 1\nend")
    assert_equal notes("play(60, 62).every(cycle: 2).stack { it + 12 }", cycles: 2),
                 notes("play(60, 62) { every(cycle: 2) { stack { plus 12 } } }", cycles: 2)
    assert_equal "stack needs the notes to put on top, such as .stack { it + 12 }",
                 error_from("play(60, 62) { stack }")[:error]
  end

  def test_stack_puts_notes_on_top
    assert_equal notes("play stack(60, 72), stack(62, 74)"), notes("play(60, 62).stack { it + 12 }")
    assert_equal notes("play(60, 62).every(cycle: 2).stack { it + 12 }", cycles: 2),
                 notes("play(60, 62).every(cycle: 2) { stack(it, it + 12) }", cycles: 2)
  end

  def test_a_comment_between_two_changes
    assert_equal BACK, pitches("play(60, 62, 64, 67)\n  # .up(1)\n  .reverse")
  end

  # Without them, the changes go to its notes.
  def test_play_needs_parentheses
    { "play 60, 62" => "every", "play :c4, 60.5" => "every", "play [60, 62]" => "every",
      "play alternate(60, 62)" => "every", "play scale(:c4, :major)" => "every",
      "play :c4, :e4" => "reverse", "play 60, sustain: 1" => "plus",
      "play maybe(60)" => "every", "every(cycle: 2)" => "take" }.each do |play, name|
      result = error_from("#{play}\n.#{name}(12)")

      assert_equal ["#{name} goes after a play, and the play needs parentheses: play(:c4, :e4).#{name}", 2],
                   result.values_at(:error, :line), play
    end
  end

  # Ruby gives { } to the last call, and not to the play.
  def test_a_block_that_goes_to_the_scale
    ["scale(:c4, :major)", "chord(:c4, :major)", "chord_degree(:i, :c4, :major)"].each do |list|
      assert_equal "This block isn't the play's. Give the play parentheses: play(scale(:c4, :major)) { it.reverse }",
                   error_from("play #{list} { it.reverse }")[:error], list
    end
  end

  # Only the song's own code can stop an endless loop.
  def test_a_change_that_never_ends
    assert_match(/never finishes/, error_from("play(60).every(cycle: 2) { loop { 1 } }")[:error])
  end

  def test_the_options_are_checked
    assert_equal "cycle must be a whole number, such as cycle: 4",
                 error_from("play(60, 62).every { |notes| notes.reverse }")[:error]
    assert_equal "chance must be from 0 to 1",
                 error_from("play(60, 62).sometimes(chance: 2) { |notes| notes.reverse }")[:error]
  end

  # A mistake in a change doesn't stay for the next one.
  def test_after_a_mistake_the_next_song_plays
    error_from("play(60, 62).every(cycle: 4) { |notes| nil }")
    assert run!("play 60")[:ok]
  end

  # Each line used to multiply the versions of the ones before it, and a big block left gaps in the sound.
  def test_more_lines_are_not_many_times_more_work
    runs = [4, 8].map do |lines|
      counter = ".sometimes { @runs = @runs.to_i + 1; it.reverse }\n"
      song = Negasonic::Code::SongReader.new("play(60, 62, 64)\n#{counter * lines}").read
      song.instance_variable_get(:@runs)
    end

    assert_operator runs.last, :<, runs.first * 3
  end

  def test_a_mistake_in_a_line_that_almost_never_runs_shows_at_once
    assert_match(/must give back a list/, error_from("play(60, 62).sometimes(chance: 0) { |notes| 5 }")[:error])
  end

  # Such as one that only some lines together make.
  def test_a_mistake_that_comes_later_keeps_the_notes_as_they_were
    run!("runs = 0\nplay(60, 62).every(cycle: 2) { (runs += 1) > 20 ? raise('late') : it.reverse }")
    40.times { |bar| engine.tick(bar * 2.0) }

    assert_equal([37, 39], engine.tick(80.0).filter_map { |message| message[:note] }.last(2))
  end
end
