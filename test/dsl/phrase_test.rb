# frozen_string_literal: true

require "test_helper"

# Plays with a name, to play and to change together: riff = phrase { play :c4, :e4 }
class PhraseTest < Minitest::Test
  include SongHelpers

  RIFF = "riff = phrase do\nplay :c4, :e4\nplay :g4\nplay :b4, :d5\nend\n"

  def assert_same_notes(written, code, cycles: 4, phrase: RIFF)
    assert_equal notes(written, cycles: cycles), notes(phrase + code, cycles: cycles), code
  end

  def test_it_makes_no_sound_by_itself
    assert_equal notes("play :a4"), notes("#{RIFF}play :a4")
  end

  def test_playing_it_is_like_writing_its_plays_there
    plays = "play :c4, :e4\nplay :g4\nplay :b4, :d5"

    assert_same_notes plays, "play riff"
    assert_same_notes "play :a4\n#{plays}\nplay :f4", "play :a4\nplay riff\nplay :f4"
    assert_same_notes "cycle { expand(2) { #{plays} } }", "cycle { expand(2) { play riff } }"
    assert_same_notes "every(cycle: 2) { #{plays} }", "every(cycle: 2) { play riff }"
    assert_same_notes "play :g4\n#{plays}\n#{plays}", "play :g4\nplay riff\nplay riff"
  end

  def test_its_plays_are_what_changes
    reversed = "play :b4, :d5\nplay :g4\nplay :c4, :e4"

    assert_same_notes "play :a4\n#{reversed}", "play :a4\nplay(riff).reverse"
    assert_same_notes "play :a4\n#{reversed}", "play :a4\nplay(riff) { it.reverse }"
    assert_same_notes "play :a4\n#{reversed}",
                      "play :a4\nplay riff do |plays|\nfirst, *others = plays\n[*others.reverse, first]\nend"
  end

  def test_they_keep_the_time_of_the_phrase
    assert_same_notes "play [[:c4, :e4], :g4, [:b4, :d5]] * 2, sustain: 0.5", "play(riff) { it * 2 }"
    assert_equal [0.75, 49], notes("#{RIFF}play riff do\nit.first(1)\nend\nplay :c5").last
  end

  def test_a_change_in_each_line
    lines = "every(cycle: 2) { it.reverse }\npeek(at: 1, of: 3) { it + 12 }"
    wanted = notes("play :b5, :d6\nplay :g4\nplay :c4, :e4") + notes("play :c5, :e5\nplay :g4\nplay :b4, :d5")
             .map { |at, note| [at + 1, note] }

    assert_equal wanted, notes("#{RIFF}play riff do\n#{lines}\nend", cycles: 2)
  end

  def test_maybe_and_map_go_play_by_play
    assert_same_notes "play :c5, :e5\nplay :g5\nplay :b5, :d6", "play(riff).maybe(chance: 1) { it + 12 }"
    assert_same_notes "play :e4, :c4\nplay :g4\nplay :d5, :b4", "play(riff) { |plays| plays.map { |one| one.reverse } }"
    assert_same_notes "play :e4\nplay :g4\nplay :d5", "play(riff).map { it.reverse.take(1) }"
  end

  def test_its_plays_do_their_own_changes_first
    phrase = "riff = phrase do\nplay(:c4, :e4).every(cycle: 2) { it.reverse }\nplay(:g4).every(cycle: 3).plus(1)\nend\n"
    plays = phrase.lines[1..2].join

    assert_same_notes plays, "play riff", cycles: 6, phrase: phrase
    assert_same_notes plays, "play(riff).map { it }", cycles: 6, phrase: phrase
    assert_same_notes plays.lines.reverse.join, "play(riff).reverse", cycles: 6, phrase: phrase
    assert_same_notes "plus(12) {\n#{plays}}", "play(riff).plus(12)", cycles: 6, phrase: phrase
  end

  def test_patterns_in_it_are_one_of_its_plays
    plays = "play :c4\nalternate do\nplay :e4, :f4\nplay(:g4).every(cycle: 2).plus(1)\nend\n"
    phrase = "riff = phrase do\n#{plays}end\n"

    assert_same_notes plays, "play riff", cycles: 8, phrase: phrase
    assert_same_notes "#{plays.lines.drop(1).join}play :c4", "play(riff).reverse", cycles: 8, phrase: phrase
  end

  def test_it_can_be_one_of_the_lines_of_a_pattern
    %w[alternate stack].each do |pattern|
      assert_same_notes "#{pattern} do\nplay :a4\nplay [:c4, :e4], :g4, [:b4, :d5]\nend",
                        "#{pattern} do\nplay :a4\nplay riff\nend"
    end
  end

  def test_changes_around_it_get_the_whole_phrase
    assert_same_notes "every(cycle: 2).plus(12) {\n#{RIFF.lines[1..3].join}}", "every(cycle: 2).plus(12) { play riff }"
    assert_same_notes "play([:c4, :e4], :g4, [:b4, :d5]).rhythm('x..x')", "rhythm('x..x') { play riff }"
  end

  def test_a_phrase_in_another
    both = "both = phrase do\nplay riff\nplay :a4\nend\n"

    assert_same_notes "#{RIFF.lines[1..3].join}play :a4", "#{both}play both"
    assert_same_notes "play :a4\n#{RIFF.lines[1..3].join}", "#{both}play(both).reverse"
  end

  def test_it_takes_what_is_around_its_play
    times = ->(code) { note_messages(code).map { |note| note.slice(:at, :off, :note) } }
    wanted = times.call("synth(:fm) { cycle(sustain: 1) { play :c4, :e4 } }")
    phrase = "riff = phrase { play :c4, :e4 }\n"

    ["synth(:fm) { cycle(sustain: 1) { play riff } }", "synth(:fm) { play riff, sustain: 1 }"].each do |code|
      assert_equal wanted, times.call(phrase + code), code
    end
  end

  def test_its_random_melody_is_the_same_each_time
    melody = "riff = phrase { play scale(:c4, :major, num_octaves: 2).shuffle }\n"
    first, second = notes("#{melody}cycle { play riff }\ncycle { play riff }").each_slice(15).to_a

    assert_equal first, second
    assert_equal(*Array.new(2) { notes("#{melody}freeze(seed: 3) { play riff }") })
  end

  def test_its_code_lights_up
    lit = lit_by_the_first_note("#{RIFF}play riff do\nevery(cycle: 1) { it.reverse }\nend")

    assert_includes lit, [3, ":b4"]
    assert_includes lit, [6, "every(cycle: 1)"]
    refute_includes lit, [1, ":c4"]
  end

  def lit_by_the_first_note(code)
    result = run!(code)
    note = engine.tick(result[:startsAt] - 0.4).find { |message| message[:do] == "note" }
    result[:places].values_at(*note[:written]).map { |(line, from), (_, to)| [line, code.lines[line][from...to]] }
  end

  MISTAKES = {
    "phrase" => "phrase needs plays in a block, such as riff = phrase { play :c4, :e4 }",
    "play phrase { 1 }" => "This phrase has no plays. They go in its block: phrase { play :c4, :e4 }",
    "riff = phrase { play :c4 }\nplay riff, :e4" => "A phrase goes alone in its play, such as play riff",
    "riff = phrase { play :c4 }\nplay [riff, :e4]" => "A phrase goes alone in its play, such as play riff",
    "riff = phrase { play :c4 }\nplay riff.reverse" =>
      "reverse goes after a play, and the play needs parentheses: play(:c4, :e4).reverse",
    "riff = phrase { play :c4, :e4 }\nplay(riff).map { it.map { 1 } }" =>
      "A note in this block can only go up or down, in semitones, such as it + 12"
  }.freeze

  def test_mistakes
    MISTAKES.each { |code, message| assert_equal message, error_from(code)[:error], code }
    ["synth(:fm) { play :c4 }", "cycle { play :c4 }"].each do |line|
      assert_match(/or a phrase, .* synth\(:fm\) { play riff }/, error_from("play phrase { #{line} }")[:error])
    end
  end

  # More could stop Ruby in the browser for good.
  def test_up_to_6_inside_each_other
    nested = ->(count) { (1..count).reduce("play :c4") { |inside, _| "play phrase { #{inside} }" } }

    assert_equal [[0, 37]], notes(nested.call(6))
    [nested.call(7), "riff = phrase { play riff }\nplay riff"].each do |code|
      assert_equal "Only 6 phrases can be inside each other, and a phrase can't play itself", error_from(code)[:error]
    end
  end

  def test_no_cycle_in_another
    message = "A cycle can't go inside another one, because they sound at the same time. Put it after the " \
              "other one's end"

    ["cycle { play :c4\ncycle { play :e4 } }", "cycle { every(cycle: 2) { cycle { play :e4 } } }"].each do |code|
      assert_equal message, error_from(code)[:error]
    end
    assert run!("synth(:fm) { cycle { play :c4 }\ncycle { play :e4 } }")[:ok]
  end
end
