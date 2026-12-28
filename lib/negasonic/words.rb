# frozen_string_literal: true

module Negasonic
  # The words that the editor can suggest: what a song can call, and the names and options that go with it.
  # The page asks for them once, so that typing never has to wait for Ruby.
  class Words
    METHODS = {
      play: "notes, sharing the time",
      cycle: "a bar that repeats",
      with_synth: "plays the notes inside it",
      with_fx: "an effect on the sound inside it",
      bpm: "the tempo, 20 to 400",
      scale: "the notes of a scale",
      chord: "the notes of a chord",
      chord_degree: "a chord on a step of a scale"
    }.freeze

    CYCLE_OPTIONS = {
      expand: "how many bars it lasts",
      every: "3 plays one time in 3",
      sustain: "how much of its time a note sounds, 0 to 1",
      probability: "the chance that a note plays, 0 to 1",
      humanize: "true for a little uneven"
    }.freeze

    def to_h
      {
        methods: described(METHODS), cycle_options: described(CYCLE_OPTIONS),
        synths: SYNTHS.invert.values, # the short names, such as :analog
        synth_options: SYNTHS.transform_values { |synth| synth_options(synth) },
        effects: EFFECTS.keys, effect_options: EFFECTS.transform_values { |effect| options(effect.controls.values) },
        scales: names(NotesGeneration::Scale::SCALE), chords: names(NotesGeneration::Chord::CHORD_LOOKUP),
        notes: [*DrumSynth::DRUMS.keys, :rest, :hold]
      }
    end

    private

    def described(words) = words.map { |name, about| { name: name, about: about } }

    def options(controls)
      controls.map do |control|
        { name: control.name, about: "#{control.range.min} to #{control.range.max}, normally #{control.default}" }
      end
    end

    # Its volume is with_synth's, and not SunVox's.
    def synth_options(synth)
      [{ name: :volume, about: "percent, 0 to #{Device::LOUDEST}, normally 100" },
       *options(synth.controls.except(:volume).values)]
    end

    # The ones that can be written as a symbol, such as :minor. :"7sus4" can't.
    def names(list) = list.keys.map(&:to_sym).grep(/\A[a-z]\w*\z/).uniq
  end
end
