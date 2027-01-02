# What Negasonic uses of Ruby and mruby doesn't have. Loaded before it.
module Kernel
  # `call` is which call of its block it is, and `blocks` are those around it. See tree.c.
  class Location
    def initialize(line, name, call, blocks)
      @line = line
      @name = name
      @call = call
      @blocks = blocks
    end

    attr_reader :call, :blocks

    def path = @line ? "song" : ""
    def lineno = @line
    def base_label = @name.to_s
    def to_s = @line ? "song:#{@line}:in '#{@name}'" : "in '#{@name}'"
  end

  def caller_locations(start = 1, length = nil)
    places = SongSyntax.stack.drop(start + 1)
    places = places.first(length) if length
    places.map { |line, name, call, blocks| Location.new(line, name, call, blocks) }
  end
end

class Module
  def private_constant(*) = nil
  def private_class_method(*) = nil
end

class Float
  # The simplest fraction that is this number, found like Ruby does: between the numbers half a step below and above it.
  def rationalize
    return -(-self).rationalize if negative?

    part, power = Math.frexp(self)
    digits = (part * (2**53)).to_i
    return Rational(digits * (2**(power - 53)), 1) if power >= 53

    size = 2**(54 - power)
    Rational(*Float.simplest((digits * 2) - 1, size, (digits * 2) + 1, size))
  end

  # Between low / low_size and high / high_size.
  def self.simplest(low, low_size, high, high_size)
    whole = -(-low).div(low_size)
    return [whole, 1] if whole * high_size < high

    over, under = simplest(high_size, high - ((whole - 1) * high_size), low_size, low - ((whole - 1) * low_size))
    [((whole - 1) * over) + under, over]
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
  def detailed_message(**) = is_a?(SyntaxError) ? message : "#{message} (#{self.class})"
end

class SimpleDelegator < BasicObject
  def initialize(object)
    @delegate_sd_obj = object
  end

  def __getobj__ = @delegate_sd_obj
  def ==(other) = other.equal?(self) || @delegate_sd_obj == other
  def eql?(other) = other.equal?(self) || other.eql?(@delegate_sd_obj)
  def !=(other) = !(self == other)
  def ! = !@delegate_sd_obj
  def is_a?(type) = type === self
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

# `in [a, b]` asks everything for these, and nil means that it doesn't fit.
class Object
  def deconstruct = nil
  def deconstruct_keys(_) = nil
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

module RubyVM
  module InstructionSequence
    def self.compile(code) = AbstractSyntaxTree.parse(code)
  end
end

