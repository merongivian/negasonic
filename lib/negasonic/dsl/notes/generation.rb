#--
# This file is part of Sonic Pi: http://sonic-pi.net
# Full project source: https://github.com/samaaron/sonic-pi
# License: https://github.com/samaaron/sonic-pi/blob/master/LICENSE.md
#
# Copyright 2013, 2014, 2015, 2016 by Sam Aaron (http://sam.aaron.name).
# All rights reserved.
#
# Permission is granted for use, copying, modification, and
# distribution of modified versions of this work as long as this
# notice is included.
#++

module Negasonic
  # Makes the scales and chords that songs use. The DSL reaches it through Negasonic::DSL::Scales.
  module NotesGeneration
    class << self
      def scale(tonic, name = nil, semitones: nil, num_octaves: 1)
        raise SongError, "scale takes a name or semitones, such as scale(:c4, :major)" if name.nil? == semitones.nil?
        return Scale.new(tonic, name, num_octaves) if name

        Scale.new(tonic, nil, num_octaves, intervals: Microtones.intervals(semitones))
      end

      def chord(tonic, name, num_octaves: 1, invert: nil)
        notes = Chord.new(tonic, name, num_octaves)
        invert ? chord_invert(notes, invert) : notes
      end

      def chord_degree(degree, tonic, scale = :major, number_of_notes = 4, invert: 0)
        chord_invert(Chord.resolve_degree(degree, tonic, scale, number_of_notes), invert)
      end

      def chord_invert(notes, shift)
        raise "Inversion shift value must be a number, got #{shift.inspect}" unless shift.is_a?(Numeric)
        shift = shift.round
        raise "Notes must be a list of notes, got #{notes.inspect}" unless notes.is_a?(Array)
        if(shift > 0)
          chord_invert(notes.to_a[1..-1] + [notes.to_a[0]+12], shift-1)
        elsif(shift < 0)
          chord_invert((notes.to_a[0..-2] + [notes.to_a[-1]-12]).sort, shift+1)
        else
          notes.to_a.sort
        end
      end
    end
  end
end
