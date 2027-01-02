# frozen_string_literal: true

require "json"
require "test_helper"

# Writes down every song that the tests play, in the file that RECORDED_SONGS names.
module Recorder
  def self.songs = @songs ||= {}

  def run(code, **, &)
    Recorder.songs[code.dup] = true
    super
  end

  Negasonic::Engine.prepend(self)
  Minitest.after_run { File.write(ENV.fetch("RECORDED_SONGS"), JSON.generate(songs.keys)) }
end
