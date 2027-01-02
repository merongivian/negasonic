# frozen_string_literal: true

require "test_helper"

# Everything in a block in another order, at random: shuffle { play :c4, :e4; play :g4, :b4 }
class ShuffleAroundTest < Minitest::Test
  include SongHelpers

  PLAYS = "play :c4, :d4, :e4, :f4\nplay :g4, :a4, :b4, :c5\n"
  ALL = "play(:c4, :d4, :e4, :f4, :g4, :a4, :b4, :c5)"

  def assert_same(wanted, code, cycles: 6)
    assert_equal notes(wanted, cycles: cycles).sort, notes(code, cycles: cycles).sort, code
  end

  def test_all_the_plays_are_one_list
    ["", "peek(at: 2, of: 2).", "every(cycle: 2).", "steps(of: 3).", "every(cycle: 2).peek(of: 2)."].each do |condition|
      assert_same "#{ALL}.#{condition}shuffle(seed: 3)", "#{condition}shuffle(seed: 3) do\n#{PLAYS}end"
    end
  end

  def test_each_play_on_its_own
    ["", "peek(at: 2, of: 2).", "every(cycle: 2).", "steps(of: 3)."].each do |condition|
      wanted = PLAYS.lines.map { |play| "play(#{play.strip.delete_prefix('play ')}).#{condition}shuffle(seed: 3)" }

      ["(:each, seed: 3)", "(seed: 3, each: true)"].each do |options|
        assert_same wanted.join("\n"), "#{condition}shuffle#{options} do\n#{PLAYS}end"
      end
    end
  end

  def orders(code) = Array.new(20) { notes(code, cycles: 3).map(&:last).each_slice(8).to_a.tap { @engine = nil } }

  # As after a play: it's the same order in every cycle, and another one when the song loads again.
  def test_without_a_seed
    found = orders("shuffle {\n#{PLAYS}}")

    assert_equal [1], found.map { |cycles| cycles.uniq.size }.uniq
    assert_operator found.uniq.size, :>, 15
    assert_equal [notes(ALL).map(&:last).sort], found.flatten(1).map(&:sort).uniq
  end

  def test_each_play_has_an_order_of_its_own
    halves = orders("shuffle(:each) {\n#{PLAYS}}").map { |cycles| cycles.first.each_slice(4).to_a }

    assert_equal [[[37, 39, 41, 42], [44, 46, 48, 49]]], halves.map { |plays| plays.map(&:sort) }.uniq
    assert_operator halves.count { |first, last| first.map { |note| note + 7 } != last }, :>, 10
  end

  def test_notes_keep_their_length
    lengths = ->(code) { note_messages(code).map { |note| [note[:note], (note[:off] - note[:at]).round(3)] }.sort }

    assert_equal lengths["play :c4\nplay :e4, :g4"], lengths["shuffle { play :c4\nplay :e4, :g4 }"]
  end

  def test_chords_stay_together
    chords = notes("shuffle { stack { play :c4, :d4, :e4\nplay :c5, :d5, :e5 } }").group_by(&:first).values

    assert_equal [[37, 49], [39, 51], [41, 53]], chords.map { |chord| chord.map(&:last).sort }.sort
  end

  def test_as_a_line_of_a_play
    assert_same "#{ALL}.shuffle(seed: 4)", "#{ALL} { shuffle seed: 4 }"
  end

  def test_it_can_freeze
    played = notes("freeze(seed: 2, cycles: 2) { sometimes.shuffle {\n#{PLAYS}} }", cycles: 4).map(&:last)
    first, again = played.each_slice(16).to_a

    assert_equal first, again
  end

  def test_mistakes
    assert_equal "shuffle needs plays in a block, such as shuffle { play :c4 }, or notes before it, such as " \
                 "play(:c4).shuffle", error_from("shuffle")[:error]
    assert_equal "seed must be a whole number, such as seed: 30", error_from("shuffle(seed: 1.5) { play :c4 }")[:error]
    assert_match(/\Aeach is for several plays/, error_from("play(:c4, :e4).shuffle(:each)")[:error])
  end
end
