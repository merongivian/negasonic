# frozen_string_literal: true

require "test_helper"
require "json"
require "open3"
require "tempfile"
require_relative "played"

# The other tests run in Ruby, and the page in mruby. This checks that both give the same, for every song in the other
# tests and for the lines in ruby_lines.txt. It needs browser/ruby.mjs, so it isn't one of them: bundle exec rake mruby
class SameAsRuby < Minitest::Test
  ROOT = File.expand_path("../..", __dir__)

  # The songs where mruby differs, and we accept it.
  DIFFERENT = JSON.parse(File.read("#{__dir__}/different.json")).values.flatten

  def test_the_songs
    lines = (recorded_songs - DIFFERENT).map { |song| "Played.by(#{song.inspect})" }

    assert_operator lines.size, :>, 2000
    assert_same_as_ruby lines
  end

  def test_ruby
    lines = File.readlines("#{__dir__}/ruby_lines.txt", chomp: true).grep_v(/\A(#|\z)/)

    assert_same_as_ruby(lines.map { |line| "(#{line}).inspect" })
  end

  private

  def assert_same_as_ruby(lines)
    mruby = Thread.new { in_mruby(lines) }
    wrong = lines.zip(in_ruby(lines), mruby.value).reject { |_, ruby, mruby| ruby == mruby }
    shown = wrong.first(20).map { |line, *given| [line, *given.map { |one| one[0, 300] }].join("\n  ") }

    assert_empty shown, "#{wrong.size} give something else in mruby"
  end

  def in_ruby(lines)
    lines.map do |line|
      Object.new.instance_eval(line).to_s
    rescue StandardError => e
      e.inspect
    end
  end

  def in_mruby(lines)
    Tempfile.create do |file|
      file.write(JSON.generate([File.read("#{__dir__}/played.rb"), *lines]))
      file.close
      JSON.parse(run!("node", "#{__dir__}/run.mjs", file.path)).drop(1)
    end
  end

  def recorded_songs
    Tempfile.create do |file|
      run!({ "RECORDED_SONGS" => file.path }, RbConfig.ruby, "-Ilib", "-Itest", "-e",
           'Dir["./test/{mruby/recorder,*_test,{code,dsl,editor}/*_test}.rb"].each { |path| require path }')
      JSON.parse(File.read(file.path))
    end
  end

  def run!(*command)
    out, errors, status = Open3.capture3(*command, chdir: ROOT)
    assert status.success?, out.lines.last(15).join + errors.lines.last(15).join
    out
  end
end
