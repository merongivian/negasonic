# frozen_string_literal: true

module Negasonic
  module DSL
    # Lets the notes of a play start some time later: play(:c4, :e4).late(0.125)
    # The time is a part of theirs. What passes the end comes back at the start.
    module Late
      WRONG = "late takes a part of the time, from 0 to 1, such as late(0.125)"
      private_constant :WRONG

      def late(time)
        raise SongError, ListChanges.needs_play(:late) unless Share.list?(self) && any?
        raise SongError, WRONG unless time.is_a?(Numeric) && time.between?(0, 1)

        notes = Late.join(self)
        Late.cut(notes, Share.sum(notes) * (1 - time.rationalize)).reverse.flatten(1)
      end

      # Each hold is more time for its note.
      def self.join(notes) = Joined.join(out_of_lists(notes))

      # A hold after a list, or at its start, is for a single note. So the notes of that list go on their own.
      # Without a block either, as in cut.
      def self.out_of_lists(notes, rest = [])
        notes = notes.dup
        rest = before(notes.pop, rest) until notes.empty?
        rest
      end

      def self.before(share, rest)
        return [share, *rest] unless share.note.is_a?(Array)

        inside = out_of_lists(notes_in(share), rest)
        inside.first.hold? || rest.first&.hold? ? inside : [share, *rest]
      end

      def self.notes_in(share)
        list = share.note
        Share.fill(Share.list?(list) ? list : list.map { |one| Share.new(one, 1, share.song) }, share.size)
      end

      # The notes before some time, and the ones after it. At most one of them is cut, and not in a block, because
      # lists inside lists could stop Ruby in the browser.
      def self.cut(notes, time)
        place = notes.index { |share| (time -= share.size).negative? }
        return [notes, []] unless place

        left = time + notes[place].size
        return [notes.first(place), notes.drop(place)] if left.zero?

        first, second = cut_one(notes[place], left)
        [[*notes.first(place), first], [second, *notes.drop(place + 1)]]
      end

      # A note stays whole in the first piece, and the second one is silent.
      def self.cut_one(share, time)
        halves = cut_in(share.note, share, time)
        halves.zip([time, share.size - time]).map { |note, size| share.with(note: note, size: size) }
      end

      def self.cut_in(note, share, time)
        case note
        when Step then [note.with(length: note.length * share.size / time), note.with(note: nil, calls: [])]
        when Array then cut(join(notes_in(share.with(note: note))), time)
        else [0, 1].map { |half| note.map { |one| cut_in(one, share, time)[half] } }
        end
      end

      private_class_method :out_of_lists, :before, :notes_in, :cut_one, :cut_in

      Array.include(self)
    end
  end
end
