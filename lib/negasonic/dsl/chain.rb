# frozen_string_literal: true

module Negasonic
  module DSL
    # A pattern without its block, in the block of a play. The next one after a dot goes inside it:
    # every(cycle: 4).peek(at: 3, of: 3) { it.reverse } is every(cycle: 4) { peek(at: 3, of: 3) { it.reverse } }
    class Chain
      # `give_block` gives the patterns so far the block that they need.
      def initialize(song, &give_block)
        @song = song
        @give_block = give_block
      end

      %i[every sometimes peek steps].each do |name|
        define_method(name) do |*notes, **options, &song_block|
          longer = Chain.new(@song) do |block|
            @give_block.call(proc { @song.public_send(name, *notes, **options, &block) })
          end
          song_block ? longer.finish(song_block) : longer
        end
      end

      def finish(song_block) = @give_block.call(song_block)
    end
  end
end
