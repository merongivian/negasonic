# frozen_string_literal: true

require "test_helper"

# What the page needs to draw the punchcards of cycles and synths: their notes, and when the bars start.
class PunchcardTest < Minitest::Test
  include SongHelpers

  def punchcard(code, now = 0.0) = run!("bpm 120\n#{code}", now)[:punchcard]

  def cards(code) = punchcard(code)[:cards]

  # What it draws in the first bars, each as [position, length, name, whether it plays], in bars.
  def boxes(code, bars: 1)
    @engine = nil
    names = cards(code).first[:notes].to_h { |note| note.values_at(:note, :name) }
    sent_boxes(play(bars)).select { |box| box[:at] < bars }
                          .map { |box| [box[:at], box[:length], names[box[:note]], box[:plays]] }
  end

  # Everything that the engine sends in the first bars.
  def play(bars) = (0...bars).flat_map { |bar| engine.tick((bar * CYCLE) + 0.3) }

  # Each bar comes more than once, always the same.
  def sent_boxes(messages) = messages.select { |message| message[:do] == "bar" }.uniq.flat_map { |bar| bar[:notes] }

  def drawn(notes, synth: :fm, **options)
    settings = { punchcard: true, **options }.map { |name, value| "#{name}: #{value}" }.join(", ")
    boxes("with_synth(:#{synth}) { cycle(#{settings}) { play #{notes} } }", bars: options.fetch(:expand, 1))
      .map { |box| box.first(3) }
  end

  def test_only_the_cycles_that_ask_for_it
    assert_empty cards("play 60; cycle { play 60 }; cycle(punchcard: false) { play 60 }")
    assert_equal 1, cards("cycle(punchcard: true) { play 60 }; cycle { play 60 }").size
  end

  def test_the_option_can_be_a_number_too
    assert_equal 1, cards("cycle(punchcard: 1) { play 60 }; cycle(punchcard: 0) { play 60 }").size
  end

  # Counting from 0, like the editor. The first line is the tempo.
  def test_the_line_that_the_cycle_ends_on
    song = "cycle(punchcard: true) { play 60 }\ncycle(punchcard: true) do\n  play 60\nend\n"

    assert_equal([1, 4], cards(song).map { |card| card[:line] })
  end

  def test_cycles_made_by_a_loop_end_on_the_same_line
    song = "[60, 64].each do |note|\n  cycle(punchcard: true) do\n    play note\n  end\nend"

    assert_equal([4, 4], cards(song).map { |card| card[:line] })
  end

  # Ruby doesn't say which of the two this is.
  def test_two_cycles_on_a_line_when_only_one_is_made
    assert_equal 1, cards("true ? cycle(punchcard: true) { play 60 } : cycle { play 64 }").first[:line]
  end

  def test_the_notes_with_their_real_length
    assert_equal [[0, 0.25, "kick"], [0.5, 0.125, "hat"]], drawn("[:kick], [:hat, :rest]", synth: :drums)
    assert_equal [[0, 1.5, "c4"], [1.5, 0.5, "e4"]], drawn(":c4, :h, :h, :e4", expand: 2, sustain: 1)
  end

  def test_the_names_of_the_notes
    %i[analog fm fmx generator kicker spectra_voice].each do |synth|
      assert_equal %w[c4 cs3 a4], drawn(":c4, 49, 69", synth: synth).map(&:last), synth
    end
    assert_equal ["30"], drawn("30", synth: :drums).map(&:last)
  end

  def test_notes_that_do_not_play
    assert_equal [[0.0, 0.25, "c4", true], [0.5, 0.25, "e4", false]],
                 boxes("cycle(:punchcard) { play 60, maybe(64, chance: 0) }")
    assert_equal [true, false, false, true],
                 boxes("cycle(:punchcard, every: 3) { play 60 }", bars: 4).map(&:last)
    assert_equal [true, false, false, true],
                 boxes("every(cycle: 3) { cycle(:punchcard) { play 60 } }", bars: 4).map(&:last)
  end

  def test_notes_at_the_same_time
    assert_equal [[0, 0.25, "c4", true], [0, 0.25, "e4", true], [0.5, 0.25, "g4", true]],
                 boxes("cycle(:punchcard) { play stack(60, 64), 67 }")
  end

  def test_cycles_with_decimals
    assert_equal [[0, true], [0.75, true], [1.5, true], [2.25, true]], turns("expand: 1.5", "60, 64", 3)
    assert_equal [[0, true], [1, false], [2.5, true], [3.5, false]], turns("every: 2.5", "60", 5)
  end

  def turns(option, notes, bars)
    boxes("cycle(:punchcard, #{option}) { play #{notes} }", bars: bars).map { |box| box.values_at(0, 3) }
  end

  # It shows a bar back and a bar ahead.
  def test_each_bar_is_sent_with_the_ones_beside_it
    start = run!("bpm 120\ncycle(:punchcard) { play 60 }")[:startsAt]
    sent = [0, 1].map { |bar| engine.tick(start + (bar * CYCLE) - 0.4).filter_map { |message| message[:bar] } }

    assert_equal [[0, 1], [0, 1, 2]], sent
  end

  # What a bar says about the next one is what then happens.
  def test_the_dice_are_known_a_bar_ahead
    run!("bpm 120\ncycle(:maybe, :punchcard) { 16.times { play choose(60, 64) } }")
    messages = play(10)
    boxes = sent_boxes(messages)

    assert_equal boxes.uniq { |box| box[:at] }, boxes
    playing = boxes.select { |box| box[:plays] && box[:at] < 10 }
    assert_equal(played(messages), playing.map { |box| box.values_at(:at, :note) })
  end

  # The notes that play, as [bar, number].
  def played(messages)
    notes = messages.select { |message| message[:do] == "note" }
    notes.map { |note| [((note[:at] - 0.3) / CYCLE).round(4), note[:note]] }
  end

  def test_only_punchcards_need_the_bars
    run!("cycle { play maybe(60, chance: 0) }")

    assert_empty engine.tick(0.3)
  end

  def test_every_turn_of_alternate
    turns = boxes("cycle(:punchcard) { play alternate(:c4, :e4), alternate(:g4, :rest, :b4) }", bars: 6)

    assert_equal([%w[c4 g4], %w[e4], %w[c4 b4], %w[e4 g4], %w[c4], %w[e4 b4]],
                 turns.group_by { |at, *| at.floor }.values.map { |bar| bar.map { |box| box[2] } })
  end

  # The page needs it to know if the names fit.
  def test_the_length_of_steps
    card = cards("cycle(:punchcard) { play steps(:c4, :e4, :g4, per_cycle: 8) }").first

    assert_equal([["c4", 0.0625], ["e4", 0.0625], ["g4", 0.0625]],
                 card[:notes].map { |note| note.values_at(:name, :length) }.uniq)
  end

  def test_a_row_for_every_note_that_could_play
    card = cards("cycle(:punchcard) { play choose(:c4, [:e4, alternate(:g4, :b4)]), maybe(:d4), :rest }").first

    assert_equal(%w[c4 e4 g4 b4 d4], card[:notes].map { |note| note[:name] })
  end

  def test_a_cycle_of_rests_has_no_card = assert_empty(cards("cycle(punchcard: true) { play :r }"))

  # What plays can be found in its card.
  def test_a_note_and_its_box_have_the_same_track_and_number
    run!("play 60; with_synth(:drums) { cycle(punchcard: true) { play :snare } }")
    messages = engine.tick(0.3)
    note = messages.select { |message| message[:do] == "note" }.last

    assert_equal note.values_at(:track, :note), sent_boxes(messages).first.values_at(:track, :note)
  end

  def test_one_card_for_all_the_cycles_of_a_synth
    code = "with_synth(:drums, :punchcard) { play :kick; cycle { play :rest, :hat }; cycle(every: 2) { play :snare } }"

    assert_equal 1, cards(code).size
    assert_equal [[0.0, "kick", true], [0.5, "hat", true], [0.0, "snare", true],
                  [1.0, "kick", true], [1.5, "hat", true], [1.0, "snare", false]],
                 boxes(code, bars: 2).map { |at, _, name, plays| [at, name, plays] }.uniq
  end

  def test_the_card_of_a_synth_is_under_its_end
    assert_equal 3, cards("with_synth(:fm, punchcard: true, volume: 50) do\n  play 60\nend").first[:line]
    assert_empty cards("with_synth(:fm, punchcard: false) { play 60 }")
  end

  def test_a_cycle_in_it_can_have_its_own_too
    both = cards("with_synth(:fm, :punchcard) do\n  cycle(:punchcard) { play 60 }\n  play 64\nend")

    assert_equal([[4, 2], [2, 1]], both.map { |card| [card[:line], card[:notes].size] })
  end

  # Their notes have other numbers in SunVox.
  def test_a_synth_inside_another_is_not_in_its_card
    outer = cards("with_synth(:fm, :punchcard) { play 60; with_synth(:drums) { play :kick } }").first

    assert_equal(["c4"], outer[:notes].map { |note| note[:name] })
  end

  def test_the_first_bar_and_its_length
    assert_equal [0.3, 2.0], punchcard("play 60").values_at(:start, :bar)
  end

  def test_a_change_keeps_counting_the_same_bars
    start = punchcard("play 60")[:start]
    (0..60).each { |i| engine.tick(i * 0.1) }

    assert_in_delta start, punchcard("play 64", 6.0)[:start]
  end
end
