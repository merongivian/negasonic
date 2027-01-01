# frozen_string_literal: true

require "test_helper"

# Another synth for the notes of a play: play(:c4, :e4).every(cycle: 4).synth(:kicker)
class SynthAfterPlayTest < Minitest::Test
  include SongHelpers

  # Each note as its place in cycles, the type of its synth and its number there.
  def played(code, cycles: 4)
    @engine = nil
    result = run!("bpm 120\n#{code}")
    ticks = (0...cycles).flat_map { |cycle| engine.tick(result[:startsAt] + (cycle * CYCLE) - 0.4) }
    notes_in(ticks, types_in(result[:messages] + ticks), result)
  end

  def notes_in(messages, types, result)
    notes = messages.select { |message| message[:do] == "note" }
    notes.map { |note| [place_of(note, result), types.fetch(note[:id]), note[:note]] }
  end

  def place_of(note, result) = ((note[:at] - result[:startsAt]) / CYCLE).round(4)

  def types_in(messages)
    messages.select { |message| message[:do] == "add" }.to_h { |message| message.values_at(:id, :type) }
  end

  def assert_same(wanted, code) = assert_equal(played(wanted), played(code), code)

  def test_always
    assert_same "synth(:fm) { play :c4, :e4 }", "play(:c4, :e4).synth(:fm)"
    assert_same "synth(:fm) { play :c4, :e4 }", "play(:c4, :e4) { synth :fm }"
    assert_same "synth(:fm) { play :c4, [:e4, :r] }",
                "synth(:kicker) { play(:c4, [:e4, :r]).synth(:generator).synth(:fm) }"
  end

  def test_only_some_of_the_times
    fm = played("synth(:fm) { play :c4, :e4 }")
    analog = played("play :c4, :e4")
    mixed = fm.select { |cycle,| cycle.to_i.even? } + analog.select { |cycle,| cycle.to_i.odd? }

    ["play(:c4, :e4).every(cycle: 2).synth(:fm)", "play(:c4, :e4) { every(cycle: 2).synth(:fm) }",
     "play(:c4, :e4).every(cycle: 2) { it.synth(:fm) }", "every(cycle: 2).synth(:fm) { play :c4, :e4 }"]
      .each { |code| assert_equal mixed.sort, played(code), code }
  end

  def test_some_of_the_notes
    first, second = played("play(:c4, :e4).peek(at: 2, of: 2).synth(:fm)", cycles: 1)

    assert_equal played("play :c4, :r", cycles: 1).first, first
    assert_equal played("synth(:fm) { play :r, :e4 }", cycles: 1).first, second
    assert_equal 2, played("play(:c4).maybe { it.synth(:fm) }", cycles: 20).map { |_, type,| type }.uniq.size
  end

  def test_other_changes_go_on
    assert_same "synth(:fm) { play :c5, :cs5 }", "play(:c4).plus(12).synth(:fm).then { [it.first, it.first + 1] }"
    assert_same "synth(:fm) { play :d4 }", "play(scale(:c4, :major).first(1)).synth(:fm).up(1)"
  end

  # The values of each synth that the song loads, without its number.
  def loaded(code)
    @engine = nil
    run!(code)[:messages].map { |message| message.slice(:type, :values) }
  end

  def test_its_settings_and_effects
    assert_includes loaded("play(:c4).synth(:fm, volume: 50, attack: 20, fx: [:reverb])"),
                    loaded("synth(:fm, volume: 50, attack: 20) { play :c4 }").first
    assert_includes loaded("play(:c4).synth(:fm, fx: [:reverb])"), loaded("fx(:reverb) { play :c4 }").first
    assert_includes loaded("play(:c4, attack: 30).synth(:fm)"), loaded("synth(:fm) { play :c4, attack: 30 }").first
  end

  def test_it_stays_inside_the_effects_around_it
    song = "m = nil\nfx(:reverb) { m = play(:c4) }\nm.every(cycle: 2).synth(:fm)"
    reverb, *synths = run!(song)[:messages]

    inside = synths.map { |synth| synth[:to] }

    assert_equal [reverb[:id]] * 2, inside
  end

  def test_the_same_one_loads_once
    assert_equal 2, loaded("play(:c4).every(cycle: 2).synth(:fm)\nplay(:e4).sometimes { it.synth(:fm) }").size
  end

  # A song has many combinations, and it isn't known which ones will come.
  def test_one_that_comes_late_is_loaded
    settings = (1..30).map { |number| "it.synth(:fm, volume: #{number})" }
    song = "play(:c4).every(cycle: 3, at: 2).every(cycle: 2) { choose(#{settings.join(', ')}) }"

    assert_equal 90, played(song, cycles: 90).size
  end

  MISTAKES = {
    "play(:c4).synth(:fmm)" => /fmm/, "play(:c4).synth(:fm, wett: 3)" => /wett/,
    "synth(:fm)" => /\Asynth needs plays in a block, such as synth\(:fm\) { play :c4 }/,
    "play(:c4).then { |notes| synth(:fm) }" => /\Asynth needs its notes before it, such as it\.synth\(:fm\)/,
    "play(:c4).synth(:fm) { play :e4 }" => /\AA play, a cycle or a synth can't go inside another play/,
    "play [:c4].synth(:fm)" => /\Asynth goes after a play, and the play needs parentheses/,
    "play :c4\n.synth(:fm)" => /\Asynth goes after a play, and the play needs parentheses/
  }.freeze

  def test_a_drum_cannot_change_to_another_synth
    message = "A drum can't change to another synth, because it's a sound and not a note"

    assert_equal message, error_from("synth(:drums) { play(:kick).synth(:fm) }")[:error]
  end

  # Also if the change comes late: then it must not stop the song that plays.
  def test_notes_cannot_change_to_drums
    message = "c4 can't change to the drums, because they have sounds and not notes. " \
              "Write them on their own: synth(:drums) { play :kick }"

    ["play(:c4).synth(:drums)", "play(:c4) { every(cycle: 4).synth(:drums) }",
     "play(:c4).every(cycle: 50, at: 37).synth(:drums)", "play(:c4).maybe(chance: 0.01) { it.synth(:drums) }",
     "every(cycle: 2).synth(:drums) { play :c4 }"].each { |code| assert_equal message, error_from(code)[:error], code }
  end

  def test_drums_can_change_their_settings
    assert_same "synth(:drums, volume: 50) { play :kick }", "synth(:drums) { play(:kick).synth(:drums, volume: 50) }"
  end

  def test_mistakes
    MISTAKES.each { |code, message| assert_match message, error_from(code)[:error], code }
  end
end
