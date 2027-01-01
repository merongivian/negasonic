# frozen_string_literal: true

module Negasonic
  module DSL
    # What gives back a list from a single note too: notes.map { |note| note.repeat(2) }
    module OneNote
      def repeat(...) = [self].repeat(...)
      def rhythm(...) = [self].rhythm(...)

      [Share, Code::WrittenNote].each { |note| note.include(self) }
    end
  end
end
