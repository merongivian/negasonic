# frozen_string_literal: true

require "test_helper"

# The words that the editor suggests.
class WordsTest < Minitest::Test
  WORDS = Negasonic::Words.new.to_h

  # What a song can call, but only the engine uses.
  INTERNAL = %i[calls cycle_length cycles devices].freeze

  def options(list, name) = WORDS[list][name].to_h { |option| [option[:name], option[:about]] }

  def test_every_method_of_a_song
    assert_equal (Negasonic::DSL::Song.public_instance_methods - Object.instance_methods - INTERNAL).sort,
                 WORDS[:methods].map { |method| method[:name] }.sort
  end

  def test_the_names_of_synths_and_effects
    assert_equal %i[analog drums fm fmx generator kicker spectra_voice], WORDS[:synths].sort
    assert_equal Negasonic::EFFECTS.keys, WORDS[:effects]
  end

  def test_the_options_of_an_effect
    assert_equal "0 to 256, normally 40", options(:effect_options, :reverb)[:wet]
    assert_equal Negasonic::EFFECTS[:reverb].controls.keys, options(:effect_options, :reverb).keys
  end

  # with_synth has a volume of its own, in place of SunVox's.
  def test_the_options_of_a_synth
    assert_equal [:volume, "percent, 0 to 400, normally 100"], options(:synth_options, :analog).first
    assert_equal Negasonic::SYNTHS[:analog].controls.keys.sort, options(:synth_options, :analog).keys.sort
    assert_equal options(:synth_options, :analog), options(:synth_options, :analog_generator)
  end

  def test_the_options_of_a_cycle
    assert_equal(Negasonic::DSL::CycleOptions.members, WORDS[:cycle_options].map { |option| option[:name] })
  end

  def test_scales_and_chords_work_in_a_song
    WORDS[:scales].each { |name| refute_empty Negasonic::NotesGeneration.scale(:c, name) }
    WORDS[:chords].each { |name| refute_empty Negasonic::NotesGeneration.chord(:c, name) }
    assert_includes WORDS[:scales], :minor_pentatonic
    assert_includes WORDS[:chords], :minor
  end

  def test_drums_and_rests = assert_equal(%i[kick tom hat open_hat snare rest hold], WORDS[:notes])
end
