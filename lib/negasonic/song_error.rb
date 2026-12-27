# frozen_string_literal: true

module Negasonic
  # A mistake in a song, explained so that a musician can fix it. The editor shows its message.
  class SongError < StandardError
    # Ruby adds the class name to an error's details. A musician doesn't need it.
    def detailed_message(**) = message
  end
end
