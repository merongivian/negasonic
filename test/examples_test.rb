# frozen_string_literal: true

require "test_helper"
require "uri"

# The songs in examples/, and the README's links that open them in the browser.
class ExamplesTest < Minitest::Test
  include SongHelpers

  ROOT = File.expand_path("..", __dir__)
  SONGS = Dir["#{ROOT}/examples/*.rb"].to_h { |path| [File.basename(path, ".rb"), File.read(path)] }
  EVERY_FEATURE = SONGS.fetch("every_feature")

  def test_every_example_works = SONGS.each_value { |song| run!(song) }

  # If this fails after changing an example, run: bundle exec rake example_links
  def test_the_readme_links_open_the_examples
    links = File.read("#{ROOT}/README.md").scan(%r{browser/#code=([^)\s]+)\)}).flatten

    assert_equal SONGS.values.sort, links.map { |code| URI.decode_uri_component(code) }.sort
  end

  def test_every_feature_uses_every_synth_and_effect
    used = run!(EVERY_FEATURE)[:messages].flat_map { |message| message[:devices].map { |device| device[:type] } }
    available = (Negasonic::SYNTHS.values + Negasonic::EFFECTS.values).map(&:type)

    assert_equal available.uniq.sort, used.uniq.sort
  end

  def test_every_feature_uses_every_drum
    assert_empty Negasonic::DrumSynth::DRUMS.keys - EVERY_FEATURE.scan(/:(\w+)/).flatten.map(&:to_sym)
  end

  def test_every_feature_uses_every_cycle_option
    assert_empty Negasonic::DSL::CycleOptions.members - EVERY_FEATURE.scan(/(\w+):/).flatten.map(&:to_sym)
  end
end
