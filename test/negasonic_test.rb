# frozen_string_literal: true

require "test_helper"
require "open3"

# Loads the whole library in a fresh Ruby, the way a user would.
class NegasonicTest < Minitest::Test
  ROOT = File.expand_path("..", __dir__)

  def in_fresh_ruby(code)
    out, status = Open3.capture2e(RbConfig.ruby, "-I", "#{ROOT}/lib", "-e",
                                  "before = private_methods + methods; require 'negasonic'; #{code}")
    assert status.success?, out.lines.first(3).join
    out.strip
  end

  def test_has_a_version = assert_match(/\d+\.\d+\.\d+/, in_fresh_ruby("puts Negasonic::VERSION"))

  # And the pieces it is made of, such as the steps of a cycle.
  def test_the_dsl_contains_only_what_songs_use
    assert_equal("[:Alternate, :AroundPlays, :Chain, :Change, :Changed, :ChangedPhrase, :Changes, :Choose, " \
                 ":Cycle, :CycleOptions, :Devices, :Dice, :EachPlay, :Effects, :Every, :EveryNotes, :Expand, " \
                 ":Joined, :Key, :Late, :Layout, :ListChanges, :Maybe, :OnRhythm, :OneNote, :Palindrome, :Patterns, " \
                 ":Peek, :Phrase, :PhrasePlay, :Phrases, :PlayLine, :Plays, :Positions, :Repeat, :Rhythm, :Scales, " \
                 ":Scope, :Seeds, :Selection, :Share, :Slider, :Song, :SongBlock, :Stack, :Step, :Transpose, " \
                 ":UnfinishedChange]",
                 in_fresh_ruby("p Negasonic::DSL.constants.sort"))
  end

  def test_code_contains_only_what_reads_a_song
    assert_equal("[:LostChanges, :Nodes, :Places, :SliderLimits, :Sliders, :SongReader, :SongText, :WrittenNote]",
                 in_fresh_ruby("p Negasonic::Code.constants.sort"))
  end

  def test_studio_contains_only_what_a_song_has_loaded
    assert_equal("[:Device, :Rack]", in_fresh_ruby("p Negasonic::Studio.constants.sort"))
  end

  def test_editor_contains_only_what_the_page_shows
    assert_equal("[:ListMethods, :MissingEnd, :Mistake, :NoteNames, :NoteOptions, :Punchcard, :Words]",
                 in_fresh_ruby("p Negasonic::Editor.constants.sort"))
  end

  def test_sunvox_contains_only_what_sunvox_offers
    assert_equal("[:Control, :DrumSynth, :EFFECTS, :SYNTHS, :Synth, :Unit]",
                 in_fresh_ruby("p Negasonic::Sunvox.constants.sort"))
  end

  def test_adds_no_methods_to_every_script
    assert_equal("[]", in_fresh_ruby("p (private_methods + methods - before) & %i[play cycle fx synth]"))
  end

  # Gems with C code don't work in the browser.
  def test_needs_no_gems
    assert_equal "[]", in_fresh_ruby("p $LOADED_FEATURES.grep(/ffi|async/)")
    refute_match(/add_(runtime_)?dependency/, File.read("#{ROOT}/negasonic.gemspec").gsub(/^\s*#.*/, ""))
  end
end
