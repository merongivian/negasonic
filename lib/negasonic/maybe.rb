# frozen_string_literal: true

module Negasonic
  # A note, or a list of them, that plays only some of the times: maybe(:hat, 0.8). The chance goes from 0 to 1.
  Maybe = Data.define(:note, :chance)
end
