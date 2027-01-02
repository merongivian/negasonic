# What the page needs from Ruby, besides Negasonic. See browser/main.js.
module JSON
  ESCAPED = { '"' => '\"', "\\" => "\\\\", "\n" => '\n', "\t" => '\t', "\r" => '\r' }

  def self.generate(value)
    case value
    when Hash then "{#{value.map { |key, one| "#{text(key.to_s)}:#{generate(one)}" }.join(",")}}"
    when Array then "[#{value.map { |one| generate(one) }.join(",")}]"
    when nil then "null"
    when Integer, Float, true, false then value.to_s
    else text(value.to_s)
    end
  end

  def self.text(value)
    escaped = value.gsub(/["\\\x00-\x1f]/) { |one| ESCAPED[one] || "\\u#{one.ord.to_s(16).rjust(4, "0")}" }
    "\"#{escaped}\""
  end
end

ENGINE = Negasonic::Engine.new
