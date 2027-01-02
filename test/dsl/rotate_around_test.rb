# frozen_string_literal: true

require "test_helper"

# Everything in a block starts from another note: rotate(1) { play :c4, :e4; play :g4, :b4 }
class RotateAroundTest < Minitest::Test
  include SongHelpers

  PLAYS = "play :c4, :d4, :e4, :f4\nplay :g4, :a4, :b4, :c5\n"
  ALL = "play(:c4, :d4, :e4, :f4, :g4, :a4, :b4, :c5)"
  CONDITIONS = ["", "peek(at: 2, of: 2).", "every(cycle: 2).", "steps(of: 3).", "every(cycle: 2).peek(of: 2)."].freeze

  def assert_same(wanted, code, cycles: 6)
    assert_equal notes(wanted, cycles: cycles).sort, notes(code, cycles: cycles).sort, code
  end

  def test_all_the_plays_are_one_list
    CONDITIONS.product(["rotate", "rotate(1)", "rotate(3)", "rotate(-1)"]).each do |condition, change|
      assert_same "#{ALL}.#{condition}#{change}", "#{condition}#{change} do\n#{PLAYS}end"
    end
    assert_same "play :e4, :g4\nplay :b4, :c4", "rotate { play :c4, :e4\nplay :g4, :b4 }"
  end

  def test_each_play_on_its_own
    CONDITIONS.product([["rotate", "rotate(:each)"], ["rotate(2)", "rotate(2, :each)"],
                        ["rotate(2)", "rotate(2, each: true)"]]).each do |condition, (change, each)|
      wanted = PLAYS.lines.map { |play| "play(#{play.strip.delete_prefix('play ')}).#{condition}#{change}" }

      assert_same wanted.join("\n"), "#{condition}#{each} do\n#{PLAYS}end"
    end
  end

  def test_chords_stay_together
    assert_same "stack { play :d4, :e4, :c4\nplay :d5, :e5, :c5 }",
                "rotate { stack { play :c4, :d4, :e4\nplay :c5, :d5, :e5 } }"
  end

  def test_as_a_line_of_a_play
    assert_same "#{ALL}.rotate(3)", "#{ALL} { rotate 3 }"
  end

  def test_mistakes
    assert_equal "rotate needs plays in a block, such as rotate(1) { play :c4 }, or notes before it, such as " \
                 "play(:c4).rotate(1)", error_from("rotate(1)")[:error]
    assert_match(/no implicit conversion of Symbol/, error_from("rotate(:a) { play :c4, :e4 }")[:error])
    assert_match(/\Aeach is for several plays/, error_from("play(:c4, :e4).rotate(1, :each)")[:error])
  end
end
