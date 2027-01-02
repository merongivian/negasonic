# What Negasonic uses of Ruby and mruby doesn't have. Loaded before it.
module Kernel
  # Read only when it's needed, because there are many, and few are asked.
  class Location
    def initialize(text)
      @text = text
    end

    def path = @text.start_with?("song:") ? "song" : ""
    def lineno = @text.split(":")[1].to_i
    def base_label = @text.split(":", 3)[2].to_s.sub("in ", "").split(/[#.]/).last.to_s
  end

  def caller_locations(start = 1, length = nil)
    places = caller(start + 1) || []
    places = places.first(length) if length
    places.map { |text| Location.new(text) }
  end
end

class Module
  def private_constant(*) = nil
  def private_class_method(*) = nil
end

class Random
  def self.new_seed = (Time.now.to_f * 1_000_000).to_i
end

class Float
  # The simplest fraction that is this number.
  def rationalize
    low, high = [self, self].map(&:to_r)
    text = to_s
    return to_r if text.include?("e")

    whole, part = text.split(".")
    exact = Rational(whole.to_i.abs * (10**part.size) + part.to_i, 10**part.size)
    half = Rational(1, 2 * (10**part.size))
    found = Float.simplest(exact - half, exact + half)
    found = exact unless found.to_f == abs
    negative? ? -found : found
  end

  def self.simplest(low, high)
    whole = low.floor
    return Rational(whole, 1) if whole == low
    return Rational(whole + 1, 1) if whole + 1 < high

    whole + (1 / simplest(1 / (high - whole), 1 / (low - whole)))
  end
end

class Integer
  def rationalize = to_r
end

module Enumerable
  def slice_after
    slices = [[]]
    each do |one|
      slices.last << one
      slices << [] if yield(one)
    end
    slices.reject(&:empty?)
  end

  def slice_before
    slices = []
    each { |one| slices.empty? || yield(one) ? slices << [one] : slices.last << one }
    slices
  end
end

class Exception
  def detailed_message(**) = "#{message} (#{self.class})"
end

class SimpleDelegator < BasicObject
  def initialize(object)
    @delegate_sd_obj = object
  end

  def __getobj__ = @delegate_sd_obj
  def method_missing(name, *, **, &) = @delegate_sd_obj.__send__(name, *, **, &)
  def respond_to_missing?(name, all = false) = @delegate_sd_obj.respond_to?(name, all)
end

# A hash that tells its keys apart by object, and not by what they are.
class IdentityHash
  def initialize(default)
    @default = default
    @pairs = {}
  end

  def [](key) = @pairs.fetch(key.__id__) { return @default }.last
  def []=(key, value)
    @pairs[key.__id__] = [key, value]
  end

  def key(value) = @pairs.values.find { |_, one| one == value }&.first
  def keys = @pairs.values.map(&:first)
  def values = @pairs.values.map(&:last)
  def size = @pairs.size
  def delete(key) = @pairs.delete(key.__id__)&.last
  def merge!(other)
    other.keys.each { |key| self[key] = other[key] }
    self
  end
end

class Hash
  def compare_by_identity = IdentityHash.new(default)
end

class SystemExit < Exception
end

module Kernel
  def exit(*) = raise(SystemExit, "exit")
end

class Rational
  def floor = numerator.div(denominator)
  def ceil = -(-self).floor
  def truncate = negative? ? ceil : floor
  def div(other) = (self / other).floor
  def %(other) = self - (other * div(other))
  def divmod(other) = [div(other), self % other]

  def round(digits = 0)
    return to_f.round(digits) if digits.positive?

    negative? ? -(-self + Rational(1, 2)).floor : (self + Rational(1, 2)).floor
  end
end

class Exception
  def backtrace_locations = backtrace
end

module Enumerable
  alias min_by_one min_by
  def min_by(count = nil, &) = count ? sort_by(&).first(count) : min_by_one(&)
end

module Enumerable
  alias reduce_with reduce
  # A start of nil is a start too.
  def reduce(*start, &block)
    return reduce_with(*start, &block) unless start == [nil] && block

    made = nil
    each { |one| made = block.call(made, one) }
    made
  end
end
