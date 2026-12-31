# frozen_string_literal: true

require "test_helper"
require "open3"

# freeze: the random things in its block fall the same way each time that the song loads.
# SunVox's numbers for the default synth's 60, 62, 64 and 67 are 37, 39, 41 and 44.
class FreezeTest < Minitest::Test
  include SongHelpers

  RANDOM = "play choose(60, 62, 64, 67), choose(60, 62, 64, 67), choose(60, 62, 64, 67), maybe(60, 62, 64)"

  # The notes of each cycle, with their places in it.
  def bars(code, count)
    played = notes(code, cycles: count).group_by { |at, _| at.floor }
    (0...count).map { |bar| played.fetch(bar, []).map { |at, note| [(at - bar).round(4), note] } }
  end

  def frozen(code, options = "seed: 30") = "freeze #{options} do\n#{code}\nend"

  def test_it_is_the_same_in_each_cycle_and_after_loading_it_again
    first = bars(frozen(RANDOM), 4)

    assert_equal 1, first.uniq.size
    assert_equal first, bars(frozen(RANDOM), 4)
  end

  # Ruby's own `hash` gives other numbers in each process, and so each time that the page opens.
  def test_it_is_the_same_when_the_page_opens_again
    code = "e = Negasonic::Engine.new; at = e.run(ARGV[0]) { 0.0 }[:startsAt]; p e.tick(at - 0.4).map { it[:note] }"
    played = Array.new(2) { Open3.capture2e(RbConfig.ruby, "-Ilib", "-rnegasonic", "-e", code, frozen(RANDOM)).first }

    assert_match(/\d/, played.first)
    assert_equal played.first, played.last
  end

  def test_another_seed_is_another_melody
    assert_operator (1..20).map { |seed| bars(frozen(RANDOM, "seed: #{seed}"), 1) }.uniq.size, :>, 10
    assert_equal bars(frozen(RANDOM, "seed: 1"), 2), bars("freeze do\n#{RANDOM}\nend", 2)
  end

  def test_cycles_says_how_long_the_melody_is
    played = bars(frozen(RANDOM, "seed: 30, cycles: 3"), 9)

    assert_equal 3, played.uniq.size
    assert_equal played.first(3) * 3, played
  end

  def test_everything_random_in_it
    ["play sometimes(60)", "sometimes { play 60; play 62 }", "play maybe(60, 62, 64, 67)",
     "alternate { play choose(60, 62, 64, 67) }", "cycle(maybe: 0.5) { play 60, 62, 64, 67 }",
     "sometimes { cycle { play 60 } }", "play 60, 62, 64, 67 do\nsometimes { |notes| notes.reverse }\nend",
     "play(*[60, 62, 64, 67].shuffle)", "play [choose(60, 62, 64, 67)] * 3", "play [60, 62, 64, 67].sample",
     "with_synth(:fm) { play choose(60, 62, 64, 67) }"].each do |code|
      loads = Array.new(8) { bars(frozen(code), 5) }

      assert_equal 1, loads.uniq.size, code
      assert_equal 1, loads.first.uniq.size, code
    end
  end

  def test_the_rest_goes_on
    assert_equal [[[0, 37]], [[0, 41]], [[0, 37]]], bars(frozen("play alternate(60, 64)"), 3)
  end

  def test_what_is_outside_stays_random
    ["#{frozen('play 60')}\n#{RANDOM}", "#{RANDOM}\n#{frozen('play 60')}"].each do |code|
      assert_operator Array.new(20) { bars(code, 1) }.uniq.size, :>, 5
      assert_operator bars(code, 20).uniq.size, :>, 5
    end
  end

  # The one inside doesn't change what comes after it.
  def test_one_inside_the_other
    code = frozen("play choose(60, 62, 64, 67)\n#{frozen(RANDOM, 'seed: 5')}\n#{RANDOM}")

    assert_equal 1, Array.new(8) { bars(code, 3) }.uniq.size
    assert_equal bars("freeze(seed: 5) { #{RANDOM} }", 1), bars("freeze(seed: 9) { freeze(seed: 5) { #{RANDOM} } }", 1)
  end

  # Like with_fx, it only wraps them: each line is still a part of its cycle.
  def test_its_lines_go_where_they_would_without_it
    assert_equal [[0, 37], [0.5, 39], [0.75, 41]], notes("play 60\nplay 62, 64")
    assert_equal [[0, 37], [0.3333, 39], [0.6667, 41]], notes("play 60\n#{frozen("play 62\nplay 64")}")
    assert_equal [[0, 37], [1, 39], [2, 41]],
                 notes("alternate do\nplay 60\n#{frozen("play 62\nplay 64")}\nend", cycles: 3)
  end

  def test_wrong_options
    ["1.5", "'x'", "nil", ":a"].each do |wrong|
      assert_equal "seed must be a whole number, such as seed: 30",
                   error_from(frozen("play 60", "seed: #{wrong}"))[:error]
    end
    ["0", "1.5", "-1", "nil"].each do |wrong|
      assert_equal "cycles must be a whole number, such as cycles: 4",
                   error_from(frozen("play 60", "cycles: #{wrong}"))[:error]
    end
  end

  def test_without_a_block_or_the_name_of_an_option
    ["freeze(30) { play 60 }", "freeze", "freeze seed: 30", "play freeze(choose(60, 62), seed: 30)"].each do |wrong|
      assert_equal "freeze needs a block, and its options need their names, like " \
                   "freeze(seed: 30) { play choose(:c4, :e4) }", error_from(wrong)[:error], wrong
    end
  end
end
