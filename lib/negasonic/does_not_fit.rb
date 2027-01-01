# frozen_string_literal: true

module Negasonic
  # The notes that a change got don't work for it, such as too high ones. With others, it could work.
  class DoesNotFit < SongError
  end
end
