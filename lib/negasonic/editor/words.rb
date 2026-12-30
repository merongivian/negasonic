# frozen_string_literal: true

module Negasonic
  module Editor
    # The words that the editor can suggest: what a song can call, and the names and options that go with it.
    # The page asks for them once, so that typing never has to wait for Ruby.
    class Words
      METHODS = {
        play: "notes, sharing the time",
        cycle: "a bar that repeats",
        alternate: "notes that take turns, one each time",
        choose: "one of its notes, at random each time",
        stack: "its notes at the same time",
        steps: "takes the next notes in each cycle",
        maybe: "notes that play half of the times",
        with_synth: "plays the notes inside it",
        with_fx: "an effect on the sound inside it",
        bpm: "the tempo, 20 to 400",
        scale: "the notes of a scale",
        chord: "the notes of a chord",
        chord_degree: "a chord on a step of a scale"
      }.freeze

      ENVELOPE = {
        attack: "how slowly a note comes in",
        release: "how long it rings after its end"
      }.freeze

      CYCLE_OPTIONS = {
        expand: "how many bars it lasts: 2, 1.5, 0.5",
        every: "3 plays one time in 3, 1.5 waits half of its time",
        sustain: "how much of its time a note sounds: 1 is until the next, and 2 goes on under it",
        maybe: "the chance that a note plays, 0 to 1. true is half",
        humanize: "true for a little uneven",
        punchcard: "true to see its notes under it",
        **ENVELOPE
      }.freeze

      PLAY_OPTIONS = { **CYCLE_OPTIONS.slice(:sustain), **ENVELOPE }.freeze

      LIST_METHODS = {
        reverse: "backwards",
        shuffle: "in a random order",
        rotate: "starts from the second",
        take: "the first ones: take(3)",
        drop: "without the first ones: drop(3)",
        first: "the first one",
        last: "the last one",
        sample: "one at random",
        each: "does something with each one",
        map: "a list with each one changed"
      }.freeze

      NUM_OCTAVES = { num_octaves: "how many octaves it covers, normally 1" }.freeze
      INVERT = { invert: "moves that many of its lowest notes up an octave" }.freeze
      PER_CYCLE = { per_cycle: "how many of its notes play in each cycle, normally 4" }.freeze
      CHANCE = { chance: "how often each note plays, 0 to 1, normally 0.5" }.freeze
      NOTE_OPTIONS = { steps: PER_CYCLE, maybe: CHANCE, scale: NUM_OCTAVES, chord: { **NUM_OCTAVES, **INVERT },
                       chord_degree: INVERT }.freeze

      # The rest come after these.
      USUAL_SCALES = %i[major minor major_pentatonic minor_pentatonic].freeze
      USUAL_CHORDS = %i[major minor major7 minor7].freeze
      DEGREES = %i[i ii iii iv v vi vii].freeze

      PITCHES = %i[c cs d ds db e eb f fs g gs gb a as ab b bb].freeze
      OCTAVES = [4, 3, 5, 2, 6, 1, 7, 8].freeze # the ones that every synth can play, from the middle

      def to_h
        {
          methods: described(METHODS), cycle_options: cycle_options, play_options: described(PLAY_OPTIONS),
          synths: Sunvox::SYNTHS.invert.values, # the short names, such as :analog
          synth_options: Sunvox::SYNTHS.transform_values { |synth| synth_options(synth) },
          effects: Sunvox::EFFECTS.keys,
          effect_options: Sunvox::EFFECTS.transform_values { |effect| options(effect.controls.values) },
          drums: Sunvox::DrumSynth::DRUMS.keys, rests: %i[rest hold], notes: notes,
          list_methods: described(LIST_METHODS),
          **scales_and_chords
        }
      end

      private

      def scales_and_chords
        {
          scales: USUAL_SCALES | names(NotesGeneration::Scale::SCALE),
          chords: USUAL_CHORDS | names(NotesGeneration::Chord::CHORD_LOOKUP),
          degrees: DEGREES, note_options: NOTE_OPTIONS.transform_values { |options| described(options) }
        }
      end

      # :c4 and the rest, and then the short ones, such as :c
      def notes = PITCHES.product(OCTAVES).map { |note| note.join.to_sym } + PITCHES

      # The ones that are normally true or false are on or off.
      def cycle_options
        on_or_off = DSL::CycleOptions.new.to_h.select { |_, normally| [true, false].include?(normally) }
        described(CYCLE_OPTIONS).each { |option| option[:values] = [true, false] if on_or_off.key?(option[:name]) }
      end

      def described(words) = words.map { |name, about| { name: name, about: about } }

      def options(controls)
        controls.map do |control|
          { name: control.name, about: about(control), values: values(control) }.compact
        end
      end

      # The ones to choose from, if they have names.
      def values(control)
        return [true, false] if control.on_or_off?

        control.names unless control.names.empty?
      end

      def about(control)
        return "true or false, normally #{control.default == 1}" if control.on_or_off?
        return "normally #{control.names[control.default].inspect}" unless control.names.empty?

        "#{control.range.min} to #{control.range.max}, normally #{control.default}"
      end

      # Its volume is with_synth's, and not SunVox's. So is fx.
      def synth_options(synth)
        [{ name: :volume, about: "percent, 0 to #{Studio::Device::LOUDEST}, normally 100" },
         { name: :fx, about: "its effects: :reverb or [:echo, :reverb]" },
         { name: :punchcard, about: "true to see its notes under it", values: [true, false] },
         *options(synth.controls.except(:volume).values)]
      end

      # The ones that can be written as a symbol, such as :minor. :"7sus4" can't.
      def names(list) = list.keys.map(&:to_sym).grep(/\A[a-z]\w*\z/).uniq
    end
  end
end
