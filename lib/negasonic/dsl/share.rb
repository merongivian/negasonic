# frozen_string_literal: true

module Negasonic
  module DSL
    # A note in the list that the changes after a play get, with the size of its part of the time. Moving it to another
    # place in the list keeps its size, and the ones that fill the time of others take a bigger or smaller part.
    class Share
      ONLY_UP_OR_DOWN = "A note in this block can only go up or down, in semitones, such as it + 12"
      NO_ORDER = "The notes of a play can't be compared, so they have no sort, min or max"
      private_constant :ONLY_UP_OR_DOWN, :NO_ORDER

      attr_reader :note, :size, :song

      # The notes of a play, with the same size for all. If it has only a list, such as a scale, they are the list's.
      def self.each_of(notes, song)
        (notes in [Array => list]) ? each_of(list, song) : notes.map { |note| new(note, 1, song) }
      end

      def self.sum(shares) = shares.sum(&:size)

      # How many parts of the time something in a list has. A phrase has one for each of its plays.
      def self.size_of(one) = one.is_a?(Share) ? one.size : 1

      # The same for some lines of the song.
      def self.time_of(lines) = lines.sum { |line| size_of(line) }

      def self.list?(made) = made.is_a?(Array) && made.all?(Share)

      # What an alternate, choose or stack gets, as lists.
      def self.lists_for(name, notes)
        lists = notes.map { |one| one.is_a?(Share) ? [one] : one }
        unless lists.any? && lists.all? { |list| list?(list) }
          raise SongError, "In a block after a play, #{name} takes its notes changed, " \
                           "such as #{name}(it.reverse, it + 12)"
        end
        lists.each { |list| check_any(list) }
      end

      def self.check_any(shares)
        raise SongError, "This block leaves no notes. For silence, use :rest" if shares.empty?
      end

      # The same notes, with one more of the song's calls behind them.
      def self.called_by(call, shares) = shares.map { |share| share.change { |step| step.called_by(call) } }

      # Cuts them into `count` lists that last the same.
      def self.cut(shares, count)
        part = Rational(sum(shares), count)
        start = 0
        lists = shares.group_by { |share| start.div(part).tap { start += share.size } }.values
        return lists if lists.size == count && lists.all? { |list| sum(list) == part }

        raise DoesNotFit, "These #{shares.size} notes can't be cut into #{count} equal parts, as of: #{count} asks"
      end

      # A list cut for steps: the next `count` in each cycle, from every place where one can start.
      def self.slices(list, count)
        raise SongError, "of must be a whole number, such as of: 4" unless count.is_a?(Integer) && count >= 1

        list.cycle.each_slice(count).first(list.size)
      end

      # The next `count` of them in each cycle, in the time of all. It ends where it would start again.
      def self.steps(shares, count)
        cycles = shares.size / shares.size.gcd(count)
        slices(shares, count).first(cycles).map { |list| fill(list, sum(shares)) }
      end

      # Lists that play together, in the time of the first one. What starts and ends together in all of them is one note
      # of the new list, so that it can change again.
      def self.stack(lists)
        lists = lists.map { |list| fill(list, sum(lists.first)) }
        ends = lists.map { |list| ends_of(list) }.reduce(:&)
        lists.map { |list| pieces_of(list, ends) }.transpose.map { |pieces| together(pieces) }
      end

      private_class_method def self.together(lists)
        lists.first.first.with(note: Stack.new(lists), size: sum(lists.first))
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

      def self.fill(shares, time, all = sum(shares)) = shares.map { |share| share.resize(Rational(time, all)) }

      def self.same_size(shares, time) = shares.map { |share| share.with(size: Rational(time, shares.size)) }

      def initialize(note, size, song)
        @note = note
        @size = size
        @song = song
      end

      def with(note: @note, size: @size) = self.class.new(note, size, song)

      def resize(times) = with(size: size * times)

      # The same note, some semitones higher or lower. In a list or a pattern, all its notes are.
      def +(other)
        raise SongError, ONLY_UP_OR_DOWN unless other.is_a?(Numeric)

        change { |step| step.transpose(other) }
      end

      def -(other) = self + (other.is_a?(Numeric) ? -other : other)

      # A play of a phrase, or a list, is one note here. These change the notes in it. A note alone has none of them.
      %i[reverse rotate shuffle take drop].each do |name|
        define_method(name) do |*arguments, **options|
          return super(*arguments, **options) unless note.is_a?(Array)

          notes = (note in [Array => list]) ? list : note
          with(note: notes.public_send(name, *arguments, **options).tap { |made| Share.check_any(made) })
        end
      end

      def <=>(_other) = raise(SongError, NO_ORDER)

      # The same along a scale. The notes that `scale` made know theirs.
      def up(places, scale: nil)
        key = Key.from(scale)
        change { |step| step.up(places, key) }
      end

      def down(places, scale: nil) = up(Transpose.opposite(places), scale: scale)

      # The same with another synth, or through more effects. See Devices.
      def synth(...) = change_sound { |step| song.change_synth(step.synth, step.envelope, ...) }
      def fx(...) = change_sound { |step| song.change_effects(step.synth, ...) }

      # Whether any of its notes isn't a rest or a hold.
      def sounds? = [].tap { |found| change { |step| step.tap { found << step.sounds? } } }.any?

      # The same share, with each of its notes changed. A list or a pattern can have many.
      def change(&) = with(note: change_in(note, &))

      # The same share, playing only some of the times.
      def maybe(chance, dice) = with(note: Maybe.new(note, chance, dice))

      def hold? = note.is_a?(Step) && note.hold?

      # What to play in a turn. See Alternate.
      def pick(turn) = with(note: Alternate.pick(note, turn))

      # The song's calls behind all its notes.
      def calls = [note].flatten.map(&:calls).flatten(1)

      private

      def change_sound = change { |step| step.sounds? ? step.played_by(yield(step)) : step }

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
