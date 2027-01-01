# frozen_string_literal: true

require "test_helper"

# A change that can't take the notes that the ones before it left, because they are too high, or can't be cut.
class ChangesThatDoNotFitTest < Minitest::Test
  include SongHelpers

  # The notes of each of the first 6 cycles, in semitones from the first one of the second cycle.
  def notes_in_cycles(code)
    played = notes(code, cycles: 6)
    first = played.find { |at,| at == 1 }.last
    (0...6).map { |cycle| played.select { |at,| at.floor == cycle }.map { |_, note| note - first } }
  end

  # Only the 7th one is too high, and only in the first cycle.
  def test_one_that_goes_too_high_is_left_out
    ups = ["every(cycle: 6).plus(12)"] * 7

    wanted = [[72, 76], [0, 4], [0, 4], [0, 4], [0, 4], [0, 4]]

    assert_equal wanted, notes_in_cycles("play(:c4, :e4).#{ups.join('.')}")
    assert_equal wanted, notes_in_cycles("play :c4, :e4 do\n#{ups.join("\n")}\nend")
  end

  def test_the_ones_after_it_go_on
    song = "play :c3, :e3, :g3 do\nevery(cycle: 6).rhythm('x.x.xx.x')\nevery(cycle: 2).peek(at: 1, of: 3).plus(12)\n" \
           "every(cycle: 3) { it.minus(1) }\nend"

    assert_equal [[-1, 3, 6, -1, 3], [0, 4, 7], [12, 4, 7], [-1, 3, 6], [12, 4, 7], [0, 4, 7]], notes_in_cycles(song)
  end

  MISTAKES = {
    "play(:c4).sometimes(chance: 0.01).plus(100)" => /out of range/,
    "play(:c4, :e4).every(cycle: 50, at: 30) { it.plus(100) }" => /out of range/,
    "play(:c4, :e4, :g4).every(cycle: 9).peek(at: 1, of: 2) { it.reverse }" => /can't be cut/,
    "play :c4, :e4, :g4 do\nplus 12\nrhythm 'x.x.xx.x'\npeek(at: 1, of: 3) { it.reverse }\nend" => /can't be cut/,
    "play(:c4).plus(50).plus(50)" => /out of range/,
    "play(:c4) { every(cycle: 2) { plus 50\nplus 50 } }" => /out of range/
  }.freeze

  # By itself, or with the ones that always happen.
  def test_one_that_never_fits_is_a_mistake
    MISTAKES.each { |code, message| assert_match message, error_from(code)[:error], code }
  end

  # Random choices can't decide that one of them is right.
  def test_both_ways_to_write_them_give_the_same_mistake
    change = "peek(of: 2) { it.rhythm('x.xx') { it + 12 }.peek(of: 2) { it.take(3) }.rhythm(2, of: 4) }"
    dots = "play(60, [62, 64], :r, 65).steps(of: 2) { it.#{change} }"
    lines = "play 60, [62, 64], :r, 65 do\nsteps(of: 2) { #{change} }\nend"

    [dots, lines].each do |code|
      assert_match(/can't be cut/, error_from("freeze(seed: 21, cycles: 5) { rhythm(3, of: 4) { #{code} } }")[:error])
    end
  end

  # A small song tries each part of a steps before it plays. A big one starts sooner.
  def test_big_songs_start_soon
    song = "runs = 0\nplay :c4, :e4 do\n#{"sometimes.maybe { it }\n" * 80}steps(of: 3) { it }\n" \
           "every(cycle: 1) { runs += 1\nraise 'too many' if runs > 5\nit }\nend"

    assert run!(song)[:ok]
  end

  # Before it plays, it's left out when all of them happen, so no note says where it's written.
  def test_one_that_was_left_out_still_lights_up
    song = "play :c4, :e4, :g4 do\nevery(cycle: 2, at: 2).rhythm('x.x.xx.x')\n" \
           "every(cycle: 3).peek(at: 1, of: 3).plus(1)\n#{"sometimes.maybe { it }\n" * 110}end"
    places = run!(song)[:places].map(&:first)

    assert_includes places, [1, 0]
    assert_includes places, [2, 0]
  end
end
