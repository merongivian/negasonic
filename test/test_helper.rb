# frozen_string_literal: true

$LOAD_PATH.unshift File.expand_path("../lib", __dir__)
require "minitest/autorun"
require "negasonic"

# Helpers for testing songs. Everything runs at 120 bpm, so a cycle lasts 2 seconds.
module SongHelpers
  CYCLE = 2.0

  def engine = @engine ||= Negasonic::Engine.new

  def run!(code, now = 0.0)
    engine.run(code) { now }.tap { |result| assert result[:ok], result[:error] }
  end

  def error_from(code)
    result = engine.run(code) { 0.0 }
    refute result[:ok], "expected an error"
    result
  end

  # A play with changes, one in each line: changed("60, 62", "every(cycle: 2) { it.reverse }")
  def changed(notes, changes) = "play(#{notes})\n#{changes.gsub(/^(?=\w)/, '.')}"

  # The notes played, as [position in cycles, SunVox note].
  def notes(code, cycles: 1)
    note_messages(code, cycles: cycles).map { |m| [((m[:at] - @start) / CYCLE).round(4), m[:note]] }
  end

  # Each song starts from the beginning, on an engine of its own.
  def note_messages(code, cycles: 1)
    @engine = nil
    @start = run!("bpm 120\n#{code}")[:startsAt]
    (0...cycles).flat_map { |c| engine.tick(@start + (c * CYCLE) - 0.4) }.select { |m| m[:do] == "note" }
  end

  def pitches(code) = notes(code).map(&:last)
end
