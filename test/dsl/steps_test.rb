# frozen_string_literal: true

require "test_helper"

# steps(:c4, :e4, :g4) in a play: the next 4 of its notes in each cycle, going back to the first when they run out.
# SunVox's numbers for the default synth's c4, e4 and g4 are 37, 41 and 44.
class StepsTest < Minitest::Test
  include SongHelpers

  # The notes of each bar.
  def bars(code, count) = notes(code, cycles: count).group_by { |at, _| at.floor }.values.map { |bar| bar.map(&:last) }

  def test_each_bar_carries_on
    assert_equal [[37, 41, 44, 37], [41, 44, 37, 41], [44, 37, 41, 44], [37, 41, 44, 37]],
                 bars("play steps(:c4, :e4, :g4)", 4)
    assert_equal [0, 0.25, 0.5, 0.75], notes("play steps(:c4, :e4, :g4)").map(&:first)
  end

  def test_how_many_in_each_bar
    assert_equal [[37, 41], [44, 37], [41, 44]], bars("play steps(:c4, :e4, :g4, of: 2)", 3)
    assert_equal [[37, 41, 44, 37, 41, 44, 37, 41]], bars("play steps(:c4, :e4, :g4, of: 8)", 1)
  end

  def test_a_whole_scale
    assert_equal [[37, 39, 41, 42, 44], [46, 48, 49, 37, 39]], bars("play steps(*scale(60, :major), of: 5)", 2)
  end

  def test_a_number_without_a_name_is_a_note
    assert_equal [[37, 41, 44, 37]], bars("play steps(60, 64, 67)", 1)
    assert_equal [[37, 41, 44, 37]], bars("play steps(:c4, 64, :g4)", 1)
    assert_equal [[25, 30, 25, 30]], bars("with_synth(:drums) { play steps(:kick, 30) }", 1)
  end

  def test_it_is_the_same_as_an_expanded_cycle
    assert_equal notes("cycle(expand: 3) { 4.times { play 60, 64, 67 } }", cycles: 6),
                 notes("play steps(:c4, :e4, :g4)", cycles: 6)
  end

  def test_it_takes_the_time_of_one_note
    assert_equal [[0, 37], [0.5, 41], [0.75, 44], [1, 37], [1.5, 41], [1.75, 44]],
                 notes("play 60, steps(64, 67, of: 2)", cycles: 2)
  end

  def test_what_it_can_hold
    assert_equal [[37, 41], [37], [41]], bars("play steps(60, [64, :rest], :rest, of: 2)", 3)
    assert_equal [[37, 41], [37, 41], [37, 44], [37, 44]], bars("play steps(60, alternate(64, 67), of: 2)", 4)
    assert_equal [[37, 39, 41, 42], [44, 46, 48, 49]], bars("play steps(*scale(60, :major))", 2)
  end

  # Working out each repeat made big songs slow to change, and a slider in `of` left gaps in the sound.
  def test_repeating_a_line_is_not_more_work
    songs = [6, 16].map { |of| "steps(of: #{of}) { play(60, 62) { every(cycle: 2) { it.reverse } } }" }
    possible, more = songs.map { |song| Negasonic::Code::SongReader.new(song).read.cycles.first.possible_steps.size }

    assert_equal 4, possible
    assert_equal possible, more
  end

  def test_a_wrong_number_of_notes
    ["play steps(60, of: 0)", "play steps(60, of: 1.5)", "steps(of: nil) { play 60 }",
     "play(60) { steps(of: 0) { it } }"].each do |wrong|
      assert_equal "of must be a whole number, such as of: 4", error_from(wrong)[:error], wrong
    end
  end

  def test_it_needs_a_note
    assert_equal "Give the notes in brackets or in a block", error_from("play steps(of: 4)")[:error]
  end
end
