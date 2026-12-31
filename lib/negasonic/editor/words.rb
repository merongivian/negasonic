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
        every: "plays one time in 4: every(cycle: 4)",
        sometimes: "plays everything in it, or nothing",
        freeze: "keeps random notes the same: freeze(seed: 30)",
        rand: "a random number: rand(60..72)",
        slider: "a slider for a number: slider(2) or slider(2, 1..16)",
        with_synth: "plays the notes inside it",
        with_fx: "an effect on the sound inside it",
        peek: "plays the next part in each cycle: peek(of: 4)",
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
        shuffle: "in a random order: shuffle(seed: 30) keeps it",
        rotate: "starts from the second",
        take: "the first ones: take(3)",
        drop: "without the first ones: drop(3)",
        first: "the first one",
        last: "the last one",
        sample: "one at random: sample(seed: 30) keeps it",
        each: "does something with each one",
        map: "a list with each one changed"
      }.freeze

      NUM_OCTAVES = { num_octaves: "how many octaves it covers, normally 1" }.freeze
      INVERT = { invert: "moves that many of its lowest notes up an octave" }.freeze
      STEPS = { of: "how many of its notes play in each cycle, normally 4" }.freeze
      CHANCE = { chance: "how often each note plays, 0 to 1, normally 0.5" }.freeze
      EVERY = { cycle: "4 plays in one of each 4 cycles", at: "in which ones: 4, [1, 3] or 3..4, normally 1" }.freeze
      SOMETIMES = { chance: "how often it plays, 0 to 1, normally 0.5" }.freeze
      PEEK = { of: "how many parts to cut it into", at: "only these: 1, [1, 3] or 1..3",
               parts: "how many at once" }.freeze
      FREEZE = { seed: "a number for each melody: try others",
                 cycles: "how many random cycles before it repeats, normally 1" }.freeze
      SEED = { seed: "a number for each result, the same each time: try others" }.freeze
      NOTE_OPTIONS = { steps: STEPS, maybe: CHANCE, every: EVERY, sometimes: SOMETIMES,
                       peek: PEEK, freeze: FREEZE, shuffle: SEED, sample: SEED, rand: SEED,
                       scale: NUM_OCTAVES, chord: { **NUM_OCTAVES, **INVERT }, chord_degree: INVERT }.freeze

      def to_h
        {
          methods: described(METHODS), cycle_options: cycle_options, play_options: described(PLAY_OPTIONS),
          synths: Sunvox::SYNTHS.invert.values, # the short names, such as :analog
          synth_options: Sunvox::SYNTHS.transform_values { |synth| synth_options(synth) },
          effects: Sunvox::EFFECTS.keys,
          effect_options: Sunvox::EFFECTS.transform_values { |effect| options(effect.controls.values) },
          list_methods: described(LIST_METHODS),
          note_options: note_options,
          **NoteNames.new.to_h
        }
      end

      private

      def note_options = NOTE_OPTIONS.transform_values { |options| described(options) }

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
    end
  end
end
