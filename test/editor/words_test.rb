# frozen_string_literal: true

require "test_helper"

# The words that the editor suggests.
class WordsTest < Minitest::Test
  include SongHelpers

  WORDS = Negasonic::Editor::Words.new.to_h

  # What a song can call, but only the engine uses.
  INTERNAL = %i[apply calls cards change_effects change_plays change_synth cycle_length cycles devices_at finish
                punchcards].freeze
  SHORT = %i[alt].freeze # they work, but only the long names are suggested

  def options(list, name) = WORDS[list][name].to_h { |option| [option[:name], option[:about]] }

  def test_every_method_of_a_song
    callable = Negasonic::DSL::Song.public_instance_methods - Object.instance_methods - INTERNAL - SHORT

    assert_equal [*callable, :freeze].sort, # every object has a freeze, but a song's is another
                 WORDS[:methods].map { |method| method[:name] }.sort
  end

  def test_the_names_of_synths_and_effects
    assert_equal %i[analog drums fm fmx generator kicker spectra_voice], WORDS[:synths].sort
    assert_equal Negasonic::Sunvox::EFFECTS.keys, WORDS[:effects]
  end

  def test_the_options_of_an_effect
    assert_equal "0 to 256, normally 40", options(:effect_options, :reverb)[:wet]
    assert_equal Negasonic::Sunvox::EFFECTS[:reverb].controls.keys, options(:effect_options, :reverb).keys
  end

  def test_what_is_on_or_off_says_so
    assert_equal "true or false, normally false", options(:effect_options, :reverb)[:freeze]
    assert_equal [true, false], values(:effect_options, :reverb, :freeze)
  end

  def test_the_names_of_the_values
    assert_equal "normally :triangle", options(:synth_options, :generator)[:waveform]
    assert_equal %i[triangle square sin], values(:synth_options, :kicker, :waveform)
    assert_nil values(:effect_options, :reverb, :wet)
  end

  def values(list, name, option) = WORDS[list][name].find { |one| one[:name] == option }[:values]

  # synth has a volume of its own, in place of SunVox's.
  def test_the_options_of_a_synth
    assert_equal [:volume, "percent, 0 to 400, normally 100"], options(:synth_options, :analog).first
    assert_equal [*Negasonic::Sunvox::SYNTHS[:analog].controls.keys, :fx, :punchcard].sort,
                 options(:synth_options, :analog).keys.sort
    assert_equal options(:synth_options, :analog), options(:synth_options, :analog_generator)
  end

  def test_the_options_of_a_cycle
    assert_equal([*Negasonic::DSL::CycleOptions.members, :attack, :release],
                 WORDS[:cycle_options].map { |option| option[:name] })
  end

  def test_the_options_of_a_play
    assert_equal(%i[sustain attack release scale], WORDS[:play_options].map { |option| option[:name] })
    %i[sustain attack release].each { |name| run!("synth(:fm) { play 60, #{name}: 1 }") }
    run!("play 1, scale: [:c4, :major]")
  end

  def test_scales_and_chords_work_in_a_song
    WORDS[:scales].each { |name| refute_empty Negasonic::NotesGeneration.scale(:c, name) }
    WORDS[:chords].each { |name| refute_empty Negasonic::NotesGeneration.chord(:c, name) }
    assert_includes WORDS[:scales], :minor_pentatonic
    assert_includes WORDS[:chords], :minor
  end

  def test_the_usual_scales_and_chords_come_first
    assert_equal %i[major minor major_pentatonic minor_pentatonic], WORDS[:scales].first(4)
    assert_equal %i[major minor major7 minor7], WORDS[:chords].first(4)
    assert_equal WORDS[:scales].uniq, WORDS[:scales]
  end

  def test_the_options_of_scales_and_chords_change_the_notes
    { scale: ":c4, :major", chord: ":c4, :major", chord_degree: ":i, :c4, :major, 3" }.each do |call, values|
      WORDS[:note_options][call].each do |option|
        refute_equal played("#{call}(#{values})"), played("#{call}(#{values}, #{option[:name]}: 2)")
      end
    end
  end

  def test_the_steps_of_a_scale
    assert_equal %i[i ii iii iv v vi vii], WORDS[:degrees]
    lowest = WORDS[:degrees].map { |step| played("chord_degree(:#{step}, :c4, :major)").first }

    assert_equal [60, 62, 64, 65, 67, 69, 71], lowest
  end

  def played(code) = Object.new.extend(Negasonic::DSL::Scales).instance_eval(code).map(&:to_i)

  def test_drums_and_rests
    assert_equal %i[kick tom hat open_hat snare], WORDS[:drums]
    (WORDS[:drums] + WORDS[:rests]).each { |name| run!("synth(:drums) { play #{name.inspect} }") }
  end

  def test_every_note_works_on_every_other_synth
    notes = (WORDS[:notes] + WORDS[:rests]).map(&:inspect).join(", ")

    (WORDS[:synths] - [:drums]).each { |synth| run!("synth(:#{synth}) { play #{notes} }") }
  end

  def test_the_nearest_octave_comes_first
    assert_equal %i[c4 c3 c5 c2 c6 c1 c7 c8 cs4], WORDS[:notes].first(9)
  end

  def test_list_methods_work_on_scales_and_lists
    WORDS[:list_methods].each do |method|
      ["scale(:c, :major)", "[60, 64]"].each { |list| run!("play 60; #{list}.respond_to?(:#{method[:name]}) or raise") }
    end
  end
end
