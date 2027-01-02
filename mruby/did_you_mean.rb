# Mistakes with their "Did you mean?", like Ruby's. DidYouMean::SpellChecker is Ruby's own: build.sh adds it.
class NameError
  attr_accessor :receiver, :names

  def detailed_message(**) = super + DidYouMean.message(name, names)
end

class KeyError
  attr_accessor :key, :keys

  def detailed_message(**) = super + DidYouMean.message(key, keys, &:inspect)
end

module DidYouMean
  WORDS = %i[alias case def defined? elsif end ensure for rescue super undef unless until when while yield].freeze
  WORDS_ALONE = %i[BEGIN END and begin break class else false module next nil not redo retry return self then true
                   __LINE__ __FILE__ __ENCODING__].freeze

  def self.message(name, names)
    found = SpellChecker.new(dictionary: names.to_a).correct(name)
    found = found.map { |one| yield one } if block_given?
    found.empty? ? "" : "\nDid you mean?  #{found.join("\n               ")}"
  end
end

class Hash
  def fetch(key, *other)
    return self[key] if key?(key)
    return yield(key) if block_given?
    return other.first if other.any?

    error = KeyError.new("key not found: #{key.inspect}")
    error.key = key
    error.keys = keys
    raise error
  end
end

class Integer
  def [](place) = (self >> place) & 1
end

class String
  def each_codepoint(&) = codepoints.each(&)
end

class Module
  def const_missing(name) = raise(NameError.new("uninitialized constant #{name}", name))
end

class Object
  # `locals` are the song's variables, if the name was written alone, like one of them. See tree.c.
  def method_missing(name, *given)
    locals = SongSyntax.locals if given.empty?
    kind, what = locals ? [NameError, "local variable or method"] : [NoMethodError, "method"]
    error = kind.new("undefined #{what} '#{name}' for #{described}", name)
    error.receiver = self
    words = locals ? [*DidYouMean::WORDS, *DidYouMean::WORDS_ALONE, *locals] : DidYouMean::WORDS
    error.names = words + methods.reject { |one| one.to_s.end_with?("=") }
    raise error
  end

  private

  def described
    case self
    when nil, true, false then inspect
    when Module then "#{self.class.name.downcase} #{self}"
    else "an instance of #{self.class}"
    end
  end
end
