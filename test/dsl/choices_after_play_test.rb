# frozen_string_literal: true

require "test_helper"

# alternate, choose and stack in a block after a play take whole lists:
# play(:c4, :e4).then { choose(it.reverse, it + 12) }
class ChoicesAfterPlayTest < Minitest::Test
  include SongHelpers

  def bars(block, cycles, notes: "60, 62, 64, 65")
    played = notes(changed(notes, block), cycles: cycles).group_by { |at, _| at.floor }
    Array.new(cycles) { |bar| played.fetch(bar, []).map { |at, note| [at - bar, note] } }
  end

  # The same notes as this song without a block.
  def assert_plays_like(plain, block, cycles: 4, notes: "60, 62, 64, 65")
    expected = notes("play #{plain}", cycles: cycles).sort
    assert_equal expected, notes(changed(notes, block), cycles: cycles).sort, block
  end

  SAME = "[60, 62, 64, 65]"
  BACK = "[65, 64, 62, 60]"
  HIGH = "[72, 74, 76, 77]"

  def test_alternate_takes_turns
    assert_plays_like "alternate(#{BACK}, #{HIGH})", "then { alternate(it.reverse, it + 12) }"
    assert_plays_like "alternate(#{BACK}, #{HIGH}, [60, 62])", "then { alternate(it.reverse, it + 12, it.first(2)) }",
                      cycles: 6
  end

  # If it counted all the cycles, every would always find the same one.
  def test_alternate_counts_the_times_that_it_plays
    assert_plays_like "alternate(#{BACK}, #{SAME}, #{HIGH}, #{SAME})",
                      "every(cycle: 2) { alternate(it.reverse, it + 12) }", cycles: 8
    assert_plays_like "alternate([62, 60, 64, 65], [60, 62, 65, 64], [72, 74, 64, 65], [60, 62, 76, 77])",
                      "peek(of: 2) { alternate(it.reverse, it + 12) }", cycles: 8
  end

  def test_choose_is_one_of_them_at_random
    found = bars("then { choose(it.reverse, it + 12) }", 40).map { |bar| bar.map(&:last) }

    assert_equal [[42, 41, 39, 37], [49, 51, 53, 54]], found.uniq.sort
    assert_operator found.chunk_while { |one, other| one == other }.count, :>, 5
  end

  def test_choose_in_a_freeze_falls_the_same_way
    song = "freeze(seed: 3, cycles: 4) { play(60, 62).then { choose(it.reverse, it + 12) } }"
    first, again = notes(song, cycles: 8).map(&:last).each_slice(8).to_a

    assert_equal first, again
    assert_equal first, notes(song, cycles: 4).map(&:last)
  end

  def test_stack_plays_them_together
    assert_plays_like "stack(60, 72), stack(62, 74), stack(64, 76), stack(65, 77)", "then { stack(it, it + 12) }"
    assert_plays_like "stack(#{SAME}, [60, 62, 64])", "then { stack(it, it.first(3)) }"
    assert_plays_like "60, 62, 64, stack(65, 77)", "peek(of: 4, at: 4) { stack(it, it + 12) }"
  end

  def test_a_stack_can_change_again
    assert_plays_like "stack(#{BACK}, #{HIGH}.reverse)", "every(cycle: 1) { stack(it, it + 12).reverse }"
    assert_plays_like "stack(60, 72), stack(62, 74), stack(65, 77), stack(64, 76)",
                      "every(cycle: 1) { stack(it, it + 12) }\npeek(of: 2, at: 2) { it.reverse }"
    assert_plays_like "stack([72, 74, 76, 77], [72, 74, 76])",
                      "then { stack(it, it.first(3)) + 12 }"
  end

  def test_a_hold_in_a_stack_is_only_for_its_own_notes
    assert_plays_like "stack([60, :h], [72, 76])", "then { stack(it.first(2), [it[0] + 12, it[2] + 12]) }",
                      notes: "60, :h, 64"
  end

  # The ones that don't play leave their time silent.
  def test_maybe_decides_for_each_note
    found = bars("then { maybe(it + 12, chance: 0.5) }", 60, notes: "60, 62")

    assert_equal [[], [[0, 49]], [[0, 49], [0.5, 51]], [[0.5, 51]]], found.uniq.sort
    assert_equal [[0, 37], [0.25, 39]], bars("peek(at: 2, of: 2) { maybe(it, chance: 0) }", 1).first
    assert_plays_like HIGH, "then { maybe(it + 12, chance: 1) }"
    assert_plays_like "[60, 74, 64, 65]", "peek(at: 2, of: 4) { it.map { maybe(it + 12, chance: 1) } }"
  end

  def test_maybe_with_what_comes_before_and_after_it
    song = "every(cycle: 2).steps(of: 9).peek(at: 2, of: 3) { maybe(it.up(5), chance: 0.5) }\n" \
           "every(cycle: 1) { it.up(1) }"
    counts = bars(song, 200, notes: "scale(:a3, :minor_pentatonic)").map(&:size)

    assert_equal [6], counts.each_slice(2).map(&:last).uniq
    assert_equal [6, 7, 8, 9], counts.each_slice(2).map(&:first).uniq.sort
  end

  def test_maybe_plays_a_stack_together_or_not_at_all
    found = bars("then { maybe(stack(it, it + 12), chance: 0.5) }", 40, notes: "60").map { |bar| bar.map(&:last).sort }

    assert_equal [[], [37, 49]], found.uniq.sort
  end

  def test_each_note_can_choose_too
    assert_plays_like "stack(60, 72), stack(62, 74)", "map { stack(it, it + 12) }", notes: "60, 62"
    found = bars("map { choose(it, it + 12) }", 40, notes: "60, 62").map { |bar| bar.map(&:last) }

    assert_equal [[37, 39], [37, 51], [49, 39], [49, 51]], found.uniq.sort
  end

  def test_with_up_in_a_scale
    assert_plays_like "stack(:a3, :d4), stack(:c4, :e4)", "then { stack(it, it.up(2)) }",
                      notes: "scale(:a3, :minor_pentatonic).first(2)"
  end

  def lists_for(name) = "In a block after a play, #{name} takes its notes changed, such as #{name}(it.reverse, it + 12)"

  MAYBE = "In a block after a play, maybe takes its notes, such as maybe(it, chance: 0.7)"

  def test_mistakes
    { "alternate { it.reverse }" => lists_for("alternate"), "choose(:c4, :e4)" => lists_for("choose"),
      "stack(it, :c4)" => lists_for("stack"), "choose()" => lists_for("choose"),
      "alternate(it, it.drop(9))" => "This block leaves no notes. For silence, use :rest",
      "maybe(it, it.reverse)" => MAYBE, "maybe(:c4)" => MAYBE, "maybe(it) { it + 12 }" => MAYBE,
      "maybe(it, chance: 2)" => "chance must be from 0 to 1" }
      .each { |code, message| assert_equal message, error_from("play(60, 62).then { #{code} }")[:error], code }
  end

  def test_after_the_block_they_take_notes_again
    played = notes("play(60).then { stack(it, it + 12) }\nplay alternate(60, 62), choose(64)")

    assert_equal [[0.5, 37], [0.75, 41]], played.last(2)
  end
end
