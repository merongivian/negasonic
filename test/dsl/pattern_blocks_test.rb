# frozen_string_literal: true

require "test_helper"

# alternate, choose, stack, steps and maybe with a block, where each line is one of their notes.
# SunVox's numbers for the default synth's 60, 62, 64, 67 and 71 are 37, 39, 41, 44 and 48.
class PatternBlocksTest < Minitest::Test
  include SongHelpers

  # Both play the same bars. The dice fall in another order, so it compares all that come up in 400 cycles.
  def assert_same_song(short, blocks) = assert_equal(all_bars(short), all_bars(blocks))

  def all_bars(code)
    bars = notes(code, cycles: 400).group_by { |at, _| at.floor }
    bars.map { |bar, played| played.map { |at, note| [(at - bar).round(3), note] } }.uniq.sort
  end

  def test_each_line_is_a_turn
    assert_equal [[0, 37], [1, 41], [1.5, 44], [2, 37]], notes("alternate do\nplay 60\nplay 64, 67\nend", cycles: 3)
    assert_same_song "play alt(60, 64)", "alt { play 60; play 64 }"
  end

  def test_every_pattern_takes_a_block
    assert_same_song "play choose([60, 64], 67)", "choose { play 60, 64; play 67 }"
    assert_same_song "play stack(60, [64, 67])", "stack { play 60; play 64, 67 }"
    assert_same_song "play steps(60, 64, 67, of: 2)", "steps(of: 2) { play 60; play 64; play 67 }"
    assert_same_song "play maybe(60, [64, 67], chance: 0.4)", "maybe(chance: 0.4) { play 60; play 64, 67 }"
  end

  def test_it_takes_the_time_of_one_play
    assert_equal [[0, 37], [0.3333, 41], [0.6667, 44]], notes("play 60\nalternate { play 64; play 62 }\nplay 67")
    assert_equal [[0, 37], [0.5, 41]], notes("cycle { play 60; choose { play 64 } }")
  end

  LONG = <<~SONG
    play 60
    alternate do
      play 67
      play maybe(71, [67, 62], chance: 0.4)
      choose do
        play 67, 71, 62
        play :rest
      end
    end
  SONG

  def test_blocks_inside_blocks
    assert_same_song "play 60; play alternate(67, maybe(71, [67, 62], chance: 0.4), choose([67, 71, 62], :rest))", LONG
  end

  def test_a_line_can_have_its_own_options
    played = note_messages("alternate { play 60, sustain: 1; play 60 }", cycles: 2)

    assert_equal([2.0, 1.0], played.map { |m| (m[:off] - m[:at]).round(4) })
  end

  def test_loops_and_effects_inside
    assert_equal [[0, 37], [1, 41], [2, 44]], notes("alternate { [60, 64, 67].each { |note| play note } }", cycles: 3)
    assert_equal [[0, 37], [1, 41]], notes("alternate { fx(:reverb) { play 60 }; play 64 }", cycles: 2)
  end

  def test_a_hold_after_a_block
    played = note_messages("cycle(sustain: 1) { stack { play 60; play 64 }; play :h }")

    assert_equal([[37, 2.0], [41, 2.0]], played.map { |m| [m[:note], (m[:off] - m[:at]).round(4)] })
  end

  def test_a_mistake_in_a_block_keeps_the_next_song_right
    error_from("alternate { play :nope }")

    assert_equal [[0, 37]], notes("play 60")
  end

  def test_a_cycle_or_a_synth_inside
    %w[alternate choose stack steps maybe].product(["cycle", "synth(:fm)"]) do |pattern, inside|
      result = error_from("#{pattern} do\nplay 60\n#{inside} { play 60 }\nend")

      assert_equal "A cycle or synth can't go inside alternate, choose, stack, steps, maybe or a phrase, because it " \
                   "has a time of its own. Put it before or after them, or around the play of a phrase: " \
                   "synth(:fm) { play riff }. Or write its notes in one line, with a list for those that share a " \
                   "part: play :c4, [:e4, :g4]", result[:error]
      assert_equal 3, result[:line]
    end
  end

  def test_mistakes
    assert_equal "alternate needs at least one note", error_from("alternate { }")[:error]
    assert_equal "Give the notes in brackets or in a block, but not both", error_from("choose(60) { play 64 }")[:error]
    assert_equal "A pattern with a block goes on a line of its own, without play",
                 error_from("play 60, alternate { play 64 }")[:error]
  end
end
