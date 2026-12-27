# frozen_string_literal: true

require "json"

# Runs before Claude changes a file. It refuses changes to Ruby files until the matching
# conventions skill has been loaded in this conversation.
#
# The idea comes from superpowers-rails: https://github.com/fryga-io/superpowers-rails
class RequireConventions
  BLOCK = 2
  RUBY_FILE = %r{[\w./~-]+\.rb}
  SHELL_WRITES = [
    /(?:>>?\|?|\btee(?:\s+-a)?)\s*["']?(#{RUBY_FILE})/,
    /\bsed\s+-i.*?(#{RUBY_FILE})/,
    /\bopen\(\s*f?["'](#{RUBY_FILE})["']\s*,\s*["'][wa]/,
    /\bFile\.write\(\s*["'](#{RUBY_FILE})/
  ].freeze

  def initialize(event)
    @input = event.fetch("tool_input", {})
    @transcript_path = event["transcript_path"].to_s
  end

  def call
    missing = changed_files.map { |file| skill_for(file) }.uniq.reject { |skill| loaded?(skill) }
    return if missing.empty?

    warn(message(missing))
    exit(BLOCK)
  end

  private

  def changed_files
    return [@input["file_path"]].grep(/\.rb\z/) if @input["file_path"]

    SHELL_WRITES.flat_map { |write| @input["command"].to_s.scan(write).flatten }
  end

  def skill_for(file)
    file.match?(%r{(?:\A|/)test/}) ? "ruby-testing-conventions" : "ruby-conventions"
  end

  def loaded?(skill)
    transcript.match?(%r{"skill":\s*"#{skill}"|<command-name>/#{skill}<})
  end

  # Only what Claude can still see: everything since the conversation was last summarized.
  def transcript
    return "" unless File.exist?(@transcript_path)

    @transcript ||= File.read(@transcript_path).split('"compact_boundary"').last.to_s
  end

  def message(skills)
    <<~TEXT
      BLOCKED: read the conventions before changing Ruby files.

      STOP. Do not immediately retry your edit.
      1. Load: #{skills.map { |skill| "Skill(skill: \"#{skill}\")" }.join(' and ')}
      2. Read the conventions carefully
      3. Reconsider whether your planned change follows them
      4. Adjust it if needed, then make the change
    TEXT
  end
end

RequireConventions.new(JSON.parse($stdin.read)).call
