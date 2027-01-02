# frozen_string_literal: true

module Negasonic
  module DSL
    # A note in the pattern of a Cycle, the synth that plays it, and the song's code that led to it. Position and
    # length are measured in cycles, not seconds. Until its position is known, the length is a share of its time.
    # `turn` counts the times that its cycle has played. `ends` is where its time ends, even if it sounds for less.
    # `key` is that of a note from a scale. `envelope` is the attack and release it was written with, for when it
    # changes to another synth. `part` is only for a note that an expand cuts: how much it has of the expand's time.
    # A step never changes: `with` makes another one.
    class Step
      FROM_DRUMS = "A drum can't change to another synth, because it's a sound and not a note"
      TO_DRUMS = "can't change to the drums, because they have sounds and not notes. " \
                 "Write them on their own: synth(:drums) { play :kick }"
      private_constant :FROM_DRUMS, :TO_DRUMS

      attr_reader :synth, :length, :position, :note, :key, :calls, :turn, :ends, :envelope, :part

      def initialize(synth, length, envelope = {})
        @synth = synth
        @length = length
        @envelope = envelope
        @position = 0
        @chances = []
      end

      # The same step, with some values changed: step.with(note: 37)
      def with(**changes) = dup.tap { |copy| changes.each { |name, value| copy.send(:"#{name}=", value) } }

      # The same step in its place. Its length was a share of its time.
      def at(start, time) = with(position: start, ends: start + time, length: time * length)

      # The same step, which sounds after the end of its expand only if that one has the whole cycle.
      def within_part
        time = ends - position
        part && time < part ? with(length: [length, time].min) : self
      end

      # Rests and holds don't. A :hold at the very start has no note to keep going.
      def sounds? = note && !hold?

      # Rests and holds stay as they are.
      def transpose(semitones)
        sounds? ? with(note: synth.transpose(note, semitones), key: key && (key + semitones)) : self
      end

      # Some places higher in a scale, or in its own. Drums have no pitch.
      def up(places, scale)
        pitch = synth.pitch(note) if sounds?
        return self unless pitch

        scale ||= key
        with(note: synth.transpose(note, Key.move(scale, pitch, places) - pitch), key: scale)
      end

      # The same note with another device. Drums have no pitch, so they only change to drums with other settings.
      def played_by(other)
        return with(synth: other) if other.name == synth.name

        with(synth: other, note: other.sunvox_note(pitch_for(other)))
      end

      # The same step, with one more of the song's calls that led to it.
      def called_by(call) = with(calls: [*calls, call])

      # The same step, with one more of the chances that decide if it plays. Steps with one from the same position play
      # together. It goes first, to have the same number in all of them. `dice` are nil for those of the cycle.
      def with_chance(chance, position, dice = nil) = with(chances: [[position, chance, dice], *@chances])

      # The same step, with chances of its own. The notes of a stack have the same position, but don't play together.
      def in_layer(number) = with(chances: @chances.map { |position, *chance| [[position, number], *chance] })

      # The same step, but longer if there is a hold where it ends. `holds` has them by their position.
      def held_by(holds)
        hold = holds[ends]
        hold ? with(length: length + hold.length, ends: hold.ends) : self
      end

      def hold? = note == :hold

      # Whether all its chances say so in a turn, with the dice of its cycle. A chance of 1 needs no dice.
      def plays?(cycle_dice, turn)
        @chances.each_with_index.all? do |(position, chance, dice), index|
          chance == 1 || (dice || cycle_dice).roll(turn, index, position).rand < chance
        end
      end

      private

      def pitch_for(other)
        raise SongError, "#{synth.note_name(note)} #{TO_DRUMS}" unless other.pitch(note)

        synth.pitch(note) || raise(SongError, FROM_DRUMS)
      end

      attr_writer :synth, :length, :position, :note, :key, :calls, :turn, :ends, :chances, :part
    end
  end
end
