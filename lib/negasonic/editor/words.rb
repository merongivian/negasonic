# frozen_string_literal: true

module Negasonic
  module Editor
    # The words that the editor can suggest: what a song can call, and the names and options that go with it.
    # The page asks for them once, so that typing never has to wait for Ruby.
    class Words
      METHODS = {
        play: "notes, sharing the time",
        cycle: "a bar that repeats",
        phrase: "plays with a name, to change them together: riff = phrase { play :c4, :e4 }",
        alternate: "notes that take turns, one each time",
        choose: "one of its notes, at random each time",
        stack: "its notes at the same time",
        steps: "takes the next notes in each cycle",
        rhythm: "plays its notes on each x: rhythm(\"x..x..x.\") or rhythm(3, of: 8)",
        plus: "some semitones higher: plus(12)",
        minus: "some semitones lower: minus(12)",
        up: "higher in the scale: up(1)",
        down: "lower in the scale: down(1)",
        repeat: "each note several times: repeat(2)",
        reverse: "everything in it backwards, or each play: reverse(:each)",
        shuffle: "everything in it in a random order, or each play: shuffle(:each)",
        rotate: "moves its first notes to the end: rotate(1), or in each play: rotate(1, :each)",
        palindrome: "its notes forwards, and then backwards",
        maybe: "notes that play half of the times",
        every: "plays one time in 4: every(cycle: 4)",
        sometimes: "plays everything in it, or nothing",
        freeze: "keeps random notes the same: freeze(seed: 30)",
        rand: "a random number: rand(60..72)",
        slider: "a slider for a number: slider(2) or slider(2, 1..16)",
        synth: "plays the notes inside it, or of a play before it",
        fx: "an effect on the sound inside it, or of a play before it",
        peek: "plays the next part in each cycle: peek(of: 4)",
        bpm: "the tempo, 20 to 400",
        scale: "the notes of a scale",
        chord: "the notes of a chord",
        chord_degree: "a chord on a step of a scale"
      }.freeze

      ENVELOPE = { attack: "how slowly a note comes in", release: "how long it rings after its end" }.freeze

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
        up: "higher in its scale: up(2)",
        down: "lower in its scale: down(2)",
        plus: "some semitones higher: plus(12)",
        minus: "some semitones lower: minus(12)",
        repeat: "each one several times: repeat(2)",
        rhythm: "plays them on each x: rhythm(\"x..x..x.\") or rhythm(3, of: 8)",
        rotate: "starts from the second",
        palindrome: "forwards, and then backwards",
        take: "the first ones: take(3)",
        drop: "without the first ones: drop(3)",
        first: "the first one", last: "the last one",
        sample: "one at random: sample(seed: 30) keeps it",
        each: "does something with each one",
        map: "a list with each one changed"
      }.freeze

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

      def note_options = NoteOptions::ALL.transform_values { |options| described(options) }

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

      # Its volume is synth's, and not SunVox's. So is fx.
      def synth_options(synth)
        [{ name: :volume, about: "percent, 0 to #{Studio::Device::LOUDEST}, normally 100" },
         { name: :fx, about: "its effects: :reverb or [:echo, :reverb]" },
         { name: :punchcard, about: "true to see its notes under it", values: [true, false] },
         *options(synth.controls.except(:volume).values)]
      end
    end
  end
end
