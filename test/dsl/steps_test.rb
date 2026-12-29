# frozen_string_literal: true

require "test_helper"

# steps(:c4, :e4, :g4) in a play: 4 of its notes in every bar, and the next bar carries on where the last one stopped.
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
    assert_equal [[37, 41], [44, 37], [41, 44]], bars("play steps(:c4, :e4, :g4, per_cycle: 2)", 3)
    assert_equal [[37, 41, 44, 37, 41, 44, 37, 41]], bars("play steps(:c4, :e4, :g4, per_cycle: 8)", 1)
  end

  def test_a_number_first_is_how_many
    assert_equal bars("play steps(:c4, :e4, :g4, per_cycle: 8)", 3), bars("play steps(8, :c4, :e4, :g4)", 3)
    assert_equal [[37, 41], [44, 37]], bars("play steps(2, 60, 64, 67)", 2)
  end

  def test_a_number_before_a_scale
    assert_equal bars("play steps(*scale(60, :major), per_cycle: 5)", 3), bars("play steps(5, *scale(60, :major))", 3)
  end

  def test_with_per_cycle_every_number_is_a_note
    assert_equal [[37, 41], [44, 37]], bars("play steps(60, 64, 67, per_cycle: 2)", 2)
  end

  def test_it_is_the_same_as_an_expanded_cycle
    assert_equal notes("cycle(expand: 3) { 4.times { play 60, 64, 67 } }", cycles: 6),
                 notes("play steps(:c4, :e4, :g4)", cycles: 6)
  end

  def test_it_takes_the_time_of_one_note
    assert_equal [[0, 37], [0.5, 41], [0.75, 44], [1, 37], [1.5, 41], [1.75, 44]],
                 notes("play 60, steps(2, 64, 67)", cycles: 2)
  end

  def test_what_it_can_hold
    assert_equal [[37, 41], [37], [41]], bars("play steps(2, 60, [64, :rest], :rest)", 3)
    assert_equal [[37, 41], [37, 41], [37, 44], [37, 44]], bars("play steps(2, 60, alternate(64, 67))", 4)
    assert_equal [[37, 39, 41, 42], [44, 46, 48, 49]], bars("play steps(*scale(60, :major))", 2)
  end

  def test_it_needs_a_note
    assert_equal "alternate needs at least one note", error_from("play steps(per_cycle: 4)")[:error]
    assert_equal "alternate needs at least one note", error_from("play steps(4)")[:error]
  end
end
