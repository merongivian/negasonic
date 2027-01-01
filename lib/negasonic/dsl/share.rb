# frozen_string_literal: true

module Negasonic
  module DSL
    # A note in the list that the block of a play gets, with the size of its part of the time. Moving it to another
    # place in the list keeps its size, and the ones that fill the time of others take a bigger or smaller part.
    class Share
      ONLY_UP_OR_DOWN = "A note in this block can only go up or down, in semitones, such as it + 12"
      ONE_NOTE = "In the block of maybe, it is one note, such as maybe { it + 12 }. To change the whole list, " \
                 "use sometimes"
      private_constant :ONLY_UP_OR_DOWN, :ONE_NOTE

      attr_reader :note, :size

      # The notes of a play, with the same size for all. If it has only a list, such as a scale, they are the list's.
      def self.each_of(notes) = (notes in [Array => list]) ? each_of(list) : notes.map { |note| new(note, 1) }

      def self.sum(shares) = shares.sum(&:size)

      # What a song's block makes of the shares, in the same time that they had.
      def self.changed(shares, block)
        made = made_by(block, shares)
        unless list?(made)
          raise SongError, "This block must give back a list of its notes, such as { |notes| notes.reverse }"
        end

        check_any(made)
        fill(made, sum(shares))
      end

      def self.list?(made) = made.is_a?(Array) && made.all?(Share)

      # What an alternate, choose or stack gets, as lists.
      def self.lists_for(name, notes)
        lists = notes.map { |one| one.is_a?(Share) ? [one] : one }
        unless lists.any? && lists.all? { |list| list?(list) }
          raise SongError, "In the block of a play, #{name} takes its notes changed, " \
                           "such as #{name}(it.reverse, it + 12)"
        end
        lists.each { |list| check_any(list) }
      end

      def self.check_any(shares)
        raise SongError, "This block leaves no notes. For silence, use :rest" if shares.empty?
      end

      private_class_method def self.made_by(block, shares)
        block.call(shares)
      rescue NoMethodError => e
        e.receiver.is_a?(Share) ? raise(SongError, ONLY_UP_OR_DOWN) : raise
      end

      # The block of a maybe, which gets one note, as one that gets a list. It can give back one note or several.
      def self.one_by_one(block)
        return block if block.arity.zero?

        proc do |(note)|
          made = [block.call(note)].flatten(1)
          list?(made) ? made : raise(SongError, ONE_NOTE)
        rescue NoMethodError => e
          e.receiver.equal?(note) ? raise(SongError, ONE_NOTE) : raise
        end
      end

      # The same notes, with one more of the song's calls behind them.
      def self.called_by(call, shares) = shares.map { |share| share.change { |step| step.called_by(call) } }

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

      # Lists that play together, in the time of the first one. What starts and ends together in all of them is one note
      # of the new list, so that it can change again.
      def self.stack(lists)
        lists = lists.map { |list| fill(list, sum(lists.first)) }
        ends = lists.map { |list| ends_of(list) }.reduce(:&)
        lists.map { |list| pieces_of(list, ends) }.transpose.map do |together|
          new(Stack.new(together), sum(together.first))
        end
      end

      # Where a list can be cut, which isn't before a hold.
      private_class_method def self.ends_of(shares)
        time = 0
        ends = shares.map { |share| time += share.size }
        ends.zip(shares.drop(1)).reject { |_, after| after&.hold? }.map(&:first)
      end

      private_class_method def self.pieces_of(shares, ends)
        time = 0
        shares.slice_after { |share| ends.include?(time += share.size) }.to_a
      end

      def self.fill(shares, time) = shares.map { |share| share.resize(Rational(time, sum(shares))) }

      def self.same_size(shares, time) = shares.map { |share| new(share.note, Rational(time, shares.size)) }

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

      # The same along a scale. The notes that `scale` made know theirs.
      def up(places, scale: nil)
        key = Key.from(scale)
        change { |step| step.up(places, key) }
      end

      def down(places, scale: nil) = up(Transpose.opposite(places), scale: scale)

      # Whether any of its notes isn't a rest or a hold.
      def sounds? = [].tap { |found| change { |step| step.tap { found << step.sounds? } } }.any?

      # The same share, with each of its notes changed. A list or a pattern can have many.
      def change(&) = Share.new(change_in(note, &), size)

      # The same share, playing only some of the times.
      def maybe(chance, dice) = Share.new(Maybe.new(note, chance, dice), size)

      def hold? = note.is_a?(Step) && note.hold?

      # What to play in a turn. See Alternate.
      def pick(turn) = Share.new(Alternate.pick(note, turn), size)

      # The song's calls behind all its notes.
      def calls = [note].flatten.flat_map(&:calls)

      private

      def change_in(notes, &)
        case notes
        when Step then yield(notes)
        when Share then notes.change(&)
        else notes.map { |one| change_in(one, &) }
        end
      end
    end
  end
end
