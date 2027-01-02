# frozen_string_literal: true

# What a song gives, as text: the messages for SunVox in its first cycles, the highlighted code, the sliders, the
# punchcard, or its mistake. Both Rubies run this, with the same first seed.
module Played
  def self.by(code)
    engine = Negasonic::Engine.new
    result = engine.run(code) { 0.0 }
    return "line #{result[:line]}: #{result[:error]}" unless result[:ok]

    messages = result[:messages] + later(engine, result[:startsAt])
    shown([result[:sliders], result[:punchcard], with_places(messages, result[:places])])
  end

  def self.later(engine, start) = (0..3).flat_map { |cycle| engine.tick(start + (cycle * 2) - 0.4) }

  # Each Ruby can number the places in another order.
  def self.with_places(messages, places)
    messages.map { |one| one[:written] ? { **one, written: one[:written].map { |number| places[number] }.sort } : one }
  end

  def self.shown(value)
    case value
    when Array then "[#{value.map { |one| shown(one) }.join(', ')}]"
    when Hash then "{#{value.map { |key, one| "#{key}: #{shown(one)}" }.join(', ')}}"
    when Float, Rational then value.to_f.round(6).to_s
    else value.to_s
    end
  end
end

def Random.new_seed = 246_813_579
