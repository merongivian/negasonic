# frozen_string_literal: true

require "test_helper"

# maybe: a note that plays only some of the times. maybe(:hat) is for one note, and cycle(:maybe) for all of them.
# SunVox's number for the default synth's 60 is 37.
class MaybeTest < Minitest::Test
  include SongHelpers

  def test_a_note_with_its_chance
    assert_equal [[0, 37]], notes("play 60, maybe(64, 0.0)")
    assert_equal [[0, 37], [0.5, 41]], notes("play 60, maybe(64, 1.0)")
  end

  def test_the_chance_can_go_first_or_last_or_have_its_name
    ["0.0, 60, 64", "60, 64, 0.0", "60, 64, chance: 0.0", "60, 64, chance: 0"].each do |never|
      assert_empty notes("play maybe(#{never})"), never
    end
    ["1.0, 60, 64", "60, 64, 1.0", "60, 64, chance: 1.0", "60, 64, chance: 1"].each do |always|
      assert_equal [[0, 37], [0.5, 41]], notes("play maybe(#{always})"), always
    end
  end

  # If it only failed while playing, it would stop the song.
  def test_a_wrong_chance_is_a_mistake
    ["60, chance: 80", "60, chance: 'x'", "60, chance: nil", "60, 1.5", "-0.5, 60"].each do |wrong|
      assert_equal "chance must be from 0 to 1", error_from("play 60, alternate(60, maybe(#{wrong}))")[:error], wrong
    end
  end

  def test_a_chance_of_its_own_in_each_form
    ["maybe(0.1, 60)", "maybe(60, chance: 0.1)"].each do |rarely|
      assert_includes 5..50, notes("200.times { play #{rarely} }").size, rarely
    end
  end

  def test_half_of_the_times
    assert_includes 50..150, notes("200.times { play maybe(60) }").size
    assert_includes 50..150, notes("cycle(:maybe) { 200.times { play 60 } }").size
    assert_includes 5..50, notes("200.times { play maybe(60, 0.1) }").size
  end

  def test_a_cycle_with_its_chance
    assert_equal([0, 1, 1], [0, 1, false].map { |chance| notes("cycle(maybe: #{chance}) { play 60 }").size })
  end

  def test_both_together
    assert_empty notes("cycle(maybe: 1) { play maybe(60, 0.0) }")
    assert_empty notes("cycle(maybe: 0) { play maybe(60, 1.0) }")
    assert_includes 20..90, notes("cycle(:maybe) { 200.times { play maybe(60) } }").size
  end

  # The notes of each cycle where `code` plays.
  def bars(code, count = 200)
    notes(code, cycles: count).group_by { |at, _| at.floor }.values.map { |bar| bar.map(&:last) }
  end

  def test_every_note_has_its_own_chance
    assert_equal [[37], [37, 41], [41]], bars("play maybe(60, 64)").uniq.sort
    assert_equal [[0, 37], [0.5, 41], [0.75, 44]], notes("play 60, maybe(64, 67, 1.0)")
    assert_equal [[0, 37]], notes("play 60, maybe(64, 67, 0.0)")
  end

  def test_a_list_plays_whole_or_not_at_all
    bars = bars("play maybe([60, [64, 67]])")

    assert_equal [[37, 41, 44]], bars.uniq
    assert_includes 50..150, bars.size
  end

  def test_a_list_over_several_bars_is_still_one_group
    pairs = bars("cycle(expand: 2) { play maybe([60, 64]) }").flatten.each_slice(2)

    assert_equal [[37, 41]], pairs.to_a.uniq
  end

  def test_a_group_and_a_note_together
    assert_equal [[37, 41], [37, 41, 44], [44]], bars("play maybe([60, 64], 67)").uniq.sort
  end

  def test_one_inside_the_other
    assert_equal [[37], [37, 41]], bars("play maybe([60, maybe(64)])").uniq.sort
  end

  def test_each_time_in_the_same_cycle_has_its_own_chance
    assert_includes 50..150, notes("play steps(200, maybe([60, 64]))").size / 2
    assert_equal [[37], [37, 37]], bars("play steps(2, maybe(60))").uniq.sort
  end

  def test_with_alternate
    assert_equal [[0, 37], [2, 37]], notes("play alternate(60, maybe(64, 0.0))", cycles: 3)
    assert_equal [[0, 37], [1, 41]], notes("play maybe(alternate(60, 64), 1.0)", cycles: 2)
  end

  def test_only_notes_are_skipped
    run!("cycle(maybe: 0) { play 60, :rest }")

    assert_equal(["rest"], engine.tick(0.3).map { |message| message[:do] })
  end
end