# Ruby's own syntax tree, made from Prism's. Only with what Negasonic reads in it.
module RubyVM
  module AbstractSyntaxTree
    class Node
      attr_reader :type, :children, :node_id, :first_lineno, :first_column, :last_lineno, :last_column, :call_id

      def initialize(type, place, children, call_id = nil)
        @type = type
        @first_lineno, @first_column, @last_lineno, @last_column = place
        @children = children
        @call_id = call_id
        @node_id = __id__
      end
    end

    def self.parse(code)
      tree, mistakes = SongSyntax.parse(code)
      raise SyntaxError, in_words(mistakes, code.lines) if mistakes.any?

      Reader.new.read(tree)
    end

    # Like Ruby: each line of code, with an arrow and the reason under it.
    def self.in_words(mistakes, lines)
      shown = mistakes.sort_by { |line, column, *| [line, column] }.map do |line, column, size, reason|
        before = "> #{line} | "
        "#{before}#{lines[line - 1].to_s.chomp}\n#{" " * (before.size - 2)}| #{" " * column}^#{"~" * [size - 1, 0].max} #{reason}"
      end
      shown.join("\n")
    end

    # A call's number is its name, how many of that name come before it in its block, and the blocks around it.
    class Reader
      VALUES = { symbol: :SYM, string: :STR, integer: :INTEGER, float: :FLOAT, local: :DVAR }.freeze

      def initialize
        @blocks = []
        @inside = [0]
        @counts = [Hash.new(0)]
      end

      def read(node)
        return unless node

        kind, line, column, last_line, last_column, value, parts = node
        place = [line, column, last_line, last_column]
        return Node.new(VALUES[kind], place, [value]) if VALUES.key?(kind)

        case kind
        when :call, :parens, :operator, :dot then read_call(kind, place, value, parts)
        when :arguments then read_list(place, parts, parts.any? { |one| one.first == :splat } ? :ARGSCAT : :LIST)
        when :array then read_list(place, parts, :LIST)
        when :hash then Node.new(:HASH, place, [parts.empty? ? nil : Node.new(:LIST, place, [*read_pairs(parts), nil])])
        when :if, :unless then Node.new(kind == :if ? :IF : :UNLESS, place, parts.map { |one| read(one) })
        when :range then Node.new(value ? :DOT3 : :DOT2, place, parts.map { |one| read(one) })
        when :inside then read(parts.first)
        when :statements then parts.size == 1 ? read(parts.first) : Node.new(:BLOCK, place, parts.map { |one| read(one) })
        when :block then Node.new(:SCOPE, place, [value || [], value && read(parts.first) || value, read(parts.last)])
        when :scope then inside_block { Node.new(:SCOPE, place, [nil, nil, *parts.map { |one| read(one) }]) }
        else Node.new(:OTHER, place, (parts || []).map { |one| read(one) })
        end
      end

      private

      def read_list(place, parts, kind)
        Node.new(parts.empty? ? :ZLIST : kind, place, [*parts.map { |one| read(one) }, nil])
      end

      def read_pairs(parts)
        parts.flat_map { |one| one.first == :assoc ? one.last.map { |part| read(part) } : [nil, read(one)] }
      end

      def read_call(kind, place, name, (receiver, arguments, block))
        receiver = read(receiver)
        arguments = read(arguments)
        with_block = block && block.first == :block
        other = read(block) if block && !with_block
        body = inside_block { read(block) } if with_block
        call = Node.new(type_of(kind, name, arguments || block), place,
                        [*receiver, name, *(arguments || other || [nil])], number(name))
        body ? Node.new(:ITER, [*place.first(2), body.last_lineno, body.last_column], [call, body]) : call
      end

      def type_of(kind, name, more)
        case kind
        when :dot then :CALL
        when :operator then name == :[] ? :CALL : :OPCALL
        when :parens then :FCALL
        else more ? :FCALL : :VCALL
        end
      end

      def number(name)
        count = @counts.last[name]
        @counts.last[name] += 1
        [name, count, @blocks.reverse]
      end

      def inside_block
        @blocks.push(@inside.last)
        @inside[-1] += 1
        @inside.push(0)
        @counts.push(Hash.new(0))
        yield
      ensure
        @blocks.pop
        @inside.pop
        @counts.pop
      end
    end
  end
end

# mruby rounds a fraction before it divides by it, gives a decimal for what is left, and can't divide by a number with
# many digits.
class Integer
  alias left_by %
  def %(other) = other.is_a?(Rational) ? to_r % other : left_by(other)
  def div(other) = (self / other).floor
  def divmod(other) = [div(other), self % other]
end

# The other number can be one that only works like a number, such as a WrittenNote. Ruby asks it how.
module AsksTheOther
  %i[+ - * / %].each do |name|
    define_method(name) do |other|
      next super(other) unless SimpleDelegator === other

      mine, its = other.coerce(self)
      mine.__send__(name, its)
    end
  end

  %i[== < > <= >= <=>].each do |name|
    define_method(name) { |other| super(SimpleDelegator === other ? other.__getobj__ : other) }
  end
end
Integer.prepend(AsksTheOther)
Float.prepend(AsksTheOther)

class String
  def force_encoding(*) = self
end

class Data
  def hash = [self.class, to_h.to_a].hash
end

class Range
  def cover?(other)
    return include?(other) unless other.is_a?(Range)

    last = other.exclude_end? && other.end.is_a?(Integer) ? other.end - 1 : other.end
    include?(other.begin) && (include?(last) || (other.exclude_end? && other.end == self.end))
  end

  alias minmax_of_each minmax
  def minmax(&) = block_given? || exclude_end? ? minmax_of_each(&) : [min, self.end]
end

module Kernel
  alias raise_plain raise
  def raise(*mistake, **options)
    return raise_plain(*mistake, **options) if mistake.size < 3

    kind, message, backtrace = mistake
    raise_plain(kind.new(message).tap { |error| error.set_backtrace(backtrace) })
  end
end
