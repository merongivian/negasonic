# frozen_string_literal: true

require "test_helper"
require "open3"

# The browser side: the audio code, the generated catalog, and the files and Ruby version it
# needs.
class BrowserTest < Minitest::Test
  ROOT = File.expand_path("../..", __dir__)

  def node(*)
    out, status = Open3.capture2e("node", *, chdir: ROOT)
    assert status.success?, out.lines.last(15).join
    out
  end

  # If this fails after a SunVox upgrade, run: node browser/tools/generate_catalog.cjs
  def test_the_catalog_matches_sunvox
    catalog = File.read("#{ROOT}/lib/negasonic/sunvox/catalog.rb")
    assert_equal catalog, node("browser/tools/generate_catalog.cjs", "--print")
    assert_includes catalog, "SunVox 2.1.4"
  end

  def test_the_audio_code = node("--test", "test/browser/audio_test.mjs")

  def test_the_suggestions = node("--test", "test/browser/suggestions_test.mjs")
  def test_the_blocks = node("--test", "test/browser/blocks_test.mjs")
  def test_the_punchcard = node("--test", "test/browser/punchcard_test.mjs")

  # They are in text that JavaScript gives to Ruby, so nothing else would notice a wrong name.
  def test_every_ruby_class_that_the_page_uses_exists
    code = %w[browser/main.js mruby/page.rb].map { |file| File.read("#{ROOT}/#{file}") }.join
    names = code.scan(/\bNegasonic(?:::[A-Z]\w*)+/).uniq

    assert_equal 3, names.size
    names.each { |name| assert_kind_of Class, Object.const_get(name) }
  end

  def test_every_file_the_page_loads_exists
    files = File.read("#{ROOT}/lib/negasonic.rb").scan(/^require_relative "(.+)"/).flatten.map do |f|
      "lib/#{f}.rb"
    end
    files += %w[audio.js blocks.js punchcard.js sliders.js suggestions.js example.rb].map { |f| "browser/#{f}" }
    (files + %w[ext/js/sunvox.js ext/js/sunvox.wasm]).each do |f|
      assert_path_exists "#{ROOT}/#{f}"
    end
  end
end
