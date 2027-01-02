# frozen_string_literal: true

module Negasonic
  module DSL
    # The place of a play in the lines of its block, where its notes go again with their changes. Those can come later,
    # in another scope, because a song can give a play a name.
    class PlayLine
      TOO_LATE = "The block of this play has ended. Its changes go in that block too"
      private_constant :TOO_LATE

      # The `line` of a play is the last one of `lines`. The block makes its Changed, from the line, its changes and
      # its scope.
      def initialize(line, lines, scope, &changed)
        @lines = lines
        @place = lines.size - 1
        @make = changed
        start(line, scope)
      end

      def change(change)
        @changes << change
        update
      end

      # Puts what the block makes of it in its place. The changes that come later, and those around it, are for that.
      def replace
        update
        around = [*@scope.changes]
        @scope.changes.clear
        start(put(yield(@lines[@place])), @scope.with(changes: around))
      end

      private

      def start(line, scope)
        @line = line
        @scope = scope.with(changes: [*scope.changes])
        @changes = []
        @changed = nil
        update if @scope.changes.any?
      end

      def update
        raise SongError, TOO_LATE if @lines.frozen?

        @changed ||= @make.call(@line, @changes, @scope).tap { |made| put(made) }
        @changed.forget
      end

      # A phrase keeps its time.
      def put(made) = @lines[@place] = @line.is_a?(Share) ? @line.with(note: made) : made
    end
  end
end
