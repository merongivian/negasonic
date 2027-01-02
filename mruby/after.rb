# Without Ruby's syntax tree: no highlighting, sliders, or mistakes that only show in the text.
module Negasonic
  module Code
    module Nodes
    end

    class SongText
      Call = Data.define(:line, :name, :id, :argument)
      Listed = Data.define(:places)
      BLOCKS = %i[synth fx cycle freeze].freeze

      def self.calls(method, locations)
        call, *around = all_calls(method, locations)
        [call, *around.reject { |outer| BLOCKS.include?(outer.name) }].compact
      end

      def self.all_calls(method, locations)
        made = []
        locations.each_with_index do |location, number|
          next unless location.path == "song"

          name = number.zero? ? method : locations[number - 1].base_label.to_sym
          made << Call.new(location.lineno, name, nil, nil)
        end
        made
      end

      def initialize(code)
        @code = code
      end

      def ranges(_calls) = {}
      def check_lost_changes = nil
      def sliders = []
      def with_written_notes = @code
    end

    class SongReader
      def watch = yield
    end
  end
end
