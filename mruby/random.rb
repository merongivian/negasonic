# The same random numbers as Ruby, so that a song with a seed sounds the same. mruby's own are others, and it only takes
# small seeds.
Object.send(:remove_const, :Random)
class Random
  WORD = 0xffffffff

  def self.new_seed = (Time.now.to_f * 1_000_000).to_i

  attr_reader :seed

  def initialize(seed = Random.new_seed)
    @seed = seed
    @twister = Twister.new(words(seed.abs))
  end

  def rand(limit = nil)
    case limit
    when nil then @twister.decimal(false)
    when Float then @twister.decimal(false) * limit
    when Range then within(limit)
    else up_to(limit - 1)
    end
  end

  # A whole number from 0 to the limit. It tries again if one is too big, like Ruby, because that uses up numbers.
  def up_to(limit)
    return 0 if limit.zero?

    limits = words(limit).reverse
    loop do
      made = try(limits)
      return made if made <= limit
    end
  end

  private

  def words(number)
    made = [number & WORD]
    made << (number & WORD) while (number >>= 32).positive?
    made
  end

  # One word after another, until it's clear that it's too big.
  def try(limits)
    made = top = 0
    limits.each_with_index do |limit, place|
      mask = place.zero? ? (1 << limit.bit_length) - 1 : WORD
      made = (made << 32) | (@twister.whole & mask)
      top = (top << 32) | limit
      return made << (32 * (limits.size - place)) if made > top
    end
    made
  end

  def within(range)
    low = range.begin
    size = range.end - low
    return low + (@twister.decimal(!range.exclude_end?) * size) if size.is_a?(Float)

    low + up_to(range.exclude_end? ? size - 1 : size)
  end
end

module Kernel
  $random = Random.new

  def srand(seed = Random.new_seed)
    before = $random.seed
    $random = Random.new(seed)
    before
  end

  def rand(limit = nil)
    return empty_range?(limit) ? nil : $random.rand(limit) if limit.is_a?(Range)

    limit = limit.to_i.abs
    $random.rand(limit.zero? ? nil : limit)
  end

  def empty_range?(range)
    size = range.end - range.begin
    size.negative? || (size.zero? && range.exclude_end?)
  end
end

class Array
  FEW = 10

  def shuffle(random: $random) = dup.shuffle!(random: random)

  def shuffle!(random: $random)
    (size - 1).downto(1) do |last|
      other = random.up_to(last)
      self[last], self[other] = self[other], self[last]
    end
    self
  end

  def sample(count = nil, random: $random)
    return empty? ? nil : self[random.up_to(size - 1)] unless count

    rest = dup
    count = [count, size].min
    return Array.new(count) { rest.delete_at(random.up_to(rest.size - 1)) } if count <= FEW

    count.times do |place|
      other = place + random.up_to(size - 1 - place)
      rest[place], rest[other] = rest[other], rest[place]
    end
    rest.first(count)
  end
end
