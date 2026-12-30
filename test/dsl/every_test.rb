# frozen_string_literal: true

require "test_helper"

# every, last and sometimes: notes that play all together, but only in some cycles.
# SunVox's numbers for the default synth's 60, 62, 64 and 67 are 37, 39, 41 and 44.
class EveryTest < Minitest::Test
  include SongHelpers

  def bars(code, count) = notes(code, cycles: count).map { |at, _| at.floor }.uniq

  def test_every_plays_in_the_first_of_each
    assert_equal [[0, 37], [0.5, 41], [0.75, 44], [1, 37], [2, 37], [3, 37], [3.5, 41], [3.75, 44]],
                 notes("play 60, every(64, 67, cycle: 3)", cycles: 4)
    assert_equal [0, 1, 2], bars("play every(60, cycle: 1)", 3)
  end

  def test_last_plays_at_the_end_of_each
    assert_equal [2, 3, 6, 7], bars("play last(60, cycles: 2, of: 4)", 8)
    assert_equal [3, 7], bars("play last(60, of: 4)", 8)
  end

  def test_sometimes_plays_all_its_notes_or_none
    played = notes("play sometimes(60, 64)", cycles: 200).group_by { |at, _| at.floor }.values

    assert_equal([[37, 41]], played.map { |bar| bar.map(&:last) }.uniq)
    assert_includes 50..150, played.size
    assert_equal([0, 5], [0, 1].map { |chance| notes("play sometimes(60, chance: #{chance})", cycles: 5).size })
  end

  def test_as_a_block_it_is_one_part_of_the_cycle
    assert_equal [[0, 37], [0.5, 41], [0.75, 44], [1, 37], [2, 37], [2.5, 41], [2.75, 44]],
                 notes("play 60\nevery cycle: 2 do\nplay 64\nplay 67\nend", cycles: 3)
    assert_equal [1, 3], bars("last(of: 2) { play 60 }", 4)
    assert_empty notes("sometimes(chance: 0) { play 60 }", cycles: 5)
  end

  def test_an_alternate_inside_moves_on_only_when_it_plays
    assert_equal [[0, 37], [2, 41], [4, 37]], notes("play every(alternate(60, 64), cycle: 2)", cycles: 6)
    assert_equal [[2, 37], [3, 41], [6, 44], [7, 37]],
                 notes("last(cycles: 2, of: 4) { alternate { play 60; play 64; play 67 } }", cycles: 8)
  end

  def test_one_inside_the_other
    assert_equal [0, 6, 12], bars("play every(every(60, cycle: 3), cycle: 2)", 13)
    assert_equal [0, 2, 4], bars("every(cycle: 2) { sometimes(chance: 1) { play 60 } }", 6)
    assert_equal [0, 1, 2, 4, 5], bars("play alternate(60, every(64, cycle: 2))", 6)
  end

  def test_around_a_cycle_it_is_like_the_option_every
    ["play alternate(60, 64), 67", "play 60; play 64, 67"].each do |inside|
      assert_equal notes("cycle(every: 3) { #{inside} }", cycles: 9),
                   notes("every(cycle: 3) { cycle { #{inside} } }", cycles: 9)
    end
    assert_equal [0, 4], bars("every(cycle: 2) { cycle(expand: 2) { play 60 } }", 8)
  end

  def test_around_several_things
    song = "every cycle: 2 do\nwith_synth(:fm) { play 60; cycle { play 64 } }\nplay 67\nend\ncycle { play 62 }"
    count = notes(song, cycles: 4).group_by { |at, _| at.floor }.transform_values(&:size)

    assert_equal({ 0 => 4, 1 => 1, 2 => 4, 3 => 1 }, count)
  end

  def test_blocks_around_a_cycle_count_one_inside_the_other
    assert_equal [0, 6, 12], bars("every(cycle: 2) { every(cycle: 3) { cycle { play 60 } } }", 13)
    assert_equal [1, 3], bars("last(of: 2) { cycle { play 60 } }", 4)
    assert_empty notes("sometimes(chance: 0) { cycle { play 60 } }", cycles: 5)
  end

  # A block with only cycles is not a part of the cycle around it.
  def test_a_block_with_only_cycles_takes_no_time
    assert_equal [[0, 37], [0.5, 41]], notes("play 60\nevery(cycle: 2) { cycle { play :rest } }\nplay 64")
  end

  def test_a_hold_counts_only_when_it_plays
    played = note_messages("cycle(sustain: 1) { play 60, every(:h, cycle: 2) }", cycles: 2)

    assert_equal([2.0, 1.0], played.map { |m| (m[:off] - m[:at]).round(4) })
  end

  def test_a_hold_with_a_chance_counts_only_when_it_plays
    ["sometimes(:h)", "maybe(:h)"].each do |hold|
      played = note_messages("cycle(sustain: 1) { play 60, #{hold} }", cycles: 50)

      assert_equal [1.0, 2.0], played.map { |m| (m[:off] - m[:at]).round(4) }.uniq.sort, hold
    end
  end

  # The cycles where the editor lights up something, even if it is a rest.
  def lit(code, what, count)
    @engine = nil
    start = run!("bpm 120\n#{code}")[:startsAt]
    messages = (0...count).flat_map { |cycle| engine.tick(start + (cycle * CYCLE) - 0.4) }
    messages.select { |message| message[:do] == what }.map { |message| ((message[:at] - start) / CYCLE).round(4) }
  end

  def test_its_rests_light_up_only_when_it_plays
    assert_equal [0, 2], lit("every(cycle: 2) { play :rest }", "rest", 4)
    assert_empty lit("play maybe([60, :rest], chance: 0)", "rest", 4)
  end

  def test_a_cycle_inside_lights_up_when_it_starts_over
    assert_equal [0, 3], lit("every(cycle: 3) { cycle { play 60 } }", "start", 6)
    assert_equal [1, 3], lit("last(of: 2) { cycle { play 60 } }", "start", 4)
    assert_equal [0, 1.5], lit("every(cycle: 3) { cycle(expand: 0.5) { play 60 } }", "start", 3)
    assert_empty lit("sometimes(chance: 0) { cycle { play 60 } }", "start", 3)
  end

  # If it only failed while playing, it would stop the song.
  def test_mistakes
    ["every(60, cycle: 0)", "every(60, cycle: 1.5)", "every(60, cycle: 'x')", "last(60, cycles: 9, of: 8)",
     "last(60, cycles: 0, of: 8)", "last(60, cycles: 1.5, of: 8)"].each do |wrong|
      assert_equal "every and last need whole numbers: every(cycle: 4), last(cycles: 2, of: 8)",
                   error_from("play #{wrong}")[:error], wrong
    end
  end

  def test_other_mistakes
    assert_match(/whole numbers/, error_from("every(cycle: 0) { with_synth(:fm) { play 60 } }")[:error])
    assert_equal "chance must be from 0 to 1", error_from("sometimes(chance: 2) { cycle { play 60 } }")[:error]
    assert_equal "every, last and sometimes need notes in brackets, or a block",
                 error_from("play every(cycle: 2)")[:error]
  end

  def test_a_cycle_still_cannot_go_inside_an_alternate
    ["alternate { every(cycle: 2) { cycle { play 60 } } }",
     "every(cycle: 2) { alternate { cycle { play 60 } } }"].each do |code|
      assert_match(/can't go inside a pattern/, error_from(code)[:error])
    end
  end
end
