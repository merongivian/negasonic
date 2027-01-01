# frozen_string_literal: true

require "test_helper"

# rhythm as a line in the block of a play: play(:c4, :e4) { rhythm("x..x") { it + 12 } }
class RhythmInPlayTest < Minitest::Test
  include SongHelpers

  MELODY = "60, 62, 64, 65, 67, 69"

  def play(block, notes: MELODY, cycles: 1) = notes("play(#{notes}) do\n#{block}\nend", cycles: cycles)

  # The notes of each cycle.
  def bars(block, cycles)
    play(block, cycles: cycles).group_by { |at, _| at.floor }.values.map { |bar| bar.map(&:last) }
  end

  def test_without_a_block
    assert_equal [[0, 37], [0.375, 39], [0.75, 41]], play('rhythm("x..x..x.")')
    assert_equal play('rhythm("x..x..x.")'), play("rhythm(3, of: 8)")
    assert_empty play('rhythm("...")')
  end

  # The block gets the notes that play, without the silences, and the rhythm stays.
  def test_with_a_block
    assert_equal [[0, 49], [0.375, 51], [0.75, 53]], play('rhythm("x..x..x.") { it + 12 }')
    assert_equal [[0, 41], [0.375, 39], [0.75, 37]], play('rhythm("x..x..x.") { |notes| notes.reverse }')
    assert_equal [[0.25, 39], [0.75, 37]], play('rhythm(".x.x") { it.rotate }')
    assert_empty play('rhythm("...") { it.reverse }')
  end

  def test_more_or_less_notes_than_places
    assert_equal [37, 37, 39], play('rhythm("x..x..x.") { it.repeat(2) }').map(&:last)
    assert_equal [37, 39, 37], play('rhythm("x..x..x.") { it.first(2) }').map(&:last)
    assert_equal [37, 39, 37], play('rhythm("x..x..x.")', notes: "60, 62").map(&:last)
    assert_empty play('rhythm("x..x")', notes: ":r, :r")
  end

  def test_at_the_end_of_a_chain
    plain = [37, 39, 41, 42, 44, 46]

    assert_equal [[37, 39], plain, [37, 39], plain], bars('every(cycle: 2).rhythm("x..x")', 4)
    assert_equal [plain, [49, 51]], bars('every(cycle: 2, at: 2).rhythm("x..x") { it + 12 }', 2)
    assert_equal [[37, 39, 41], [42, 44, 46], [37, 39, 41]], bars('steps(of: 3).rhythm("x..x..x.")', 3)
    assert_equal bars("every(cycle: 2) { every(cycle: 3) { rhythm(2, of: 4) } }", 7),
                 bars("every(cycle: 2).every(cycle: 3).rhythm(2, of: 4)", 7)
    assert_equal [[0, 37], [0.25, 39], [0.5, 41], [0.875, 42]],
                 play('peek(at: 2, of: 2).rhythm("x..x")', notes: "60, 62, 64, 65")
  end

  def test_others_after_it
    assert_equal [[0, 49], [0.375, 39], [0.75, 53]], play('rhythm("x..x..x.").every(notes: 2) { it + 12 }')
    assert_equal [[49, 51], [37, 39]], bars('rhythm("x..x").every(cycle: 2) { it + 12 }', 2)
    assert_equal [[37, 39], [37, 51], [49, 39], [49, 51]], bars('rhythm("x..x").maybe { it + 12 }', 60).uniq.sort
    assert_equal play('rhythm("x..x..x.") { it.reverse }'), play('rhythm("x..x..x.").every(cycle: 1) { it.reverse }')
  end

  # Each line changes what the one before it left.
  def test_with_other_lines
    assert_equal [[0, 49], [0.75, 51]], play("rhythm(\"x..x\")\nevery(cycle: 1) { it + 12 }")
    assert_equal [[0, 46], [0.75, 44]], play("every(cycle: 1) { it.reverse }\nrhythm(\"x..x\")")
    assert_equal [[0, 49], [0.5, 51]], play("rhythm(\"x..x..x.\")\nrhythm(\"x.x.\") { it + 12 }")
  end

  def test_in_the_blocks_of_the_others
    assert_equal [[37, 39], [37, 39, 41, 42, 44, 46]], bars('every(cycle: 2) { rhythm("x..x") }', 2)
    assert_equal [[0, 37], [0.5, 37]], play('maybe(chance: 1) { rhythm("x.x.") }', notes: "60")
  end

  def test_the_editor_lights_it_up
    result = run!("play 60 do\nrhythm(\"x\")\nend")
    note = (result[:messages] + engine.tick(0.0)).find { |message| message[:do] == "note" }

    assert_includes note[:written].map { |one| result[:places][one] }, [[1, 0], [1, 11]]
  end

  def test_mistakes
    { 'rhythm("x-x")' => "A rhythm has an x for each note", "rhythm(3)" => "rhythm takes a text",
      "every(cycle: 9).rhythm(9, of: 8)" => "rhythm takes a text",
      'rhythm("x") { |notes| [] }' => "This block leaves no notes",
      'rhythm("x") { |notes| 60 }' => "This block must give back",
      'rhythm("x").every(cycle: 2)' => "In the block of a play, every",
      "every(cycle: 2)\nrhythm(1, of: 1)" => "In the block of a play, every", 'it.rhythm("x..x") { it + 12 }' =>
      'rhythm takes no block after a list. What changes goes after it: it.rhythm("x..x") + 12' }.each do |code, message|
      assert_match(/\A#{Regexp.escape(message)}/, error_from("play(60, 62) { #{code} }")[:error], code)
    end
  end
end
