# frozen_string_literal: true

# Generated from SunVox 2.1.4 by browser/tools/generate_catalog.cjs. Do not edit.
module Negasonic
  # The synths and effects that SunVox has, with their settings.
  module Sunvox
    # A synth where every note is a different drum. The most useful ones have names.
    # It accepts those names, or SunVox's own note numbers, instead of musical notes.
    class DrumSynth < Synth
      # The SunVox note that plays each drum. The names came from measuring the sounds.
      DRUMS = { kick: 25, tom: 28, hat: 43, open_hat: 79, snare: 46 }.freeze

      def note_name(sunvox_note) = (DRUMS.key(sunvox_note) || sunvox_note).to_s

      # A higher note is another drum, so they stay.
      def transpose(sunvox_note, _semitones) = sunvox_note
      def pitch(_sunvox_note) = nil

      private

      def number_for(note)
        return note if note.is_a?(Integer)

        DRUMS.fetch(note) do
          names = DRUMS.keys.map(&:inspect).join(", ")
          raise SongError, "I can't play #{note.inspect} on the drums. They have: #{names}"
        end
      end
    end

    SYNTHS = [
      Synth.new(
        :analog_generator, "Analog generator",
        [
          Control.new(:volume, 0, 0..256, 80),
          Control.new(:waveform, 1, 0..16, 0,
                      %i[triangle saw square noise drawn sin hsin asin drawn_spline noise_spline white_noise
                         pink_noise red_noise blue_noise violet_noise grey_noise harmonics]),
          Control.new(:panning, 2, -128..128, 0),
          Control.new(:attack, 3, 0..256, 0),
          Control.new(:release, 4, 0..256, 0),
          Control.new(:sustain, 5, 0..1, 1, %i[off on]),
          Control.new(:exponential_envelope, 6, 0..1, 1, %i[off on]),
          Control.new(:duty_cycle, 7, 0..1024, 512),
          Control.new(:osc2, 8, -1000..1000, 0),
          Control.new(:filter, 9, 0..8, 0, %i[off lp_12db hp_12db bp_12db br_12db lp_24db hp_24db bp_24db br_24db]),
          Control.new(:f_freq, 10, 0..14_000, 14_000),
          Control.new(:f_resonance, 11, 0..1530, 0),
          Control.new(:f_exponential_freq, 12, 0..1, 1, %i[off on]),
          Control.new(:f_attack, 13, 0..256, 0),
          Control.new(:f_release, 14, 0..256, 0),
          Control.new(:f_envelope, 15, 0..2, 0, %i[off sustain_off sustain_on]),
          Control.new(:polyphony, 16, 1..32, 16),
          Control.new(:mode, 17, 0..3, 1, %i[hq hq_mono lq lq_mono]),
          Control.new(:noise, 18, 0..256, 0),
          Control.new(:osc2_volume, 19, 0..32_768, 32_768),
          Control.new(:osc2_mode, 20, 0..8, 0, %i[add sub mul min max bitwise_and bitwise_xor min_abs max_abs]),
          Control.new(:osc2_phase, 21, 0..32_768, 0)
        ],
        note_offset: -23
      ),
      DrumSynth.new(
        :drum_synth, "DrumSynth",
        [
          Control.new(:volume, 0, 0..512, 256),
          Control.new(:panning, 1, -128..128, 0),
          Control.new(:polyphony, 2, 1..8, 4),
          Control.new(:bass_volume, 3, 0..512, 200),
          Control.new(:bass_power, 4, 0..256, 256),
          Control.new(:bass_tone, 5, 0..256, 64),
          Control.new(:bass_length, 6, 0..256, 64),
          Control.new(:hihat_volume, 7, 0..512, 256),
          Control.new(:hihat_length, 8, 0..256, 64),
          Control.new(:snare_volume, 9, 0..512, 256),
          Control.new(:snare_tone, 10, 0..256, 128),
          Control.new(:snare_length, 11, 0..256, 64),
          Control.new(:bass_panning, 12, -128..128, 0),
          Control.new(:hihat_panning, 13, -128..128, 0),
          Control.new(:snare_panning, 14, -128..128, 0)
        ]
      ),
      Synth.new(
        :fm, "FM",
        [
          Control.new(:c_volume, 0, 0..256, 128),
          Control.new(:m_volume, 1, 0..256, 48),
          Control.new(:panning, 2, -128..128, 0),
          Control.new(:c_freq_ratio, 3, 0..16, 1),
          Control.new(:m_freq_ratio, 4, 0..16, 1),
          Control.new(:m_self_modulation, 5, 0..256, 0),
          Control.new(:c_attack, 6, 0..512, 32),
          Control.new(:c_decay, 7, 0..512, 32),
          Control.new(:c_sustain, 8, 0..256, 128),
          Control.new(:c_release, 9, 0..512, 64),
          Control.new(:m_attack, 10, 0..512, 32),
          Control.new(:m_decay, 11, 0..512, 32),
          Control.new(:m_sustain, 12, 0..256, 128),
          Control.new(:m_release, 13, 0..512, 64),
          Control.new(:m_scaling_per_key, 14, 0..4, 0),
          Control.new(:polyphony, 15, 1..16, 4),
          Control.new(:mode, 16, 0..3, 1, %i[hq hq_mono lq lq_mono])
        ],
        note_offset: 1, envelope: :c
      ),
      Synth.new(
        :fmx, "FMX",
        [
          Control.new(:volume, 0, 0..32_768, 16_384),
          Control.new(:panning, 1, -128..128, 0),
          Control.new(:sample_rate, 2, 0..6, 5, %i[hz8000 hz11025 hz16000 hz22050 hz32000 hz44100 native]),
          Control.new(:polyphony, 3, 1..32, 4),
          Control.new(:channels, 4, 0..1, 0, %i[mono stereo]),
          Control.new(:input_operator, 5, 0..5, 0),
          Control.new(:input_custom_waveform, 6, 0..2, 0, %i[off single_cycle continuous]),
          Control.new(:adsr_smooth_transitions, 7, 0..3, 2,
                      %i[off restart_volume_change restart_smoother_volume_change volume_change]),
          Control.new(:noise_filter, 8, 0..32_768, 32_768),
          Control.new(:op1_volume, 9, 0..32_768, 32_768),
          Control.new(:op2_volume, 10, 0..32_768, 32_768),
          Control.new(:op3_volume, 11, 0..32_768, 32_768),
          Control.new(:op4_volume, 12, 0..32_768, 32_768),
          Control.new(:op5_volume, 13, 0..32_768, 32_768),
          Control.new(:op1_attack, 14, 0..10_000, 100),
          Control.new(:op2_attack, 15, 0..10_000, 100),
          Control.new(:op3_attack, 16, 0..10_000, 100),
          Control.new(:op4_attack, 17, 0..10_000, 100),
          Control.new(:op5_attack, 18, 0..10_000, 100),
          Control.new(:op1_decay, 19, 0..10_000, 100),
          Control.new(:op2_decay, 20, 0..10_000, 100),
          Control.new(:op3_decay, 21, 0..10_000, 100),
          Control.new(:op4_decay, 22, 0..10_000, 100),
          Control.new(:op5_decay, 23, 0..10_000, 100),
          Control.new(:op1_sustain_level, 24, 0..32_768, 16_384),
          Control.new(:op2_sustain_level, 25, 0..32_768, 16_384),
          Control.new(:op3_sustain_level, 26, 0..32_768, 16_384),
          Control.new(:op4_sustain_level, 27, 0..32_768, 16_384),
          Control.new(:op5_sustain_level, 28, 0..32_768, 16_384),
          Control.new(:op1_release, 29, 0..10_000, 100),
          Control.new(:op2_release, 30, 0..10_000, 100),
          Control.new(:op3_release, 31, 0..10_000, 100),
          Control.new(:op4_release, 32, 0..10_000, 100),
          Control.new(:op5_release, 33, 0..10_000, 100),
          Control.new(:op1_attack_curve, 34, 0..11, 0,
                      %i[linear exp1 exp2 minus_exp1 minus_exp2 sin rect smooth_rect bit2 bit3 bit4 bit5]),
          Control.new(:op2_attack_curve, 35, 0..11, 0,
                      %i[linear exp1 exp2 minus_exp1 minus_exp2 sin rect smooth_rect bit2 bit3 bit4 bit5]),
          Control.new(:op3_attack_curve, 36, 0..11, 0,
                      %i[linear exp1 exp2 minus_exp1 minus_exp2 sin rect smooth_rect bit2 bit3 bit4 bit5]),
          Control.new(:op4_attack_curve, 37, 0..11, 0,
                      %i[linear exp1 exp2 minus_exp1 minus_exp2 sin rect smooth_rect bit2 bit3 bit4 bit5]),
          Control.new(:op5_attack_curve, 38, 0..11, 0,
                      %i[linear exp1 exp2 minus_exp1 minus_exp2 sin rect smooth_rect bit2 bit3 bit4 bit5]),
          Control.new(:op1_decay_curve, 39, 0..11, 0,
                      %i[linear exp1 exp2 minus_exp1 minus_exp2 sin rect smooth_rect bit2 bit3 bit4 bit5]),
          Control.new(:op2_decay_curve, 40, 0..11, 0,
                      %i[linear exp1 exp2 minus_exp1 minus_exp2 sin rect smooth_rect bit2 bit3 bit4 bit5]),
          Control.new(:op3_decay_curve, 41, 0..11, 0,
                      %i[linear exp1 exp2 minus_exp1 minus_exp2 sin rect smooth_rect bit2 bit3 bit4 bit5]),
          Control.new(:op4_decay_curve, 42, 0..11, 0,
                      %i[linear exp1 exp2 minus_exp1 minus_exp2 sin rect smooth_rect bit2 bit3 bit4 bit5]),
          Control.new(:op5_decay_curve, 43, 0..11, 0,
                      %i[linear exp1 exp2 minus_exp1 minus_exp2 sin rect smooth_rect bit2 bit3 bit4 bit5]),
          Control.new(:op1_release_curve, 44, 0..11, 0,
                      %i[linear exp1 exp2 minus_exp1 minus_exp2 sin rect smooth_rect bit2 bit3 bit4 bit5]),
          Control.new(:op2_release_curve, 45, 0..11, 0,
                      %i[linear exp1 exp2 minus_exp1 minus_exp2 sin rect smooth_rect bit2 bit3 bit4 bit5]),
          Control.new(:op3_release_curve, 46, 0..11, 0,
                      %i[linear exp1 exp2 minus_exp1 minus_exp2 sin rect smooth_rect bit2 bit3 bit4 bit5]),
          Control.new(:op4_release_curve, 47, 0..11, 0,
                      %i[linear exp1 exp2 minus_exp1 minus_exp2 sin rect smooth_rect bit2 bit3 bit4 bit5]),
          Control.new(:op5_release_curve, 48, 0..11, 0,
                      %i[linear exp1 exp2 minus_exp1 minus_exp2 sin rect smooth_rect bit2 bit3 bit4 bit5]),
          Control.new(:op1_sustain, 49, 0..2, 0, %i[off on repeat]),
          Control.new(:op2_sustain, 50, 0..2, 0, %i[off on repeat]),
          Control.new(:op3_sustain, 51, 0..2, 0, %i[off on repeat]),
          Control.new(:op4_sustain, 52, 0..2, 0, %i[off on repeat]),
          Control.new(:op5_sustain, 53, 0..2, 1, %i[off on repeat]),
          Control.new(:op1_sustain_pedal, 54, 0..1, 0, %i[off on]),
          Control.new(:op2_sustain_pedal, 55, 0..1, 0, %i[off on]),
          Control.new(:op3_sustain_pedal, 56, 0..1, 0, %i[off on]),
          Control.new(:op4_sustain_pedal, 57, 0..1, 0, %i[off on]),
          Control.new(:op5_sustain_pedal, 58, 0..1, 0, %i[off on]),
          Control.new(:op1_envelope_scaling_per_key, 59, -128..128, 0),
          Control.new(:op2_envelope_scaling_per_key, 60, -128..128, 0),
          Control.new(:op3_envelope_scaling_per_key, 61, -128..128, 0),
          Control.new(:op4_envelope_scaling_per_key, 62, -128..128, 0),
          Control.new(:op5_envelope_scaling_per_key, 63, -128..128, 0),
          Control.new(:op1_volume_scaling_per_key, 64, -128..128, 0),
          Control.new(:op2_volume_scaling_per_key, 65, -128..128, 0),
          Control.new(:op3_volume_scaling_per_key, 66, -128..128, 0),
          Control.new(:op4_volume_scaling_per_key, 67, -128..128, 0),
          Control.new(:op5_volume_scaling_per_key, 68, -128..128, 0),
          Control.new(:op1_velocity_sensitivity, 69, -128..128, 64),
          Control.new(:op2_velocity_sensitivity, 70, -128..128, 64),
          Control.new(:op3_velocity_sensitivity, 71, -128..128, 64),
          Control.new(:op4_velocity_sensitivity, 72, -128..128, 64),
          Control.new(:op5_velocity_sensitivity, 73, -128..128, 64),
          Control.new(:op1_waveform, 74, 0..9, 6, %i[custom triangle triangle3 saw saw3 square sin hsin asin sin3]),
          Control.new(:op2_waveform, 75, 0..9, 6, %i[custom triangle triangle3 saw saw3 square sin hsin asin sin3]),
          Control.new(:op3_waveform, 76, 0..9, 6, %i[custom triangle triangle3 saw saw3 square sin hsin asin sin3]),
          Control.new(:op4_waveform, 77, 0..9, 6, %i[custom triangle triangle3 saw saw3 square sin hsin asin sin3]),
          Control.new(:op5_waveform, 78, 0..9, 6, %i[custom triangle triangle3 saw saw3 square sin hsin asin sin3]),
          Control.new(:op1_noise, 79, 0..32_768, 0),
          Control.new(:op2_noise, 80, 0..32_768, 0),
          Control.new(:op3_noise, 81, 0..32_768, 0),
          Control.new(:op4_noise, 82, 0..32_768, 0),
          Control.new(:op5_noise, 83, 0..32_768, 0),
          Control.new(:op1_phase, 84, 0..32_768, 0),
          Control.new(:op2_phase, 85, 0..32_768, 0),
          Control.new(:op3_phase, 86, 0..32_768, 0),
          Control.new(:op4_phase, 87, 0..32_768, 0),
          Control.new(:op5_phase, 88, 0..32_768, 0),
          Control.new(:op1_freq_multiply, 89, 0..32_000, 1000),
          Control.new(:op2_freq_multiply, 90, 0..32_000, 1000),
          Control.new(:op3_freq_multiply, 91, 0..32_000, 1000),
          Control.new(:op4_freq_multiply, 92, 0..32_000, 1000),
          Control.new(:op5_freq_multiply, 93, 0..32_000, 1000),
          Control.new(:op1_constant_pitch, 94, -8192..8192, 0),
          Control.new(:op2_constant_pitch, 95, -8192..8192, 0),
          Control.new(:op3_constant_pitch, 96, -8192..8192, 0),
          Control.new(:op4_constant_pitch, 97, -8192..8192, 0),
          Control.new(:op5_constant_pitch, 98, -8192..8192, 0),
          Control.new(:op1_self_modulation, 99, 0..32_768, 0),
          Control.new(:op2_self_modulation, 100, 0..32_768, 0),
          Control.new(:op3_self_modulation, 101, 0..32_768, 0),
          Control.new(:op4_self_modulation, 102, 0..32_768, 0),
          Control.new(:op5_self_modulation, 103, 0..32_768, 0),
          Control.new(:op1_feedback, 104, 0..32_768, 0),
          Control.new(:op2_feedback, 105, 0..32_768, 0),
          Control.new(:op3_feedback, 106, 0..32_768, 0),
          Control.new(:op4_feedback, 107, 0..32_768, 0),
          Control.new(:op5_feedback, 108, 0..32_768, 0),
          Control.new(:op1_modulation_type, 109, 0..11, 0,
                      %i[phase frequency amplitude add sub min max bitwise_and bitwise_xor phase_plus min_abs
                         max_abs]),
          Control.new(:op2_modulation_type, 110, 0..11, 0,
                      %i[phase frequency amplitude add sub min max bitwise_and bitwise_xor phase_plus min_abs
                         max_abs]),
          Control.new(:op3_modulation_type, 111, 0..11, 0,
                      %i[phase frequency amplitude add sub min max bitwise_and bitwise_xor phase_plus min_abs
                         max_abs]),
          Control.new(:op4_modulation_type, 112, 0..11, 0,
                      %i[phase frequency amplitude add sub min max bitwise_and bitwise_xor phase_plus min_abs
                         max_abs]),
          Control.new(:op5_modulation_type, 113, 0..11, 0,
                      %i[phase frequency amplitude add sub min max bitwise_and bitwise_xor phase_plus min_abs
                         max_abs]),
          Control.new(:op1_output_mode, 114, 0..31, 0),
          Control.new(:op2_output_mode, 115, 0..15, 0),
          Control.new(:op3_output_mode, 116, 0..7, 0),
          Control.new(:op4_output_mode, 117, 0..3, 2),
          Control.new(:envelope_gain, 118, 0..8000, 1000)
        ],
        note_offset: -11, envelope: :op5
      ),
      Synth.new(
        :generator, "Generator",
        [
          Control.new(:volume, 0, 0..256, 128),
          Control.new(:waveform, 1, 0..8, 0, %i[triangle saw square noise drawn sin hsin asin psin]),
          Control.new(:panning, 2, -128..128, 0),
          Control.new(:attack, 3, 0..512, 0),
          Control.new(:release, 4, 0..512, 5),
          Control.new(:polyphony, 5, 1..16, 8),
          Control.new(:mode, 6, 0..1, 1, %i[stereo mono]),
          Control.new(:sustain, 7, 0..1, 1, %i[off on]),
          Control.new(:freq_modulation_by_input, 8, 0..256, 0),
          Control.new(:duty_cycle, 9, 0..1022, 511)
        ],
        note_offset: -23
      ),
      Synth.new(
        :kicker, "Kicker",
        [
          Control.new(:volume, 0, 0..256, 256),
          Control.new(:waveform, 1, 0..2, 2, %i[triangle square sin]),
          Control.new(:panning, 2, -128..128, 0),
          Control.new(:attack, 3, 0..512, 0),
          Control.new(:release, 4, 0..512, 32),
          Control.new(:boost, 5, 0..1024, 0),
          Control.new(:acceleration, 6, 0..1024, 256),
          Control.new(:polyphony, 7, 1..4, 1),
          Control.new(:no_click, 8, 0..1, 0, %i[off on])
        ]
      ),
      Synth.new(
        :spectra_voice, "SpectraVoice",
        [
          Control.new(:volume, 0, 0..256, 128),
          Control.new(:panning, 1, -128..128, 0),
          Control.new(:attack, 2, 0..512, 1),
          Control.new(:release, 3, 0..512, 512),
          Control.new(:polyphony, 4, 1..32, 8),
          Control.new(:mode, 5, 0..4, 4, %i[hq hq_mono lq lq_mono hq_spline]),
          Control.new(:sustain, 6, 0..1, 1, %i[off on]),
          Control.new(:spectrum_resolution, 7, 0..5, 1),
          Control.new(:harmonic, 8, 0..15, 0),
          Control.new(:h_freq, 9, 0..22_050, 1098),
          Control.new(:h_volume, 10, 0..255, 255),
          Control.new(:h_width, 11, 0..255, 3),
          Control.new(:h_type, 12, 0..18, 0,
                      %i[hsin rect org1 org2 org3 org4 sin random triangle1 triangle2 overtones1 overtones2
                         overtones3 overtones4 overtones1_plus overtones2_plus overtones3_plus overtones4_plus
                         metal])
        ],
        note_offset: -7
      )
    ].to_h { |synth| [synth.name, synth] }
    SYNTHS.merge!(analog: SYNTHS[:analog_generator], drums: SYNTHS[:drum_synth]).freeze

    EFFECTS = [
      Unit.new(
        :amplifier, "Amplifier",
        [
          Control.new(:volume, 0, 0..1024, 256),
          Control.new(:balance, 1, -128..128, 0),
          Control.new(:dc_offset, 2, -128..128, 0),
          Control.new(:inverse, 3, 0..1, 0, %i[off on]),
          Control.new(:stereo_width, 4, 0..256, 128),
          Control.new(:absolute, 5, 0..1, 0, %i[off on]),
          Control.new(:fine_volume, 6, 0..32_768, 32_768),
          Control.new(:gain, 7, 0..5000, 1),
          Control.new(:bipolar_dc_offset, 8, -16_384..16_384, 0)
        ]
      ),
      Unit.new(
        :compressor, "Compressor",
        [
          Control.new(:volume, 0, 0..512, 256),
          Control.new(:threshold, 1, 0..512, 256),
          Control.new(:slope, 2, 0..200, 100),
          Control.new(:attack, 3, 0..500, 1),
          Control.new(:release, 4, 1..1000, 300),
          Control.new(:mode, 5, 0..2, 0, %i[peak rms peak_zero_latency]),
          Control.new(:side_chain_input, 6, 0..32, 0)
        ]
      ),
      Unit.new(
        :dc_blocker, "DC Blocker",
        [
          Control.new(:channels, 0, 0..1, 0, %i[stereo mono])
        ]
      ),
      Unit.new(
        :delay, "Delay",
        [
          Control.new(:dry, 0, 0..512, 256),
          Control.new(:wet, 1, 0..512, 256),
          Control.new(:delay_l, 2, 0..256, 128),
          Control.new(:delay_r, 3, 0..256, 160),
          Control.new(:volume_l, 4, 0..256, 256),
          Control.new(:volume_r, 5, 0..256, 256),
          Control.new(:channels, 6, 0..1, 0, %i[stereo mono]),
          Control.new(:inverse, 7, 0..1, 0, %i[off on]),
          Control.new(:delay_unit, 8, 0..9, 0, %i[sec16384 ms hz tick line line2 line3 sec44100 sec48000 sample]),
          Control.new(:delay_multiplier, 9, 1..15, 1),
          Control.new(:feedback, 10, 0..32_768, 0),
          Control.new(:negative_feedback, 11, 0..1, 0, %i[off on]),
          Control.new(:all_pass_filter, 12, 0..1, 0, %i[off on])
        ]
      ),
      Unit.new(
        :distortion, "Distortion",
        [
          Control.new(:volume, 0, 0..256, 128),
          Control.new(:type, 1, 0..10, 0,
                      %i[clipping foldback foldback2 foldback3 overflow overflow2 saturation_foldback
                         saturation_foldback_sin saturation3 saturation4 saturation5]),
          Control.new(:power, 2, 0..256, 0),
          Control.new(:bit_depth, 3, 1..16, 16),
          Control.new(:freq, 4, 0..44_100, 44_100),
          Control.new(:noise, 5, 0..256, 0)
        ]
      ),
      Unit.new(
        :echo, "Echo",
        [
          Control.new(:dry, 0, 0..256, 256),
          Control.new(:wet, 1, 0..256, 40),
          Control.new(:feedback, 2, 0..256, 128),
          Control.new(:delay, 3, 0..256, 256),
          Control.new(:right_channel_offset, 4, 0..1, 1, %i[off on]),
          Control.new(:delay_unit, 5, 0..6, 0, %i[sec256 ms hz tick line line2 line3]),
          Control.new(:right_channel_offset2, 6, 0..32_768, 16_384),
          Control.new(:filter, 7, 0..2, 0, %i[off lp_6db hp_6db]),
          Control.new(:f_freq, 8, 0..22_000, 2000)
        ]
      ),
      Unit.new(
        :eq, "EQ",
        [
          Control.new(:low, 0, 0..512, 256),
          Control.new(:middle, 1, 0..512, 256),
          Control.new(:high, 2, 0..512, 256),
          Control.new(:channels, 3, 0..1, 0, %i[stereo mono])
        ]
      ),
      Unit.new(
        :filter, "Filter",
        [
          Control.new(:volume, 0, 0..256, 256),
          Control.new(:freq, 1, 0..14_000, 14_000),
          Control.new(:resonance, 2, 0..1530, 0),
          Control.new(:type, 3, 0..3, 0, %i[lp hp bp notch]),
          Control.new(:response, 4, 0..256, 8),
          Control.new(:mode, 5, 0..3, 0, %i[hq hq_mono lq lq_mono]),
          Control.new(:impulse, 6, 0..14_000, 0),
          Control.new(:mix, 7, 0..256, 256),
          Control.new(:lfo_freq, 8, 0..1024, 8),
          Control.new(:lfo_amp, 9, 0..256, 0),
          Control.new(:set_lfo_phase, 10, 0..256, 0),
          Control.new(:exponential_freq, 11, 0..1, 0, %i[off on]),
          Control.new(:roll_off, 12, 0..3, 0),
          Control.new(:lfo_freq_unit, 13, 0..6, 0, %i[hz002 ms hz tick line line2 line3]),
          Control.new(:lfo_waveform, 14, 0..4, 0, %i[sin saw saw2 square random])
        ]
      ),
      Unit.new(
        :filter_pro, "Filter Pro",
        [
          Control.new(:volume, 0, 0..32_768, 32_768),
          Control.new(:type, 1, 0..10, 0,
                      %i[lp hp bp_constskirt_gain bp_constpeak_gain notch all_pass peaking low_shelf high_shelf
                         lp_6db hp_6db]),
          Control.new(:freq, 2, 0..22_000, 22_000),
          Control.new(:freq_finetune, 3, -1000..1000, 0),
          Control.new(:freq_scale, 4, 0..200, 100),
          Control.new(:exponential_freq, 5, 0..1, 0, %i[off on]),
          Control.new(:q, 6, 0..32_768, 16_384),
          Control.new(:gain, 7, -16_384..16_384, 0),
          Control.new(:roll_off, 8, 0..7, 0, %i[db12 db24 db36 db48 db60 db72 db84 db96]),
          Control.new(:response, 9, 0..1000, 250),
          Control.new(:mode, 10, 0..3, 0, %i[stereo mono stereo_smoothing mono_smoothing]),
          Control.new(:mix, 11, 0..32_768, 32_768),
          Control.new(:lfo_freq, 12, 0..1024, 8),
          Control.new(:lfo_amp, 13, 0..32_768, 0),
          Control.new(:lfo_waveform, 14, 0..4, 0, %i[sin saw saw2 square random]),
          Control.new(:set_lfo_phase, 15, 0..256, 0),
          Control.new(:lfo_freq_unit, 16, 0..6, 0, %i[hz002 ms hz tick line line2 line3])
        ]
      ),
      Unit.new(
        :flanger, "Flanger",
        [
          Control.new(:dry, 0, 0..256, 256),
          Control.new(:wet, 1, 0..256, 128),
          Control.new(:feedback, 2, 0..256, 128),
          Control.new(:delay, 3, 8..1000, 200),
          Control.new(:response, 4, 0..256, 2),
          Control.new(:lfo_freq, 5, 0..512, 8),
          Control.new(:lfo_amp, 6, 0..256, 32),
          Control.new(:lfo_waveform, 7, 0..1, 0, %i[hsin sin]),
          Control.new(:set_lfo_phase, 8, 0..256, 0),
          Control.new(:lfo_freq_unit, 9, 0..6, 0, %i[hz005 ms hz tick line line2 line3])
        ]
      ),
      Unit.new(
        :lfo, "LFO",
        [
          Control.new(:volume, 0, 0..512, 256),
          Control.new(:type, 1, 0..1, 0, %i[amplitude panning]),
          Control.new(:amplitude, 2, 0..256, 256),
          Control.new(:freq, 3, 1..256, 256),
          Control.new(:waveform, 4, 0..7, 2, %i[sin square sin2 saw saw2 random triangle random_interpolated]),
          Control.new(:set_phase, 5, 0..256, 0),
          Control.new(:channels, 6, 0..1, 0, %i[stereo mono]),
          Control.new(:frequency_unit, 7, 0..8, 0, %i[hz64 ms hz tick line line2 line3 semitone semitone100]),
          Control.new(:duty_cycle, 8, 0..256, 128),
          Control.new(:generator, 9, 0..1, 0, %i[off on]),
          Control.new(:freq_scale, 10, 0..200, 100),
          Control.new(:smooth_transitions, 11, 0..1, 1, %i[off waveform]),
          Control.new(:sine_quality, 12, 0..3, 0, %i[auto low middle high]),
          Control.new(:transpose, 13, -128..128, 0),
          Control.new(:finetune, 14, -256..256, 0)
        ]
      ),
      Unit.new(
        :pitch_shifter, "Pitch shifter",
        [
          Control.new(:volume, 0, 0..512, 256),
          Control.new(:pitch, 1, -600..600, 0),
          Control.new(:pitch_scale, 2, 0..200, 100),
          Control.new(:feedback, 3, 0..256, 0),
          Control.new(:grain_size, 4, 0..256, 64),
          Control.new(:mode, 5, 0..3, 0, %i[hq hq_mono lq lq_mono]),
          Control.new(:bypass_if_pitch0, 6, 0..2, 0, %i[off slow_transition fast_transition])
        ]
      ),
      Unit.new(
        :reverb, "Reverb",
        [
          Control.new(:dry, 0, 0..256, 256),
          Control.new(:wet, 1, 0..256, 40),
          Control.new(:feedback, 2, 0..256, 256),
          Control.new(:damp, 3, 0..256, 128),
          Control.new(:stereo_width, 4, 0..256, 256),
          Control.new(:freeze, 5, 0..1, 0, %i[off on]),
          Control.new(:mode, 6, 0..3, 0, %i[hq hq_mono lq lq_mono]),
          Control.new(:all_pass_filter, 7, 0..2, 1, %i[off on on_improved]),
          Control.new(:room_size, 8, 0..128, 16),
          Control.new(:random_seed, 9, 0..32_768, 0)
        ]
      ),
      Unit.new(
        :vibrato, "Vibrato",
        [
          Control.new(:volume, 0, 0..256, 256),
          Control.new(:amplitude, 1, 0..256, 16),
          Control.new(:freq, 2, 1..2048, 256),
          Control.new(:channels, 3, 0..1, 0, %i[stereo mono]),
          Control.new(:set_phase, 4, 0..256, 0),
          Control.new(:frequency_unit, 5, 0..6, 0),
          Control.new(:exponential_amplitude, 6, 0..1, 0, %i[off on])
        ]
      ),
      Unit.new(
        :vocal_filter, "Vocal filter",
        [
          Control.new(:volume, 0, 0..512, 256),
          Control.new(:formant_width, 1, 0..256, 128),
          Control.new(:intensity, 2, 0..256, 128),
          Control.new(:formants, 3, 1..5, 5),
          Control.new(:vowel, 4, 0..256, 0),
          Control.new(:voice_type, 5, 0..3, 0, %i[soprano alto tenor bass]),
          Control.new(:channels, 6, 0..1, 0, %i[stereo mono]),
          Control.new(:random_frequency, 7, 0..1024, 0),
          Control.new(:random_seed, 8, 0..32_768, 0),
          Control.new(:vowel1, 9, 0..4, 0, %i[a e i o u]),
          Control.new(:vowel2, 10, 0..4, 1, %i[a e i o u]),
          Control.new(:vowel3, 11, 0..4, 2, %i[a e i o u]),
          Control.new(:vowel4, 12, 0..4, 3, %i[a e i o u]),
          Control.new(:vowel5, 13, 0..4, 4, %i[a e i o u])
        ]
      ),
      Unit.new(
        :wave_shaper, "WaveShaper",
        [
          Control.new(:input_volume, 0, 0..512, 256),
          Control.new(:mix, 1, 0..256, 256),
          Control.new(:output_volume, 2, 0..512, 256),
          Control.new(:symmetric, 3, 0..1, 1, %i[off on]),
          Control.new(:mode, 4, 0..3, 0, %i[hq hq_mono lq lq_mono]),
          Control.new(:dc_blocker, 5, 0..1, 1, %i[off on])
        ]
      )
    ].to_h { |effect| [effect.name, effect] }.freeze
  end
end
