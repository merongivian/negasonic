# frozen_string_literal: true

module Negasonic
  # A SunVox module that plays notes.
  # It turns a note from a song, such as :c4 or 60, into the SunVox note with the same pitch,
  # because SunVox numbers notes differently on each synth.
  class Synth < SunvoxModule
    SUNVOX_NOTES = 1..120

    # `note_offset` is added to a MIDI note to get the SunVox note with the same pitch.
    # `envelope` is for synths with several attacks and releases: the plain names mean the ones of that part.
    def initialize(name, type, controls, note_offset: 0, envelope: nil)
      super(name, type, controls)
      @note_offset = note_offset
      %i[attack release].each { |one| @controls[one] = @controls[:"#{envelope}_#{one}"].with(name: one) } if envelope
    end

    def sunvox_note(note)
      number = number_for(note)
      return number if SUNVOX_NOTES.cover?(number)

      raise SongError, "Note #{note.inspect} is out of range for #{name}"
    end

    private

    def number_for(note)
      midi = Negasonic::NotesGeneration::Note.resolve_midi_note(note)
      raise SongError, "I can't play #{note.inspect}" unless midi.is_a?(Numeric)

      midi.round + @note_offset
    end
  end
end
