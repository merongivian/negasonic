# frozen_string_literal: true

require "test_helper"

# Effects for the notes of a play: play(:c4, :e4).every(cycle: 4).fx(:reverb, wet: 80)
class FxAfterPlayTest < Minitest::Test
  include SongHelpers

  # Each note as its place in cycles, its number, and what it sounds through: its synth and then the effects.
  def played(code, cycles: 4)
    start, messages = play(code, cycles)
    @loaded = loaded_in(messages)
    notes_in(messages).map { |note| [((note[:at] - start) / CYCLE).round(4), note[:note], path(note[:id])] }
  end

  def play(code, cycles)
    @engine = nil
    start, messages = run!("bpm 120\n#{code}").values_at(:startsAt, :messages)
    [start, messages + (0...cycles).flat_map { |cycle| engine.tick(start + (cycle * CYCLE) - 0.4) }]
  end

  def loaded_in(messages) = messages.select { |message| message[:do] == "add" }.to_h { |one| [one[:id], one] }
  def notes_in(messages) = messages.select { |message| message[:do] == "note" }

  def path(number)
    device = @loaded.fetch(number)
    [device.slice(:type, :values), *(path(device[:to]) if device[:to])]
  end

  def assert_same(wanted, code) = assert_equal(played(wanted), played(code), code)

  def test_always
    wanted = "fx(:reverb, wet: 80) { play :c4, :e4 }"

    ["play(:c4, :e4).fx(:reverb, wet: 80)", "play(:c4, :e4) { fx :reverb, wet: 80 }",
     "play(:c4, :e4).fx(reverb: { wet: 80 })", "fx(:reverb, wet: 80) { play(:c4, :e4).plus(0) }"]
      .each { |code| assert_same wanted, code }
  end

  def test_only_some_of_the_times
    wet = played("fx(:reverb) { play :c4, :e4 }").select { |place,| place.to_i.even? }
    dry = played("play :c4, :e4").select { |place,| place.to_i.odd? }

    ["play(:c4, :e4).every(cycle: 2).fx(:reverb)", "play(:c4, :e4) { every(cycle: 2).fx(:reverb) }",
     "play(:c4, :e4).every(cycle: 2) { it.fx(:reverb) }", "every(cycle: 2).fx(:reverb) { play :c4, :e4 }"]
      .each { |code| assert_equal (wet + dry).sort_by(&:first), played(code), code }
  end

  def test_some_of_the_notes
    sizes = played("play(:c4, :e4).peek(at: 2, of: 2).fx(:reverb)", cycles: 1).map { |_, _, path| path.size }

    assert_equal [1, 2], sizes
  end

  # As they are written, like in synth's `fx:`, and before the ones around the play.
  def test_several_go_from_left_to_right
    wanted = "fx(:eq) { synth(:fm, fx: [:distortion, :reverb]) { play :c4 } }"

    ["fx(:eq) { synth(:fm) { play(:c4).fx(:distortion).fx(:reverb) } }",
     "fx(:eq) { synth(:fm) { play(:c4).fx(:distortion, :reverb) } }",
     "fx(:eq) { play(:c4).synth(:fm, fx: [:distortion]).fx(:reverb) }",
     "fx(:eq) { play(:c4).fx(:distortion).synth(:fm).fx(:reverb) }"].each { |code| assert_same wanted, code }
  end

  def test_drums_can_have_them
    assert_same "fx(:reverb) { synth(:drums) { play :kick, :snare } }",
                "synth(:drums) { play(:kick, :snare).fx(:reverb) }"
  end

  # How many synths and effects a song loads, also while it plays.
  def loaded(code, cycles: 4) = played(code, cycles: cycles).then { @loaded.size }

  def test_the_same_one_loads_once
    plays = (60..90).map { |note| "play(#{note}).every(cycle: 2).fx(:reverb, wet: 80)" }

    assert_equal 3, loaded(plays.join("\n"))
    assert_equal 5, loaded("#{plays.join("\n")}\nplay(:c4).fx(:reverb, wet: 20)")
  end

  def test_silences_load_nothing
    assert_equal 1, loaded("play(:c4, :r, :hold).peek(at: 2, of: 3).fx(:reverb)")
  end

  EFFECTS = %i[reverb distortion echo flanger vocal_filter filter vibrato delay eq compressor lfo pitch_shifter].freeze

  # And the plain synth, for when the change isn't there.
  def test_only_what_sounds_is_loaded
    lines = EFFECTS.each_with_index.map { |effect, at| "every(cycle: 12, at: #{at + 1}).fx(:#{effect})" }

    assert_equal 14, loaded("play :c4 do\n#{EFFECTS.map { |effect| "fx :#{effect}" }.join("\n")}\nend")
    assert_equal 25, loaded("play :c4 do\n#{lines.join("\n")}\nend", cycles: 12)
  end

  # How many are loaded after each message. They stay as long as there is room.
  def loaded_at_once(messages)
    messages.filter_map { |message| { "add" => 1, "release" => -1 }[message[:do]] }
            .each_with_object([0]) { |change, counts| counts << (counts.last + change) }
  end

  # Six sometimes make 64 mixes, and all of them come some day.
  def test_the_ones_not_used_for_long_make_room
    code = "play :c4 do\n#{EFFECTS.first(6).map { |effect| "sometimes(chance: 0.5).fx(:#{effect})" }.join("\n")}\nend"
    messages = play(code, 400).last

    assert_equal 64, loaded_at_once(messages).last
    assert_operator played(code, cycles: 400).map(&:last).uniq.size, :>, 60
  end

  # A song can play for hours.
  def test_the_ones_that_left_are_forgotten
    play("turn = 0\nplay(:c4) { it.fx(:echo, delay: (turn += 1) % 256, wet: turn / 256) }", 3000)
    GC.start

    assert_operator ObjectSpace.each_object(Negasonic::Studio::Device).count, :<, 2500
  end

  # Without its effect, an old one would make no sound.
  def test_an_effect_leaves_after_what_goes_into_it
    song = "turn = 0\nplay(:c4) { it.fx(:eq, :reverb).fx(:echo, wet: (turn += 1) % 256) }"
    inside = {}
    play(song, 100).last.each do |message|
      inside[message[:id]] = message[:to] if message[:do] == "add"
      next unless message[:do] == "release"

      inside.delete(message[:id])
      refute_includes inside.values, message[:id]
    end
  end

  TOO_MANY = "That's more than 64 synths and effects, and the sound could stop. " \
             "Plays can share them: fx(:reverb) { play :c4; play :e4 }"

  def test_too_many_blocks_do_not_start
    run!("play :c4")

    assert_equal TOO_MANY, error_from("70.times { fx(:reverb) { play :c4 } }")[:error]
    assert_equal 2, notes_in(engine.tick(2)).size
  end

  # Changes can make more, by chance or not. Then a note takes the synth of its kind with the effects most like its own.
  def test_too_many_changes_share
    plays = (1..40).map { |wet| "play(:c4).fx(:#{wet.odd? ? 'reverb' : 'echo'}, wet: #{wet})" }
    sounds = played(plays.join("\n")).map { |_, _, path| path.map { |device| device[:type] } }

    assert_equal [["Analog generator", "Reverb"], ["Analog generator", "Echo"]] * 80, sounds
    assert_operator loaded_at_once(play(plays.join("\n"), 4).last).max, :<=, 64
  end

  # The first notes take all the room, and there is no synth of the last one's kind.
  def test_every_note_sounds
    song = "play(*[:c4] * 40).maybe(chance: 1) { it.fx(:eq, echo: { wet: rand(256) }) }\n" \
           "fx(:reverb) { play(:c4).synth(:fm).fx(:delay) }"
    fm = played(song).map(&:last).select { |path| path.first[:type] == "FM" }

    assert_equal [%w[FM Reverb]], fm.map { |path| path.map { |device| device[:type] } }.uniq
  end

  # Before, some left in the message before the one that added them, so they stayed in SunVox.
  def test_only_what_is_loaded_leaves
    song = "play(*[:c4] * 64) { it.each_with_index.map { |note, i| note.synth(:fm, volume: i) } }\n" \
           "cycle { play(:c4, :r, :r, :r).every(cycle: 2).synth(:kicker) }"
    loaded = []
    play(song, 30).last.each do |message|
      loaded << message[:id] if message[:do] == "add"
      assert loaded.delete(message[:id]), "nothing to release" if message[:do] == "release"
    end

    assert_includes 64..66, loaded.size # the kicker needs one more while all the others sound
  end

  MISTAKES = {
    "play(:c4).fx(:ecko)" => /\Akey not found: :ecko/, "play(:c4).fx(:reverb, wett: 3)" => /wett/,
    "play(:c4).fx" => /\Afx needs the name of an effect, such as fx\(:reverb\)/,
    "fx(:reverb)" => /\Afx needs plays in a block, such as fx\(:reverb\) { play :c4 }/,
    "play(:c4).then { |notes| fx(:reverb) }" => /\Afx needs its notes before it, such as it\.fx\(:reverb\)/,
    "play(:c4).fx(:reverb) { play :e4 }" => /\AA play, a cycle or a synth can't go inside another play/,
    "play [:c4].fx(:reverb)" => /\Afx goes after a play, and the play needs parentheses/
  }.freeze

  def test_mistakes
    MISTAKES.each { |code, message| assert_match message, error_from(code)[:error], code }
  end
end
