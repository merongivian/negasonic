# frozen_string_literal: true

module Negasonic
  module NotesGeneration
    # Scales with notes between the keys of a piano, and the ones that a song writes with its own semitones.
    module Microtones
      # Turkish music cuts the octave into 53 parts.
      KOMA = 12 / 53.0
      private_constant :KOMA

      # How many semitones each note is above the first one.
      SCALES = {
        quarter_tones: (0...24).map { |step| step / 2.0 },
        # Arabic
        rast: [0, 2, 3.5, 5, 7, 9, 10.5],
        bayati: [0, 1.5, 3, 5, 7, 8, 10],
        hijaz: [0, 1, 4, 5, 7, 8.5, 10],
        sikah: [0, 1.5, 3.5, 5.5, 7, 8.5, 10.5],
        saba: [0, 1.5, 3, 4, 6, 8, 10],
        iraq: [0, 1.5, 3.5, 5, 6.5, 8.5, 10.5],
        # Turkish
        ussak: [0, 8, 13, 22, 31, 35, 44].map { |step| step * KOMA },
        huseyni: [0, 8, 13, 22, 31, 39, 44].map { |step| step * KOMA },
        karcigar: [0, 8, 13, 22, 27, 39, 44].map { |step| step * KOMA },
        hicaz: [0, 5, 17, 22, 31, 39, 44].map { |step| step * KOMA },
        suznak: [0, 9, 17, 22, 31, 36, 48].map { |step| step * KOMA },
        huzzam: [0, 5, 14, 19, 31, 36, 48].map { |step| step * KOMA },
        # Persian
        shur: [0, 1.5, 3, 5, 7, 8, 10],
        segah: [0, 2, 3.4, 5, 7, 8.4, 10],
        homayun: [0, 1.5, 4, 5, 7, 8, 10],
        chahargah: [0, 1.5, 4, 5, 7, 8.5, 11],
        # The gongs of Java, Thailand, a xylophone of West Africa and a harp of Japan
        slendro: [0, 2.3, 4.8, 7.3, 9.6],
        degung: [0, 1.6, 3.5, 6.9, 8.2],
        thai: (0...7).map { |step| step * 12 / 7.0 },
        balafon: [0, 1.5, 2.9, 5.3, 7.2, 8.9, 10.4],
        koto: [0, 1.9, 3.4, 6.8, 7.9]
      }.freeze

      # The distances from each note to the next one, up to the octave, as Scale has them.
      def self.intervals(semitones)
        unless semitones.is_a?(Array) && semitones.all?(Numeric) && semitones.first&.zero? && rising?([*semitones, 12])
          raise SongError, "semitones goes from 0 up to 12, from low to high, such as semitones: [0, 1.5, 3, 5, 7, 8, 10]"
        end

        [*semitones, 12].each_cons(2).map { |low, high| high - low }
      end

      def self.rising?(numbers) = numbers.each_cons(2).all? { |low, high| low < high }
      private_class_method :rising?
    end
  end
end
