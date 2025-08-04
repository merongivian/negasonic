require "spec_helper"

describe Supersonic::Module do
  let(:synth_module) { Supersonic::Module.new(type: 'Analog generator') }
  let(:sunvox_module) { synth_module.sunvox_module }

  describe '#set_ctrls' do
    it 'enables setting any of the controllers in the module', :sunvox do
      synth_module.set_ctrls(waveform: 4, exponential_envelope: 0, f_exponential_freq: 0, f_release: 8)

      sunvox_delay

      expect(sunvox_module.get_ctl_value('Waveform')).to eq(4)
      expect(sunvox_module.get_ctl_value('Exponential envelope')).to eq(0)
      expect(sunvox_module.get_ctl_value('F.exponential freq')).to eq(0)
      expect(sunvox_module.get_ctl_value('F.release')).to eq(8)
    end
  end
end
