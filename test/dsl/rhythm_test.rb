# frozen_string_literal: true

require "test_helper"

# rhythm("x..x") plays the notes of a list, one after the other, where there is an x. The dots are silent.
class RhythmTest < Minitest::Test
  include SongHelpers

  def play(block, notes = "60, 62, 64") = notes("play(#{notes}) { #{block} }")

  def test_each_x_is_the_next_note
    assert_equal [[0, 37], [0.375, 39], [0.75, 41]], play('it.rhythm("x..x..x.")')
    assert_equal play('it.rhythm("x..x..x.")'), play('every(cycle: 1) { |notes| notes.rhythm("x..x..x.") }')
  end

  def test_more_or_less_of_them_than_notes
    assert_equal [37, 39, 41, 37, 39], play('it.rhythm("xxx.xx")').map(&:last)
    assert_equal [[0.5, 37]], play('it.rhythm("..x.")')
    assert_empty play('it.rhythm("....")')
  end

  def test_spaces_are_only_to_read_it_better
    assert_equal play('it.rhythm("x..x..x.")'), play('it.rhythm("x..x ..x.")')
  end

  # The same as Strudel's euclid and Sonic Pi's spread.
  def test_some_notes_spread_over_the_steps
    { "1, of: 8" => "x.......", "2, of: 8" => "x...x...", "3, of: 8" => "x..x..x.", "5, of: 8" => "x.xx.xx.",
      "6, of: 8" => "x.xxx.xx", "7, of: 8" => "xxxxxxx.", "8, of: 8" => "xxxxxxxx", "0, of: 8" => "........",
      "4, of: 9" => "x.x.x.x..", "7, of: 16" => "x..x.x.x..x.x.x.", "1, of: 1" => "x",
      "slider(3), of: 8" => "x..x..x." }
      .each { |numbers, text| assert_equal play("it.rhythm(#{text.inspect})"), play("it.rhythm(#{numbers})"), numbers }
  end

  # An x lasts one step, and what it was before doesn't matter.
  def test_how_long_they_last
    ends = note_messages('play(60, :h, 62) { it.rhythm("x.x.") }').map { |one| one.slice(:at, :off, :note) }

    assert_equal note_messages("play 60, :r, 62, :r").map { |one| one.slice(:at, :off, :note) }, ends
  end

  # Each x is a note, so the silences that were there don't get one.
  def test_it_takes_the_place_of_the_silences_before_it
    assert_equal [[0, 37], [0.5, 39], [0.75, 37]], play('it.rhythm("x.xx")', "60, :r, 62, :rest")
    assert_equal notes("play 60, :r, 62, 60"), notes('play [60, :r, nil, 62, 0].rhythm("x.xx")')
    ["60, 62", "[60, 64], 62", "maybe(60, chance: 1), 62"].each do |melody|
      assert_equal play('it.rhythm("x.xx")', melody), play('it.rhythm("x..x..x.").rhythm("x.xx")', melody), melody
    end
    assert_empty play('it.rhythm("x.xx")', ":r, :r")
  end

  def test_outside_the_block_of_a_play
    assert_equal notes("play 60, :r, :r, 62"), notes('play [60, 62].rhythm("x..x")')
    assert_equal notes("play :r, 60, 62, 60"), notes("play [60, 62].rhythm(3, of: 4).rotate(3)")
    assert_equal notes("play [60, :r, 60, :r], [62, :r, 62, :r]"), notes('play [60, 62].map { it.rhythm("x.x.") }')
  end

  def test_one_note
    assert_equal [[0, 37], [0.5, 39], [0.75, 39]], play('every(notes: 2, at: 2) { it.rhythm("xx") }', "60, 62")
    assert_equal [[0, 37], [0.5, 39]], play('maybe(chance: 1) { it.rhythm("x.") }', "60, 62")
  end

  def test_with_other_patterns_and_methods
    assert_equal [[0, 49], [0.75, 51]], play('it.rhythm("x..x") + 12')
    assert_equal [[0, 37], [0.5, 39], [0.75, 41]], play('peek(at: 2, of: 2) { it.rhythm("xx") }', "60, :r, 62, 64")
    assert_equal play('it.rhythm("x..x")'), play('choose(it.rhythm("x..x"), it.rhythm("x..x"))')
    assert_equal [[0, 37], [0.25, 39], [0.5, 37], [0.75, 39]], play('it.rhythm("xx") + it.rhythm("xx")')
  end

  def test_with_steps_all_the_notes_come
    found = notes('play(60, 62, 64, 65) { steps(of: 3) { it.rhythm("x.xx") } }', cycles: 4).map(&:last)

    assert_equal [37, 39, 41, 42] * 3, found
  end

  def test_a_list_or_a_drum_is_one_note
    assert_equal notes("play [60, 64], :r, 62, [60, 64]"), notes('play [[60, 64], 62].rhythm("x.xx")')
    assert_equal notes("play [60, 64], :r, 62, [60, 64]"), play('it.rhythm("x.xx")', "[60, 64], 62")
    assert_equal notes("with_synth(:drums) { play :kick, :r, :hat }"),
                 notes('with_synth(:drums) { play(:kick, :hat) { it.rhythm("x.x") } }')
  end

  ONLY_X = 'A rhythm has an x for each note and a dot for each silence, such as rhythm("x..x")'
  USAGE = 'rhythm takes a text, or how many notes in how many steps: rhythm("x..x..x.") or rhythm(3, of: 8)'

  def test_mistakes
    { '"x--x"' => ONLY_X, '"X."' => ONLY_X, '""' => ONLY_X, '"  "' => ONLY_X, "3" => USAGE, "9, of: 8" => USAGE,
      "-1, of: 8" => USAGE, "1.5, of: 8" => USAGE, "3, of: 0" => USAGE, "3, of: 8.5" => USAGE, '"x.", of: 8' => USAGE,
      ":x, of: 8" => USAGE, "nil" => USAGE }.each do |wrong, message|
      assert_equal message, error_from("play(60) { it.rhythm(#{wrong}) }")[:error], wrong
      assert_equal message, error_from("play [60].rhythm(#{wrong})")[:error], wrong
    end
  end
end
