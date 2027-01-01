# frozen_string_literal: true

require "test_helper"
require "open3"

# In the browser, Ruby stops for good if functions call each other about 35 levels deep, and each dot is a level of the
# code. Here a Fiber has little room too, but enough for Linux, where Ruby's own levels take more.
class LongSongsTest < Minitest::Test
  ROOM = { "RUBY_FIBER_MACHINE_STACK_SIZE" => "524288" }.freeze
  DOTS = { "plus(0)" => 300, "every(cycle: 2).plus(0)" => 100, "every(cycle: 2) { it.reverse }" => 100 }.freeze

  def error_with_little_room(song)
    code = "Fiber.new { print Negasonic::Engine.new.run(STDIN.read) { 0.0 }[:error] }.resume"
    Open3.capture2(ROOM, "ruby", "-Ilib", "-rnegasonic", "-e", code, stdin_data: song).first
  end

  def test_many_dots
    DOTS.each { |dot, times| assert_empty error_with_little_room("play(:c4, :e4)#{".#{dot}" * times}"), dot }
  end

  def test_many_sums = assert_empty(error_with_little_room("play 60#{' + 0' * 300}"))
end
