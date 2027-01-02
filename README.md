# Negasonic

Live code music in your browser with Ruby.

You write a song, press Cmd+Enter, and change it while it plays. Ruby works out the notes, as
[mruby](https://mruby.org) compiled to WebAssembly, and [SunVox](https://warmplace.ru/soft/sunvox/) makes the sound. Everything runs inside the page.

```ruby
bpm 110

synth :drums do
  4.times { play :kick }
  cycle { 4.times { play :rest, :hat } }
end

fx :reverb, wet: 80 do
  synth :fm, volume: 60 do
    expand(2) do
      play chord(:c, :maj7)
      play chord(:a3, :min7)
    end
  end
end
```

**[Try it in your browser](https://merongivian.github.io/negasonic/)**, with nothing to install.

**This is alpha software.** It has only been tried in Chrome.

## Examples

Open one, press ▶, and change it while it plays. The code behind the notes you hear is underlined,
and so are the rests and holds when their turn comes.
An `expand`, or a `cycle` inside an `every`, turns purple each time it starts over, with the line along its block, and fades back.

- [Every feature](https://merongivian.github.io/negasonic/browser/#code=%23%20Synthwave%2C%20using%20every%20feature%20of%20Negasonic.%0A%23%20Change%20something%20and%20press%20Cmd%2BEnter.%20It%20changes%20right%20away.%0Abpm%20100%0A%0A%23%20DRUMS.%20fx%20sends%20everything%20inside%20it%20through%20effects.%20The%20last%20effect%20comes%20first%3A%20here%2C%20the%0A%23%20drums%20go%20to%20the%20compressor%2C%20and%20then%20to%20the%20eq.%20The%20eq%20keeps%20its%20usual%20settings.%0A%23%20Every%20%60play%60%20takes%20an%20equal%20share%20of%20the%20bar%2C%20and%20notes%20in%20one%20%60play%60%20split%20that%20share.%20A%20list%20splits%20its%0A%23%20own%20share%20again.%0Afx%20%3Aeq%2C%20compressor%3A%20%7B%20volume%3A%20333%20%7D%20do%0A%20%20synth%20%3Adrums%20do%0A%20%20%20%204.times%20%7B%20play%20%3Akick%20%7D%0A%0A%20%20%20%20%23%20Cycles%20play%20at%20the%20same%20time%20as%20each%20other.%0A%20%20%20%20cycle%20do%0A%20%20%20%20%20%20play%20%3Arest%0A%20%20%20%20%20%20play%20%3Asnare%0A%20%20%20%20%20%20play%20%3Arest%0A%20%20%20%20%20%20play%20%3Asnare%0A%20%20%20%20end%0A%0A%20%20%20%20%23%20maybe%3A%20how%20often%20each%20note%20plays.%0A%20%20%20%20cycle%28maybe%3A%200.9%29%20do%0A%20%20%20%20%20%208.times%20%7B%20play%20%3Arest%2C%20%3Ahat%20%7D%0A%20%20%20%20end%0A%0A%20%20%20%20%23%20every%3A%20plays%20only%20one%20bar%20in%202.%20alternate%3A%20its%20notes%20take%20turns%2C%20one%20each%20time%20that%20it%20plays.%0A%20%20%20%20cycle%20%7B%20every%28cycle%3A%202%29%20%7B%20play%20%3Arest%2C%20%3Arest%2C%20%3Arest%2C%20%5B%3Arest%2C%20alternate%28%3Aopen_hat%2C%20%3Asnare%29%5D%20%7D%20%7D%0A%0A%20%20%20%20%23%20choose%3A%20one%20of%20its%20notes%20at%20random.%20In%20a%20block%2C%20each%20line%20is%20one%20of%20them%3A%20here%2C%20two%20hats%20or%20nothing.%0A%20%20%20%20cycle%20do%0A%20%20%20%20%20%20every%20cycle%3A%202%20do%0A%20%20%20%20%20%20%20%20play%20%3Arest%0A%20%20%20%20%20%20%20%20choose%20do%0A%20%20%20%20%20%20%20%20%20%20play%20%3Arest%2C%20%3Ahat%2C%20%3Ahat%0A%20%20%20%20%20%20%20%20%20%20play%20%3Arest%0A%20%20%20%20%20%20%20%20end%0A%20%20%20%20%20%20end%0A%20%20%20%20end%0A%0A%20%20%20%20%23%20steps%3A%20a%20pattern%20of%203%20that%20doesn%27t%20fit%20in%20the%20cycle.%20The%20next%20cycle%20carries%20on%20where%20it%20stopped.%0A%20%20%20%20cycle%28maybe%3A%200.5%29%20%7B%20play%20steps%28%3Ahat%2C%20%3Arest%2C%20%3Arest%2C%20of%3A%2016%29%20%7D%0A%0A%20%20%20%20%23%20expand%3A%20makes%20its%20notes%20last%20longer%2C%20here%204%20bars.%20The%20toms%20lead%20into%20the%20next%20four.%0A%20%20%20%20%23%20maybe%20can%20also%20be%20for%20one%20note%3A%20the%20second%20tom%20plays%20half%20of%20the%20times.%0A%20%20%20%20cycle%20%7B%20play%28%3Arest%2C%20%3Arest%2C%20%3Arest%2C%20%5B%3Arest%2C%20%3Arest%2C%20%3Arest%2C%20%5B%3Atom%2C%20maybe%28%3Atom%29%5D%5D%29.expand%284%29%20%7D%0A%20%20end%0Aend%0A%0A%23%20A%20synth%27s%20settings%20go%20after%20its%20name.%20%60volume%60%20is%20in%20percent.%0Afx%20%3Adc_blocker%2C%20pitch_shifter%3A%20%7B%20pitch%3A%20-60%20%7D%20do%20%23%20half%20an%20octave%20down%0A%20%20synth%20%3Akicker%2C%20volume%3A%20150%20do%0A%20%20%20%20every%28cycle%3A%204%29%20%7B%20play%20%3Aa1%2C%20%3Arest%2C%20%3Arest%2C%20%3Arest%20%7D%0A%20%20end%0Aend%0A%0A%23%20BASS%0Afx%20filter%3A%20%7B%20freq%3A%20700%2C%20resonance%3A%20100%20%7D%2C%20distortion%3A%20%7B%20power%3A%2020%20%7D%20do%0A%20%20synth%20%3Aanalog%2C%20waveform%3A%20%3Asaw%20do%0A%20%20%20%20%23%20sustain%3A%20how%20much%20of%20its%20share%20each%20note%20sounds%20for.%20punchcard%3A%20shows%20the%20notes%20under%20the%20cycle.%0A%20%20%20%20cycle%28sustain%3A%200.7%2C%20punchcard%3A%20true%29%20do%0A%20%20%20%20%20%20expand%284%29%20do%0A%20%20%20%20%20%20%20%20%23%20It%27s%20all%20Ruby%2C%20so%20lists%20and%20loops%20work.%20Notes%20can%20be%20MIDI%20numbers%2C%20and%2012%20more%20is%20an%20octave%20up.%0A%20%20%20%20%20%20%20%20%5B33%2C%2029%2C%2036%2C%2031%5D.each%20do%20%7Croot%7C%0A%20%20%20%20%20%20%20%20%20%204.times%20%7B%20play%20root%2C%20root%20%2B%2012%20%7D%0A%20%20%20%20%20%20%20%20end%0A%20%20%20%20%20%20end%0A%20%20%20%20end%0A%20%20end%0Aend%0A%0A%23%20CHORDS.%20invert%20moves%20the%20lowest%20notes%20up%2C%20so%20the%20hands%20move%20less%20between%20chords.%0Achords%20%3D%20%5B%0A%20%20chord%28%3Aa3%2C%20%3Aminor%29%2C%0A%20%20chord%28%3Af3%2C%20%3Amajor%2C%20invert%3A%201%29%2C%0A%20%20chord%28%3Ac3%2C%20%3Amajor%2C%20invert%3A%202%29%2C%0A%20%20chord%28%3Ag3%2C%20%3Amajor%29%0A%5D%0A%0A%23%20stack%3A%20its%20notes%20play%20at%20the%20same%20time.%20The%20%2A%20takes%20them%20out%20of%20the%20list%2C%20which%20would%20play%20them%20one%20by%20one.%0Afx%20amplifier%3A%20%7B%20stereo_width%3A%20200%20%7D%2C%0A%20%20%20reverb%3A%20%7B%20wet%3A%2060%2C%20room_size%3A%2040%20%7D%2C%0A%20%20%20lfo%3A%20%7B%20freq%3A%2020%2C%20type%3A%20%3Apanning%2C%20amplitude%3A%2060%20%7D%2C%0A%20%20%20flanger%3A%20%7B%20wet%3A%2050%20%7D%20do%0A%20%20synth%20%3Agenerator%2C%20attack%3A%2040%2C%20release%3A%2060%2C%20volume%3A%2030%20do%0A%20%20%20%20cycle%28sustain%3A%200.9%29%20%7B%20expand%284%29%20%7B%20chords.each%20%7B%20%7Cnotes%7C%20play%20stack%28%2Anotes%29%20%7D%20%7D%20%7D%0A%20%20end%0Aend%0A%0A%23%20ARPEGGIO.%20At%20100%20bpm%20a%20beat%20lasts%20600%20milliseconds%2C%20so%20these%20echoes%20land%20on%20the%20beat.%0Afx%20delay%3A%20%7B%20wet%3A%2090%2C%20delay_unit%3A%20%3Ams%2C%20delay_multiplier%3A%203%2C%20delay_l%3A%20100%2C%20delay_r%3A%20200%20%7D%2C%0A%20%20%20filter_pro%3A%20%7B%20freq%3A%204000%20%7D%20do%0A%20%20synth%20%3Afmx%2C%20volume%3A%2045%20do%0A%20%20%20%20cycle%28sustain%3A%200.4%29%20do%0A%20%20%20%20%20%20expand%284%29%20do%0A%20%20%20%20%20%20%20%20chords.each%20do%20%7Cnotes%7C%0A%20%20%20%20%20%20%20%20%20%20up%20%3D%20%5B%2Anotes%2C%20notes.first%20%2B%2012%5D%0A%20%20%20%20%20%20%20%20%20%202.times%20%7B%20play%20up%2C%20up.reverse%20%7D%0A%20%20%20%20%20%20%20%20end%0A%20%20%20%20%20%20end%0A%20%20%20%20end%0A%20%20end%0Aend%0A%0A%23%20CHOIR.%20For%20one%20effect%2C%20its%20name%20is%20enough.%20chord_degree%20builds%20a%20chord%20on%20a%20step%20of%20a%20scale.%0Afx%20%3Avocal_filter%20do%0A%20%20synth%20%3Aspectra_voice%2C%20volume%3A%20280%20do%0A%20%20%20%20cycle%28sustain%3A%200.9%29%20do%0A%20%20%20%20%20%20expand%284%29%20do%0A%20%20%20%20%20%20%20%20%25w%5BI%20VI%20III%20VII%5D.each%20%7B%20%7Cstep%7C%20play%20chord_degree%28step%2C%20%3Aa3%2C%20%3Aminor%2C%203%29%5B1%5D%20%7D%0A%20%20%20%20%20%20end%0A%20%20%20%20end%0A%20%20end%0Aend%0A%0A%23%20MELODY.%20One%20bar%20on%20each%20line.%20It%20plays%20for%204%20bars%20and%20rests%20for%204.%0A%23%20%3Ar%20is%20short%20for%20%3Arest%2C%20and%20%3Ah%20for%20%3Ahold%2C%20which%20keeps%20the%20last%20note%20going.%0Afx%20echo%3A%20%7B%20wet%3A%2060%2C%20delay%3A%20154%20%7D%2C%20%23%20one%20beat%2C%20in%20256ths%20of%20a%20second%0A%20%20%20vibrato%3A%20%7B%20amplitude%3A%203%2C%20freq%3A%20200%20%7D%2C%0A%20%20%20wave_shaper%3A%20%7B%20mix%3A%2040%2C%20output_volume%3A%20205%20%7D%20do%0A%20%20synth%20%3Afm%2C%20m_volume%3A%2070%2C%20c_release%3A%20120%20do%0A%20%20%20%20cycle%28sustain%3A%200.9%29%20do%0A%20%20%20%20%20%20expand%284%29.every%28cycle%3A%202%29%20do%0A%20%20%20%20%20%20%20%20play%20%3Aa4%2C%20%3Ar%2C%20%3Ac5%2C%20%3Ar%2C%20%3Ae5%2C%20%3Ar%2C%20%3Ad5%2C%20%3Ac5%0A%20%20%20%20%20%20%20%20play%20%3Ac5%2C%20%3Ar%2C%20%3Aa4%2C%20%3Ah%2C%20%3Ah%2C%20%3Ar%2C%20%3Ac5%2C%20%3Ad5%0A%20%20%20%20%20%20%20%20play%20%3Ae5%2C%20%3Ar%2C%20%3Ad5%2C%20%3Ar%2C%20%3Ac5%2C%20%3Ar%2C%20%3Ag4%2C%20%3Ar%0A%20%20%20%20%20%20%20%20play%20%3Ad5%2C%20%3Ar%2C%20%3Ab4%2C%20%3Ar%2C%20%3Ag4%2C%20%3Ah%2C%20%3Ah%2C%20%3Ar%0A%20%20%20%20%20%20end%0A%20%20%20%20end%0A%20%20end%0Aend%0A%0A%23%20POSITIONS.%20In%20a%20scale%20block%2C%20numbers%20are%20places%20in%20the%20scale.%20up%20moves%20along%20it%2C%20and%20plus%20by%20semitones.%0Asynth%20%3Afm%2C%20volume%3A%2040%20do%0A%20%20scale%20%3Aa3%2C%20%3Aminor%20do%0A%20%20%20%20every%28cycle%3A%204%29%20%7B%20play%281%2C%203%2C%20%5B5%2C%208%5D%2C%20-1%29.up%282%29%20%7D%0A%20%20end%0Aend%0A%0A%23%20Outside%20synth%2C%20the%20analog%20synth%20plays.%20scale%20is%20a%20list%20of%20notes%3A%20here%2C%20a%20run%20back%20to%20the%20start.%0A%23%20The%20%2A%20takes%20the%20notes%20out%20of%20the%20list%2C%20so%20that%20all%2016%20are%20equal.%0Acycle%28sustain%3A%200.6%29%20do%0A%20%20expand%288%29%20do%0A%20%20%20%207.times%20%7B%20play%20%3Arest%20%7D%0A%20%20%20%20play%28%2Ascale%28%3Ag3%2C%20%3Amixolydian%2C%20num_octaves%3A%202%29%2C%20%3Arest%29%0A%20%20end%0Aend%0A): a synthwave song that uses everything, with comments
- [Techno](https://merongivian.github.io/negasonic/browser/#code=%23%20Techno%20with%20an%20acid%20bass.%20Try%20changing%20the%20filter%27s%20freq%20while%20it%20plays.%0Abpm%20130%0A%0Afx%20%3Acompressor%2C%20volume%3A%20358%20do%0A%20%20synth%20%3Adrums%20do%0A%20%20%20%204.times%20%7B%20play%20%3Akick%20%7D%0A%20%20%20%20cycle%20%7B%204.times%20%7B%20play%20%3Arest%2C%20%3Aopen_hat%20%7D%20%7D%0A%20%20%20%20cycle%20%7B%20play%20%3Arest%2C%20%3Asnare%2C%20%3Arest%2C%20%3Asnare%20%7D%0A%20%20%20%20cycle%28maybe%3A%200.6%29%20%7B%2016.times%20%7B%20play%20%3Ahat%20%7D%20%7D%0A%20%20end%0Aend%0A%0A%23%20Each%20line%20is%20one%20bar%20of%2016%20short%20notes.%0Afx%20echo%3A%20%7B%20wet%3A%2040%2C%20delay%3A%20118%20%7D%2C%20%23%20one%20beat%2C%20in%20256ths%20of%20a%20second%0A%20%20%20filter%3A%20%7B%20freq%3A%201000%2C%20resonance%3A%20500%20%7D%2C%0A%20%20%20distortion%3A%20%7B%20power%3A%2040%2C%20volume%3A%20141%20%7D%20do%0A%20%20synth%20%3Aanalog%2C%20waveform%3A%20%3Asaw%20do%0A%20%20%20%20cycle%28sustain%3A%200.6%29%20do%0A%20%20%20%20%20%20expand%282%29%20do%0A%20%20%20%20%20%20%20%20play%20%3Aa1%2C%20%3Arest%2C%20%3Aa1%2C%20%3Aa2%2C%20%3Arest%2C%20%3Aa1%2C%20%3Arest%2C%20%3Ag1%2C%20%3Aa1%2C%20%3Arest%2C%20%3Aa2%2C%20%3Arest%2C%20%3Ac2%2C%20%3Arest%2C%20%3Aa1%2C%20%3Arest%0A%20%20%20%20%20%20%20%20play%20%3Aa1%2C%20%3Arest%2C%20%3Aa1%2C%20%3Aa2%2C%20%3Arest%2C%20%3Aa1%2C%20%3Arest%2C%20%3Ag1%2C%20%3Aa1%2C%20%3Arest%2C%20%3Ae2%2C%20%3Arest%2C%20%3Ag2%2C%20%3Ae2%2C%20%3Ac2%2C%20%3Arest%0A%20%20%20%20%20%20end%0A%20%20%20%20end%0A%20%20end%0Aend%0A%0A%23%20Short%20A%20minor%20chords%2C%20off%20the%20beat.%20Every%20note%20of%20the%20chord%20has%20its%20own%20cycle.%0Afx%20%3Areverb%20do%0A%20%20synth%20%3Agenerator%2C%20release%3A%2020%2C%20volume%3A%2045%20do%0A%20%20%20%20chord%28%3Aa3%2C%20%3Aminor%29.each%20do%20%7Cnote%7C%0A%20%20%20%20%20%20every%28cycle%3A%202%29%20%7B%20cycle%28sustain%3A%200.5%29%20%7B%20play%20%3Arest%2C%20%5B%3Arest%2C%20note%5D%2C%20%3Arest%2C%20%5Bnote%2C%20%3Arest%5D%20%7D%20%7D%0A%20%20%20%20end%0A%20%20end%0Aend%0A): a steady beat with an acid bass
- [Ambient](https://merongivian.github.io/negasonic/browser/#code=%23%20Slow%20chords%20with%20bells.%20Each%20bell%20only%20rings%20sometimes%2C%20so%20it%20never%20plays%20the%20same%20way%20twice.%0Abpm%2070%0A%0Achords%20%3D%20%5Bchord%28%3Ad3%2C%20%3Am7%29%2C%20chord%28%3Ag3%2C%20%3Amajor%29%2C%20chord%28%3Ac3%2C%20%3Amaj7%29%2C%20chord%28%3Aa3%2C%20%3Aminor%29%5D%0A%0Afx%20%3Areverb%20do%0A%20%20synth%20%3Agenerator%2C%20attack%3A%20200%2C%20release%3A%20200%2C%20volume%3A%2020%20do%0A%20%20%20%204.times%20do%20%7Cvoice%7C%0A%20%20%20%20%20%20cycle%28sustain%3A%200.8%29%20%7B%20expand%288%29%20%7B%20chords.each%20%7B%20%7Cnotes%7C%20play%20notes%5Bvoice%5D%20%7C%7C%20%3Arest%20%7D%20%7D%20%7D%0A%20%20%20%20end%0A%20%20end%0Aend%0A%0A%23%20The%20bells%20use%20the%20notes%20of%20the%20chord%20that%20is%20playing%2C%20one%20and%20two%20octaves%20higher.%0Afx%20reverb%3A%20%7B%20wet%3A%20100%2C%20room_size%3A%20100%20%7D%2C%0A%20%20%20delay%3A%20%7B%20wet%3A%20100%2C%20delay_unit%3A%20%3Ams%2C%20delay_multiplier%3A%206%2C%20delay_l%3A%20143%2C%20delay_r%3A%20214%20%7D%20do%20%23%201%20and%201.5%20beats%0A%20%20synth%20%3Afm%2C%20m_volume%3A%2030%2C%20m_freq_ratio%3A%202%2C%20c_release%3A%20300%2C%20volume%3A%2060%20do%0A%20%20%20%20cycle%28maybe%3A%200.4%2C%20sustain%3A%200.2%29%20do%0A%20%20%20%20%20%20expand%288%29%20do%0A%20%20%20%20%20%20%20%20chords.each%20do%20%7Cnotes%7C%0A%20%20%20%20%20%20%20%20%20%20high%20%3D%20notes.map%20%7B%20%7Cnote%7C%20note%20%2B%2012%20%7D%0A%20%20%20%20%20%20%20%20%20%20play%20high.shuffle%2C%20notes.map%20%7B%20%7Cnote%7C%20note%20%2B%2024%20%7D.shuffle%0A%20%20%20%20%20%20%20%20end%0A%20%20%20%20%20%20end%0A%20%20%20%20end%0A%20%20end%0Aend%0A%0Afx%20%3Afilter%2C%20freq%3A%20400%20do%0A%20%20synth%20%3Aanalog%2C%20volume%3A%2090%20do%0A%20%20%20%20cycle%28sustain%3A%200.8%29%20%7B%20play%28%3Ad2%2C%20%3Ag1%2C%20%3Ac2%2C%20%3Aa1%29.expand%288%29%20%7D%0A%20%20end%0Aend%0A): slow chords with bells that ring by chance

## Running it

First build `browser/ruby.wasm`: see [mruby/README.md](mruby/README.md). Then any web server that serves this folder will do.
For example:

    $ python3 -m http.server 8000 --bind 127.0.0.1

Then open http://localhost:8000/browser/. The page downloads its editor, so it needs internet.

| Press | To |
| --- | --- |
| Ctrl+Enter, Alt+Enter or Cmd+Enter | Play the song, or switch to your changes right away. The ↻ button does that too |
| Ctrl+., Alt+. or Cmd+. | Stop. Echo and reverb ring out |
| Cmd+/ (or Ctrl+/) | Comment or uncomment lines, with Ruby's `#` |

The editor suggests names and options while you type, such as the settings of an effect with their limits, the
drums inside `synth :drums`, or every value of a `scale`. Enter or Tab takes one, the arrows choose another, and
Escape closes the list. Ctrl+Space opens it. Enter or Tab after `do` adds the `end`. With
the cursor on a bracket, `do` or `end`, its pair lights up too.

Playing a song puts it in the page's address. Copy the address to share or save the song.

If there is a mistake in the song, the page shows it and the old song keeps playing.

## Writing songs

### Notes

```ruby
play :c4             # a note's name
play 60              # or its MIDI number
play :c4, :e4        # two notes that share the time of one
play :c4, [:e4, :g4] # a list splits its own share: one long note and two short ones
play :c4, :rest      # silence. :r and nil do the same
play :c4, :hold, :e4 # keeps c4 going, so it lasts twice as long. :h does the same
play :c4, alternate(:e4, :g4) # c4 e4 the first time, c4 g4 the next, and then e4 again
play :c4, choose(:e4, :g4) # one of them, at random each time
play stack(:c4, :e4, :g4), :c5 # a chord, and then one note
play steps(:c4, :e4, :g4) # the next 4 in each cycle: c4 e4 g4 c4, then e4 g4 c4 e4
play :c4, maybe(:e4) # e4 plays half of the times. maybe(:e4, chance: 0.8) plays 8 out of 10
play :c4, every(:e4, :g4, cycle: 4) # e4 g4 play in the first of each 4 cycles, and are silent in the others
play scale(:c, :major)
play chord(:d, :minor)
play scale(:c, :major) + 12 # an octave higher. - 12 is an octave lower, and any list of notes can do it
play :c4, :e4, sustain: 1, release: 200 # longer notes, that ring on
```

`alternate`, or `alt` for short, moves on each time that its cycle plays. It can take rests, holds, lists, and another `alternate`.
`choose` is the same at random. In `maybe(:e4, :g4)`, each note has its own chance, normally half. To change it, write
`maybe(:e4, :g4, chance: 0.8)`, from 0 to 1.

`stack` plays its notes at the same time: `stack(:c4, :e4, :g4)`, or `stack(*chord(:c4, :major))`. A list in it splits the
time, so `stack(:c3, [:e4, :g4])` is one long note under two short ones.

In all of them, a list is a group that counts as one note. `maybe([:e4, :g4])` plays both notes or none.

These two play all their notes together, or none of them:

| Pattern | When it plays |
| --- | --- |
| `every(:e4, :g4, cycle: 4)` | In the first of each 4 cycles |
| `every(:e4, :g4, cycle: 8, at: 7..8)` | In the last 2 of each 8. `at: 8` is only the last one, and `at: [1, 4]` the first and the fourth |
| `sometimes(:e4, :g4, chance: 0.3)` | In 3 out of 10 cycles, at random. `chance` is normally 0.5 |

`peek` cuts the time of its notes into equal parts, and plays only the notes that start in some of them:

| Pattern | What plays |
| --- | --- |
| `peek(:c4, :e4, :g4, :b4, of: 4)` | A different part in each cycle: c4, then e4, then g4, then b4 |
| `peek(:c4, :e4, :g4, :b4, parts: 2, of: 4)` | Two parts at once, moving by one: c4 e4, then e4 g4, then g4 b4, then b4 and c4 |
| `peek(:c4, :e4, :g4, :b4, at: 1, of: 4)` | Always the first part: c4 |
| `peek(:c4, :e4, :g4, :b4, at: 1..3, of: 4)` | Always the first three. `at: [1, 3]` is the first and the third |
| `peek(:c4, :e4, :g4, :b4, at: 1..3, parts: 2, of: 4)` | Two at once, moving only in the first three |

The parts count from 1. With more parts than notes, some of them are empty, and so are their cycles.

What doesn't play, in any of these, is silent. An `alternate` inside `every` moves on only when it plays.
Inside a `peek` that moves, it moves on when the `peek` has shown all its parts.

`steps` takes the next notes in each cycle, normally 4, and goes back to the first one when they run out.
`of` says how many: `steps(:c4, :e4, :g4, of: 2)` is c4 e4 in the first cycle, then g4 c4, and then e4 g4.

In all of them, a number is a note unless it has a name: `steps(:c4, 64, 67, of: 8)`.

When they get long, they can take a block instead, where each line is one of their notes. A block goes on a line of its
own, without `play` before it, and it can have others inside:

```ruby
play :e4
alternate do
  play :g4
  play :b4, :d4, sustain: 1
  choose do
    play :g4, :b4, :d4
    play :rest
  end
end
```

Here `e4` plays in every cycle, and after it, the lines of `alternate` take turns. The third one is one of the two in
`choose`. In a `stack`, each line is a voice. A `cycle` or `synth` can't go inside, but a pattern can go inside them.

The blocks of `every`, `sometimes` and `peek` can also go around cycles and synths:

```ruby
every cycle: 4 do
  synth(:fm) { play :c4, :e4 }
  cycle { play(:g4, :b4).expand(2) }
end
```

Each cycle in it has its own chance. The `expand` here goes on where it stopped: half of its time in cycle 1, and the
other half in cycle 5.
Lines without a cycle of their own are one part of the cycle around the block.

When one goes directly inside another, they can follow each other. This plays by chance, in one of each 4 cycles:

```ruby
every(cycle: 4).sometimes(chance: 0.5) do
  play :c4, :e4
end
```

`rhythm` gives each `play` in its block a rhythm, with the next note on each `x` and silence on the dots:

```ruby
rhythm("x..x..x.") do                  # or rhythm(3, of: 8), which spreads 3 notes over 8 steps
  synth(:drums) { play :kick }
  synth(:fm) { play :c4, :e4 }    # c4 . . e4 . . c4 .
end
```

Two `play` lines in the same cycle have half of its time each, so they play the rhythm twice as fast.

#### Changing the notes of a play

What follows a `play` after a dot changes its notes. Each change works on what the one before it left, and can have a line
of its own:

```ruby
play(:c4, :e4, :g4, :b4)
  .every(cycle: 4) { it.reverse }        # b4 g4 e4 c4 in the first of each 4 cycles
  .sometimes(chance: 0.3) { it * 2 }     # all of it twice, twice as fast, in 3 out of 10
  .peek(at: 2, of: 2) { it.rotate }      # only in the second half: its first note goes to the end
```

The `play` needs its parentheses here, and there can't be empty lines between the changes. To turn one off, put a `#` before
it.

`every`, `sometimes`, `maybe`, `peek` and `steps` say when or where, with the same options as before. In their block, `it` is
the list of notes, and what the block gives back takes their place. What isn't changed stays as it is. Without a block, they
are for the next change only:

```ruby
play(:c4, :e4, :g4, :b4)
  .every(cycle: 4).reverse                       # the same as every(cycle: 4) { it.reverse }
  .every(cycle: 4).peek(at: 2, of: 2).reverse    # both have to agree
  .up(1, scale: scale(:c4, :major))              # always
```

To have several changes only some of the times, put them in the block:
`.every(cycle: 4) { it.reverse.peek(at: 2, of: 2) { it + 12 } }`.

`play` can also take a block, with a change in each line. It does the same, and then it needs no parentheses, and there can be
empty lines and an `if`. The block of a change can have lines too:

```ruby
play :c4, :e4, :g4, :b4 do
  every(cycle: 4) { it.reverse }
  sometimes(chance: 0.3) { it * 2 }

  every cycle: 2 do
    peek(at: 2, of: 2) { it.rotate }
    maybe { it + 12 }
  end
end
```

The lines start with `every`, `sometimes`, `maybe`, `peek`, `steps`, `rhythm`, `plus`, `minus`, `up`, `down`,
`repeat`, `stack`, `synth` or `fx`. For the others, which are from Ruby's lists, give the block the notes:
`play(:c4, :e4) { it.reverse }`.

Dots are good for steps that build on each other. `then` gives a block what the step before it left:

```ruby
play(:c4, :e4, :g4)
  .then { it + it.reverse }
  .rotate
  .then { alternate(it, it.plus(5)) }
  .stack { it.plus(12) }
  .rhythm("x.xx.xxx")
```

The block of a play is good for changes that happen together:

```ruby
play :a3, :c4, :d4, :e4, :g4, :a4, :c5, :d5 do
  # the last of every 4 cycles
  every cycle: 4, at: 4 do
    peek(at: 1, of: 2) { it.reverse }
    peek(at: 2, of: 2) { it + 12 }
  end

  # a surprise: the whole group, or nothing
  sometimes chance: 0.3 do
    peek(at: 1, of: 4) { it * 2 }
    peek(at: 4, of: 4) { it.shuffle }
  end
end
```

`steps(of: 3) { it.reverse }` takes the next 3 notes in each cycle, and changes those.

`rhythm` plays the next notes on each `x`, also without a block. With one, its notes change and the rhythm stays:

```ruby
play(scale(:a3, :minor_pentatonic))
  .rhythm("x..x..x.")                                # a3 . . c4 . . d4 .
  .every(cycle: 4).rhythm(5, of: 8) { it.reverse }   # another one in the first of each 4 cycles, with its notes backwards
```

`rhythm`, `steps` and `repeat` change how many notes there are, so a `peek(of: 3)` after them may not be able to cut them in
3. In the cycles in which a change doesn't fit, such as that one or a `+ 12` that goes too high, it stays out and the
others go on. If it never fits, it's an error.

`every` can count notes instead of cycles. The count goes on in the next cycle, so the changes move through the melody:

```ruby
play(:c4, :e4, :g4, :b4)
  .every(notes: 3) { it + 12 }                                # one of each 3 notes: c4 and b4, then g4, then e4
  .every(cycle: 4, at: 4).every(notes: 3, at: 2) { it * 2 }   # in the last of each 4 cycles, the 2nd of each 3 notes
```

`maybe` goes note by note, where `sometimes` is for all of them together. In its block, `it` is one note:

```ruby
play(scale(:a3, :minor_pentatonic))
  .maybe(chance: 0.2) { it.up(5) }                      # each note goes up, or stays as it was
  .every(cycle: 4).peek(at: 2, of: 3).maybe { it + 12 } # the same, only in one part
```

`stack` plays other notes on top of them: `.stack { it + 12 }`.

`synth` plays them with another synth, with the same settings and effects as around plays:

```ruby
play(:c4, :e4, :g4, :b4)
  .every(cycle: 4).synth(:kicker)                     # all of them, in the first of each 4 cycles
  .peek(at: 2, of: 2).synth(:fm, fx: [:reverb])       # only the second half
  .maybe(chance: 0.2) { it.synth(:generator) }        # some of them
```

Notes can't change to `:drums`, or drums to another synth, because drums have sounds, such as `:kick`, and not notes.

`fx` sends them through an effect, with the same settings as around plays. Several go from left to right:

```ruby
play(:c4, :e4, :g4, :b4)
  .every(cycle: 4).fx(:reverb, wet: 80)               # all of them, in the first of each 4 cycles
  .peek(at: 2, of: 2).fx(:distortion).fx(:echo)       # only the second half
  .maybe(chance: 0.2) { it.fx(:flanger) }             # some of them
```

Up to 64 synths and effects can be loaded at the same time, because more could stop the sound in a slow computer. Those
that weren't used for the longest time make room for new ones, and if there's still no room, a note takes the one most
like its own. Plays that use the same effect with the same settings share it. Different settings count as another one.

Each one lights up in yellow while the notes that it changes play.

These work after a `play`, in the blocks, and on any list, such as `play scale(:a3, :minor).reverse`:

| Change | What it does |
| --- | --- |
| `.reverse` | Plays them backwards |
| `.rotate` | Moves the first one to the end. `rotate(2)` moves two |
| `.palindrome` | Plays them forwards and then backwards, in the same time: `c4 e4 e4 c4`. After a phrase, the plays and their notes |
| `.late(0.125)` | Starts them later, by a part of the play's time. What passes the end comes back at the start |
| `.shuffle` | Another order, at random. It stays until the song reloads |
| `.take(2)`, `.drop(2)` | Only the first two, or all but those |
| `* 2` | Plays all of them twice |
| `.repeat(2)` | Plays each one twice in a row |
| `.repeat(3) { it.up(1) }` | Each repeat is a place higher than the one before it, so each note is a small run |
| `.rhythm("x..x..x.")` | Plays them one after the other, each on an `x`. The dots are silent |
| `.rhythm(3, of: 8)` | The same, with 3 notes spread over 8 steps as evenly as it can |
| `.plus(12)` or `+ 12` | Plays them an octave higher, because each step is a semitone. `.minus(12)` or `- 12` is an octave lower. Between dots, only the first form works |
| `.up(2)` | Plays them two places higher in their scale, so they stay in tune. `.down(2)` is lower |
| `.flat_map { [it, it + 12] }` | Plays each one, and then the same one an octave higher |

Anything else that a Ruby list can do works too, as long as it gives back a list of the notes.

The changed notes fill the same time, so fewer notes are longer. A list inside, or an `alternate`, moves as one note, and
`+ 12` changes all its notes. Rests, holds and drums stay as they are. If
the `play` has only a list, such as `play(scale(:c, :major))`, the notes are the ones in it.

`up` and `down` work with notes from `scale`, which go on in the octaves above and below. Any other notes need its name,
and those that aren't in it go to the closest one that is:

```ruby
notes = scale(:a3, :minor_pentatonic)
play notes.shuffle.up(1)
play(:a3, :e4, :c4).up(1, scale: [:a, :minor_pentatonic])
play(notes).every(cycle: 2) { it.up(2) }
```

`plus`, `minus`, `up`, `down` and `repeat` can also go around plays, as `rhythm` does. Each play in the block gets the change:

```ruby
plus(12) do
  play :c4, :e4               # c5 e5
  play(:g4, :b4).reverse      # b5 g5
end

up(1, scale: [:c, :major]) do
  play :c4, :e4               # d4 f4
end
```

After an `every`, `sometimes`, `maybe`, `peek` or `steps`, the change only happens in its turn, and the plays always sound:

```ruby
every(cycle: 2).plus(12) do   # c5 e5 g5, and in the next cycle c4 e4 g4
  play :c4, :e4
  play :g4
end
```

With `every(cycle: 2) { play :c4 }` it's the play that has its turn, so it's silent in the next cycle.

`peek`, `steps` and `every(notes: 3)` choose some of the notes. They choose from all the plays in the block, as if it was
one long play where each note in a list counts:

```ruby
peek(at: 2, of: 2).plus(12) do   # c4 e4, and the second half higher: g5 b5
  play :c4, :e4
  play :g4, :b4
end
```

`reverse` around plays also takes all their notes as one list, and it goes backwards. The plays do their own changes first:

```ruby
reverse do                    # b4 g4 e4 c4
  play :c4, :e4
  play :g4, :b4
end

peek(at: 2, of: 2).reverse do # c4 e4, and the second half backwards: b4 g4
  play :c4, :e4
  play :g4, :b4
end
```

`shuffle` is the same, with all the notes in another order, at random. It stays until the song reloads, or always with a
seed:

```ruby
shuffle(seed: 3) do
  play :c4, :e4
  play :g4, :b4
end
```

And `rotate(1)` moves the first note to the end, so they start from the second one:

```ruby
rotate(1) do                  # e4 g4 b4 c4
  play :c4, :e4
  play :g4, :b4
end
```

With `late` they start later. What passes the end comes back at the start:

```ruby
late(0.25) do                 # b4 c4 e4 g4
  play :c4, :e4
  play :g4, :b4
end
```

In a `stack`, it's an echo:

```ruby
play(:c4, :e4, :g4, :b4).stack { it.late(0.125) + 12 }     # c4 c5 e4 e5 g4 g5 b4 b5
```

With `expand`, they last several cycles. Each one plays the next part, and the notes are longer:

```ruby
expand(2) do                  # c4 e4, and in the next cycle g4 b4
  play :c4, :e4
  play :g4, :b4
end

play(:c4, :e4).expand(2)      # c4, and in the next cycle e4
play(:c4, :e4).expand(0.5)    # c4 e4 c4 e4, twice as fast
```

`expand(1.5)` works too. An `alternate` inside moves on when all of it has played. In `every(cycle: 4).expand(2)`, it's slow in
the first of each 4 cycles, and each time it goes on where it stopped.

Each `cycle` in these blocks changes on its own, because they sound at the same time.

With `:each`, every play in the block changes on its own, and a phrase counts as one play:

```ruby
reverse(:each) do                        # e4 c4, b4 g4
  play :c4, :e4
  play :g4, :b4
end

peek(at: 2, of: 2).plus(12, :each) do    # c4 e5, g4 b5
  play :c4, :e4
  play :g4, :b4
end
```

It goes before the options, as in `up(1, :each, scale: [:c, :major])`, and works in `plus`, `minus`, `up`, `down`,
`repeat`, `reverse`, `shuffle`, `rotate`, `late`, `synth` and `fx`. `each: true` is the same, and normally it's `false`.

A play can't go inside another play. With notes before the dot, a block changes them, and they are in `it`. Without them, its
plays go in the block.

#### Changing several plays together

A `phrase` is some plays with a name. It makes no sound until you play it, and then it's like writing its plays there, so each
one keeps its time:

```ruby
riff = phrase do
  play :g4, :b4, :d5
  play :a4
  play :e4, :g4
end

play :c4, :e4
play riff do
  every(cycle: 4) { it.reverse }                   # e4 g4, a4, g4 b4 d5
  sometimes(chance: 0.3).peek(at: 1, of: 3).plus(12)
end
play :d5
```

Its changes are those of any `play`, but here `it` is the list of its plays. Each one moves as if it was a note, after doing its
own changes. You can also work with the list:

```ruby
play riff do |plays|
  first, *others = plays
  [first.reverse, *others.map { |one| one.plus(12) }]   # d5 b4 g4, a5, e5 g5
end
```

`reverse`, `rotate`, `shuffle`, `take` and `drop` also work on one of the plays, and change the notes in it.

With `:each`, a change is for each of its plays on its own, as around plays:

```ruby
low = phrase do
  play :c3, :e3
  play :g3, :b3
end

play(low).reverse(:each)                         # e3 c3, b3 g3
play(low).peek(at: 2, of: 2).plus(12, :each)     # c3 e4, g3 b4
play(low) { it.reverse(:each) }                  # the same as the first one
```

`play(low).palindrome` goes forwards and then all of it backwards, in the same cycle: `c3 e3 g3 b3 b3 g3 e3 c3`. To have it
in two: `play(low).palindrome.expand(2)`.

A phrase can be played many times, with other changes, in another `cycle` or with another `synth` around its `play`. Its
`shuffle` gives the same melody in all of them. It goes alone in its `play`, and it can have patterns with a block, such as
`alternate`, and up to 6 phrases inside each other, but no cycles or synths. For a slow part and a fast one at the same time, play a phrase in each
of two cycles:

```ruby
low = phrase { play :c3, :e3; play :g3, :b3 }
high = phrase { play :c5; play :e5 }

cycle { expand(2) { play(low) { it.reverse } } }
cycle { play high }
```

In a block, `alternate`, `choose` and `stack` take the whole list in brackets, changed in different ways. In `maybe`, each
note plays or is silent:

```ruby
play(scale(:a3, :minor_pentatonic))
  .every(cycle: 4, at: 4) { alternate(it.reverse, it.up(2)) } # one of them each time, and the other one the next
  .sometimes { choose(it.shuffle, it * 2) }                   # one of them, at random
  .peek(at: 2, of: 3) { maybe(it, chance: 0.7) }              # some of the notes in the middle are silent
```

They can also take single notes: `.map { choose(it, it + 12) }`. To do it in all the cycles, use `then`:
`.then { alternate(it, it.reverse) }`.

`choose`, `maybe` and `sometimes` give something new in each cycle, and also each time that the song loads. To keep a
random melody that you like, give its `shuffle` a seed: `play scale(:a3, :major).shuffle(seed: 30)`. It's the same each time
that the song loads, and another number is another melody. `sample(4, seed: 30)` and `rand(60..72, seed: 30)` work too.

To keep everything random in some lines, put them in a `freeze`:

```ruby
freeze seed: 30 do
  play choose(:c4, :e4, :g4), choose(:c4, :e4, :g4), maybe(:b4)
end
```

| Option | What it does |
| --- | --- |
| `seed: 30` | The number of the melody. The same number always gives the same one, even after closing the page. Try others until you like one. Normally 1 |
| `cycles: 4` | How many random cycles it makes before it repeats them. Normally 1, so all the cycles are the same |

It freezes everything random in its block, also `shuffle`, `sample`, `rand` and the option `maybe` of a `cycle`. The rest goes on: an `alternate` in it still takes turns. `sometimes` decides once in each cycle if it plays,
so with `cycles: 1` it always plays or never does. Give it more: `freeze seed: 30, cycles: 8 do`.

A seed gives the same melody as long as the block has the same random things, in the same order. Like `fx`, it can
go around lines, cycles and synths, and each line is still a part of its cycle.

`play` takes three options:

| Option | What it does |
| --- | --- |
| `sustain: 0.5` | How much of its time each note sounds for. 1 is until the next note, and 2 goes on under it |
| `attack: 100` | How slowly it comes in |
| `release: 100` | How long it rings after its end |

`cycle` takes them too, for all its notes, and `synth` takes `attack` and `release`. The closest one to the note
counts. The numbers for `attack` and `release` are SunVox's, so each synth has its own limits and the same number can
last longer on another synth. The drums have neither. On some synths, `synth` also has a `sustain`, which is
SunVox's: on or off.

### Positions in a scale

In a `scale` block, the numbers are positions: 1 is the first note of the scale, 2 is the second one, and so on. For one
`play`, give it the scale:

```ruby
scale(:c4, :major) do
  play 1, 2, 3       # c4 d4 e4
  play 5, [6, 8]     # g4, and then a4 c5 in its half
  play stack(1, 3, 5), rand(1..8) # a chord, and a random note of the scale
end

play 1, 2, 3, scale: [:a3, :minor]
```

After the last note it goes on an octave higher, so in a major scale 8 is the first one again. `-1` is the note just below
the first one, and `0` is silence, as always. Notes with a name, such as `:fs4`, stay as they are, and so do drums.

`up` and `down` move along the scale, without its name. `plus` and `minus` move by semitones, so they can leave it:

```ruby
scale(:c4, :major) do
  play(1, 2, 3).up(1)    # d4 e4 f4
  play(1, 2, 3).plus(1)  # cs4 ds4 f4
  play(1, 2, 3).plus(12) # an octave higher: c5 d5 e5
end
```

Before they are played, the numbers are only numbers: `play [1, 2].map { |step| step + 1 }` is `play 2, 3`.

A phrase can play in several scales:

```ruby
riff = phrase { play 1, 3, 5, 8 }

scale(:c4, :major) { play riff }
scale(:a3, :minor) { play riff }
```

### Notes between the keys

A note can have decimals: `60.5` is in the middle of `:c4` and `:cs4`, a quarter tone. They also work in `it + 0.5`.

```ruby
play 60, 60.5, 61
play scale(:d4, :bayati)
play scale(:e3, :quarter_tones).first(5) # up(1) is a quarter tone here
play scale(:d4, semitones: [0, 1.5, 3, 5, 7, 8, 10]) # your own: how far each note is from the first one
```

| From | Scales |
|------|--------|
| Arabic music | `:rast`, `:bayati`, `:hijaz`, `:sikah`, `:saba`, `:iraq` |
| Turkish music | `:ussak`, `:huseyni`, `:karcigar`, `:hicaz`, `:suznak`, `:huzzam` |
| Persian music | `:shur`, `:segah`, `:homayun`, `:chahargah` |
| Instruments | `:slendro` and `:degung` (gongs of Java), `:thai`, `:balafon` (West Africa), `:koto` (Japan) |
| All the quarter tones | `:quarter_tones` |

### Cycles

A cycle is one bar that repeats. Every `play` in it takes an equal share of the time. Cycles play at the same time
as each other, so one can't go inside another.

```ruby
cycle { play :c4, :e4 }
cycle(sustain: 1) { every(cycle: 2) { play :g3 } }
```

| Option | What it does |
| --- | --- |
| `sustain: 0.5` | How much of its time each note sounds for. 1 is until the next note, and 2 goes on under it |
| `maybe: 0.5` | The chance that each note plays, from 0 to 1 |
| `punchcard: true` | Shows its notes under it while the song plays, with a line where the song is |
| `attack: 100`, `release: 100` | How its notes come in and ring, as for `play` |

`sustain`, `maybe` and `punchcard` also take `true` and `false`. To turn one on, its name is enough:
`cycle(:punchcard, sustain: 1)`. For `sustain` that is 1, and for `maybe` it is 0.5.

`synth(:drums, :punchcard)` shows all the notes of that synth in one picture, from every cycle in it.

### Synths and effects

They work like Sonic Pi's. `synth` chooses what plays the notes inside it, and `fx` sends everything
inside it through an effect.

```ruby
fx :reverb, wet: 50 do
  fx :echo, wet: 70 do
    synth :fm, m_volume: 90, volume: 60 do
      play scale(:e4, :minor_pentatonic)
    end
  end

  synth(:analog) { play :e2 }
end
```

Some settings are a choice, and have SunVox's own names for it. Their numbers work too, and what is only on or off
takes `true` and `false`. The editor suggests them all:

```ruby
synth(:generator, waveform: :saw) { play :c4 }  # the same as waveform: 1
fx(:filter, type: :hp, freq: 800) { play :c4 }
fx(:reverb, freeze: true) { play :c4 }
fx(:reverb, :freeze) { play :c4 }               # the same: what is on or off needs only its name
```

The sound goes from the inside out: the `:fm` synth goes to the echo and then to the reverb. The `:analog` synth goes
to the same reverb, but not to the echo.

One `fx` can take several effects. It is the same as nesting them, so the last one comes first:

```ruby
fx :reverb, :echo do
  synth(:fm) { play :c4 } # to the echo, and then to the reverb
end

fx :reverb, echo: { wet: 70 }, filter: { freq: 1800 } do # some with settings
  synth(:fm) { play :c4 }
end
```

Effects for one synth can go in its `fx`. The sound goes through them from left to right, and then to any `fx`
around it:

```ruby
synth(:fm, fx: :reverb) { play :c4 }
synth(:fm, fx: [:distortion, :reverb]) { play :c4 } # to the distortion, and then to the reverb
synth(:fm, fx: { distortion: { power: 40 }, reverb: { wet: 50 } }) { play :c4 }
```

In both, the effect written closest to the synth comes first. To share one effect between synths, use `fx`.

- Settings go after the name. A synth's `volume` is in percent, from 0 to 400.
- Each `synth` has its own bar, like a `cycle`. `fx` only changes the sound.
- Before a `{`, the name needs brackets: `synth(:fm) { play :c4 }`.

- **Synths:** `analog`, `drums`, `fm`, `fmx`, `generator`, `kicker`, `spectra_voice`
- **Effects:** `amplifier`, `compressor`, `dc_blocker`, `delay`, `distortion`, `echo`, `eq`, `filter`, `filter_pro`,
  `flanger`, `lfo`, `pitch_shifter`, `reverb`, `vibrato`, `vocal_filter`, `wave_shaper`
- **Drums:** `:kick`, `:tom`, `:hat`, `:open_hat`, `:snare`

Every setting, with its limits, is listed in [catalog.rb](lib/negasonic/sunvox/catalog.rb).

### Sliders

Any number can have a slider. Moving it writes the number in the code, and changes the song while it plays, with the same
random notes:

```ruby
play steps(:c4, :e4, :g4, of: slider(2))
fx(:reverb, wet: slider(80)) { play :c4 }
```

It goes from the lowest to the highest number that the setting can have: `wet` is from 0 to 256, and `chance` moves smoothly
from 0 to 1. What has no limit, such as the `of` of `steps`, goes from 1 to 16. It can also have limits of its own:
`slider(2, 1..32)`. With a decimal, as in `slider(1.5)`, it moves smoothly.

## Coming from the first Negasonic

This is a rewrite. The first version used Opal and Tone.js, and it is still in this repository's history. The synths
and effects are different now, and `synth` and `fx` replace `with_instrument`, so old songs need changes.
`part` and `pattern` don't exist yet.

## Development

    $ bundle install
    $ bundle exec rake

This runs the tests and RuboCop. It needs Node.js for the audio tests.

The page runs `browser/ruby.wasm`, which has mruby and everything in `lib/`. GitHub builds it after each push to master, and
then publishes the page. To try a change on your computer, build it there: see [mruby/README.md](mruby/README.md).

## License

[MIT](LICENSE.txt). The scales and chords come from [Sonic Pi](https://sonic-pi.net), SunVox has
[its own licenses](ext/license), and [mruby](https://github.com/mruby/mruby/blob/master/LICENSE) is MIT too.
