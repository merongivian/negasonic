# frozen_string_literal: true

module Negasonic
  module DSL
    # A note in the list that the block of a play gets, with the size of its part of the time. Moving it to another
    # place in the list keeps its size, and the ones that fill the time of others take a bigger or smaller part.
    class Share
      ONLY_UP_OR_DOWN = "A note in this block can only go up or down, in semitones, such as it + 12"
      private_constant :ONLY_UP_OR_DOWN

      attr_reader :note, :size

      # The notes of a play, with the same size for all. If it has only a list, such as a scale, they are the list's.
      def self.each_of(notes) = (notes in [Array => list]) ? each_of(list) : notes.map { |note| new(note, 1) }

      def self.sum(shares) = shares.sum(&:size)

      # What a song's block makes of the shares, in the same time that they had.
      def self.changed(shares, block)
        made = made_by(block, shares)
        unless made.is_a?(Array) && made.all?(Share)
          raise SongError, "This block must give back a list of its notes, such as { |notes| notes.reverse }"
        end
        raise SongError, "This block leaves no notes. For silence, use :rest" if made.empty?

        fill(made, sum(shares))
      end

      def self.made_by(block, shares)
        block.call(shares)
      rescue NoMethodError => e
        e.receiver.is_a?(Share) ? raise(SongError, ONLY_UP_OR_DOWN) : raise
      rescue TypeError => e
        raise unless e.message.end_with?("into Array")

        raise SongError, "This is the whole list. To move each of its notes: { |notes| notes.map { it + 12 } }"
      end
      private_class_method :made_by

      # The same notes, or all the lists that they can be, with one more of the song's calls behind them.
      def self.called_by(call, notes)
        Changed.each_list(notes) { |shares| shares.map { |share| share.change { |step| step.called_by(call) } } }
      end

      # Cuts them into `count` lists that last the same.
      def self.cut(shares, count)
        part = Rational(sum(shares), count)
        start = 0
        lists = shares.group_by { |share| start.div(part).tap { start += share.size } }.values
        return lists if lists.size == count && lists.all? { |list| sum(list) == part }

        raise SongError, "These #{shares.size} notes can't be cut into #{count} equal parts, as of: #{count} asks"
      end

      # The next `count` of them in each cycle, in the time of all. It ends where it would start again.
      def self.steps(shares, count)
        cycles = shares.size / shares.size.gcd(count)
        shares.cycle.each_slice(count).first(cycles).map { |list| fill(list, sum(shares)) }
      end

      def self.fill(shares, time) = shares.map { |share| share.resize(Rational(time, sum(shares))) }

      def initialize(note, size)
        @note = note
        @size = size
      end

      def resize(times) = Share.new(note, size * times)

      # The same note, some semitones higher or lower. In a list or a pattern, all its notes are.
      def +(other)
        raise SongError, ONLY_UP_OR_DOWN unless other.is_a?(Numeric)

        change { |step| step.transpose(other) }
      end

      def -(other) = self + (other.is_a?(Numeric) ? -other : other)

      # The same share, with each of its notes changed. A list or a pattern can have many.
      def change(&) = Share.new(change_in(note, &), size)

      # What to play in a turn. See Alternate.
      def pick(turn) = Share.new(Alternate.pick(note, turn), size)

      # The song's calls behind all its notes.
      def calls = [note].flatten.flat_map(&:calls)

      private

      def change_in(notes, &)
        notes.is_a?(Step) ? yield(notes) : notes.map { |one| change_in(one, &) }
      end
    end
  end
end
