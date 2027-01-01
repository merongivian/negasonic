# frozen_string_literal: true

require "test_helper"

# maybe with a block in the block of a play changes some of its notes, one by one: play(:c4, :e4) { maybe { it + 12 } }
class MaybeInPlayTest < Minitest::Test
  include SongHelpers

  # The notes of each cycle, with their places.
  def bars(block, cycles, notes: "60, 62")
    played = notes("play #{notes} do\n#{block}\nend", cycles: cycles).group_by { |at, _| at.floor }
    Array.new(cycles) { |bar| played.fetch(bar, []).map { |at, note| [(at - bar).round(4), note] } }
  end

  def test_each_note_changes_or_stays
    found = bars("maybe { it + 12 }", 80).map { |bar| bar.map(&:last) }

    assert_equal [[37, 39], [37, 51], [49, 39], [49, 51]], found.uniq.sort
  end

  def test_the_chance
    up = bars("maybe(chance: 0.2) { it + 12 }", 500).flatten(1).count { |_, note| note > 48 }

    assert_includes 130..270, up
    assert_equal [[0, 37], [0.5, 39]], bars("maybe(chance: 0) { it + 12 }", 1).first
    assert_equal [[0, 49], [0.5, 51]], bars("maybe(chance: 1) { |note| note + 12 }", 1).first
  end

  def test_at_the_end_of_a_chain
    chain = "sometimes(chance: 1).steps(of: 9).peek(at: 2, of: 3).maybe(chance: 0.5) { it + 12 }"
    found = bars(chain, 80, notes: "60").map { |bar| bar.map(&:last) }

    middles = [37, 49].repeated_permutation(3).to_a

    assert_equal(middles.map { |middle| [37, 37, 37, *middle, 37, 37, 37] }, found.uniq.sort)
  end

  def test_along_the_scale_of_each_note
    changed = notes("play(scale(:c4, :major)) { maybe(chance: 1) { it.up(2) } }")

    assert_equal notes("play scale(:c4, :major).up(2)"), changed
  end

  def test_another_pattern_can_follow_it
    assert_equal [[[0, 49], [0.5, 51]], [[0, 37], [0.5, 39]]], bars("maybe(chance: 1).every(cycle: 2) { it + 12 }", 2)
  end

  # In the time of the note.
  def test_a_note_can_become_several
    assert_equal [[0, 37], [0.25, 49], [0.5, 39], [0.75, 51]], bars("maybe(chance: 1) { [it, it + 12] }", 1).first
    assert_equal [[0, 37], [0, 49], [0.5, 39], [0.5, 51]], bars("maybe(chance: 1) { stack(it, it + 12) }", 1).first.sort
  end

  def test_a_freeze_keeps_them
    song = "freeze(seed: 2, cycles: 3) { play(60, 62, 64, 65) { maybe { it + 12 } } }"
    first, again = notes(song, cycles: 6).map(&:last).each_slice(12).to_a

    assert_equal first, again
    assert_operator first.each_slice(4).uniq.size, :>, 1
  end

  def test_what_comes_after_it_falls_the_same_way
    after = "sometimes { it.reverse }"
    with, without = ["maybe(chance: 1) { choose(it, it) }\n#{after}", "maybe(chance: 0) { choose(it, it) }\n#{after}"]
                    .map { |block| notes("freeze(seed: 5, cycles: 9) { play(60, 62) { #{block} } }", cycles: 9) }

    assert_equal with, without
  end

  def test_the_editor_lights_up_the_ones_that_changed
    code = "play 60 do\nmaybe(chance: 1) { it + 12 }\nend"
    result = run!(code)
    note = (result[:messages] + engine.tick(0.0)).find { |message| message[:do] == "note" }

    assert_includes note[:written].map { |one| result[:places][one] }, [[1, 0], [1, 16]]
  end

  # Outside the block of a play it goes around lines, as always.
  def test_around_lines_in_a_chain
    played = notes("every(cycle: 2).maybe(chance: 1) { play 60; play 62 }", cycles: 4)

    assert_equal notes("every(cycle: 2) { play 60; play 62 }", cycles: 4), played
  end

  ONE = "In the block of maybe, it is one note, such as maybe { it + 12 }. To change the whole list, use sometimes"

  def test_mistakes
    { "maybe { it.reverse }" => ONE, "maybe(chance: 0) { it.shuffle }" => ONE, "maybe { |note| 5 }" => ONE,
      "every(cycle: 2).maybe { it.first(2) }" => ONE, "maybe(chance: 2) { it + 12 }" => "chance must be from 0 to 1",
      "maybe { |note| [] }" => "This block leaves no notes. For silence, use :rest",
      "maybe { it + :c4 }" => "A note in this block can only go up or down, in semitones, such as it + 12" }
      .each { |code, message| assert_equal message, error_from("play(60, 62) { #{code} }")[:error], code }
    assert_match(/need a block of their own/, error_from("play(60, 62) { maybe(chance: 0.2) }")[:error])
  end
end
