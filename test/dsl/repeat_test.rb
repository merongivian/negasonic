# frozen_string_literal: true

require "test_helper"

# repeat(2) plays each note of a list twice in a row: [:c4, :e4].repeat(2) is c4 c4 e4 e4
class RepeatTest < Minitest::Test
  include SongHelpers

  SCALE = "scale(:a3, :minor_pentatonic)"

  def play(block, notes = "60, 62") = notes("play(#{notes}) { #{block} }")

  def test_each_note_several_times_in_the_same_time
    assert_equal [[0, 37], [0.25, 37], [0.5, 39], [0.75, 39]], play("it.repeat(2)")
    assert_equal play("it.repeat(2)"), play("every(cycle: 1) { |notes| notes.repeat(2) }")
    assert_equal play("it"), play("it.repeat(1)")
  end

  # Each repeat is what the block makes of the one before it.
  def test_with_a_block
    assert_equal [37, 38, 39, 39, 40, 41], play("it.repeat(3) { it + 1 }").map(&:last)
    assert_equal notes("play #{SCALE}.first(3)"), play("it.repeat(3) { it.up(1) }", "#{SCALE}.first(1)")
    assert_equal play("it"), play("it.repeat(1) { it + 1 }")
  end

  def test_outside_the_block_of_a_play
    assert_equal notes("play 60, 60, 62, 62"), notes("play [60, 62].repeat(2)")
    assert_equal notes("play 60, 67, 62, 69"), notes("play [60, 62].repeat(2) { it + 7 }")
    assert_equal notes("play(#{SCALE}) { it.repeat(3) { |note| note.up(1) } }"),
                 notes("play #{SCALE}.repeat(3) { |note| note.up(1) }")
    assert_equal notes("play [60, 60], [62, 62]"), notes("play [60, 62].map { it.repeat(2) }")
  end

  def test_one_note
    assert_equal [[0, 37], [0.25, 37], [0.5, 39], [0.75, 39]], play("maybe(chance: 1) { it.repeat(2) }")
    assert_equal [37, 38, 39, 40], play("maybe(chance: 1) { it.repeat(2) { it + 1 } }").map(&:last)
    assert_equal [[0, 37], [0.25, 49], [0.5, 39]], play("every(notes: 2) { it.repeat(2) { it + 12 } }")
  end

  def test_with_other_patterns_and_methods
    assert_equal [39, 39, 37, 37], play("it.repeat(2).reverse").map(&:last)
    assert_equal [39, 39, 37, 37], play("it.reverse.repeat(2)").map(&:last)
    assert_equal [37, 39, 39], play("peek(at: 2, of: 2) { it.repeat(2) }").map(&:last)
  end

  def test_with_alternate_choose_and_stack
    assert_equal play("it.repeat(2)"), play("choose(it.repeat(2), it.repeat(2))")
    assert_equal [[0, 37], [0, 37], [0.25, 37], [0.5, 39], [0.5, 39], [0.75, 39]], play("stack(it, it.repeat(2))").sort
    assert_includes [[37, 49, 39, 51], [37, 37, 39, 51], [37, 49, 39, 39], [37, 37, 39, 39]],
                    play("it.repeat(2) { choose(it, it + 12) }").map(&:last)
  end

  def test_a_list_or_a_pattern_is_one_note
    assert_equal notes("play [60, 64], [60, 64], 62, 62"), notes("play [[60, 64], 62].repeat(2)")
    assert_equal notes("play [60, 64], [72, 76], 62, 74"), play("it.repeat(2) { it + 12 }", "[60, 64], 62")
    assert_equal notes("play(60, 62) { it.repeat(2) }", cycles: 1),
                 notes("play(alternate(60, 64), 62) { it.repeat(2) }", cycles: 1)
  end

  def test_rests_repeat_too_and_holds_stay_with_their_note
    assert_equal notes("play 60, 60, :r, :r"), play("it.repeat(2)", "60, :r")
    [":h", ":hold"].each do |hold|
      songs = ["play 60, #{hold}, 60, #{hold}, 62, 62", "play [60, #{hold}, 62].repeat(2)",
               "play(60, #{hold}, 62) { it.repeat(2) }"]

      assert_equal(1, songs.map { |song| note_messages(song).map { |one| one.slice(:at, :off, :note) } }.uniq.size)
    end
  end

  def test_drums
    drums = "with_synth(:drums) { play %s }"

    assert_equal notes(format(drums, ":kick, :kick, :hat, :hat")), notes(format(drums, "[:kick, :hat].repeat(2)"))
  end

  def test_an_empty_list
    assert_equal "This block leaves no notes. For silence, use :rest",
                 error_from("play(60) { it.first(0).repeat(2) }")[:error]
  end

  WHOLE = "repeat takes a whole number, such as repeat(2)"
  ONE_NOTE = "The block of repeat gives back one note, such as repeat(3) { it + 12 }"

  def test_mistakes
    %w[0 -1 1.5 :c4 nil].each do |wrong|
      assert_equal WHOLE, error_from("play(60) { it.repeat(#{wrong}) }")[:error], wrong
      assert_equal WHOLE, error_from("play [60].repeat(#{wrong})")[:error], wrong
      assert_equal WHOLE, error_from("play(60) { maybe { it.repeat(#{wrong}) } }")[:error], wrong
    end
    ["play(60) { it.repeat(2) { nil } }", "play(60) { it.repeat(2) { 60 } }", "play(60) { it.repeat(2) { [it, it] } }",
     "play [60].repeat(2) { nil }"].each { |code| assert_equal ONE_NOTE, error_from(code)[:error], code }
  end

  def test_the_editor_knows_where_each_repeat_is_written
    result = run!("play [60, 62].repeat(2) { it + 12 }")
    written = (result[:messages] + engine.tick(0.0)).filter_map { |message| message[:written] }

    assert_equal written[0], written[1]
    assert_includes result[:places].values_at(*written[0]), [[0, 6], [0, 8]]
  end
end
