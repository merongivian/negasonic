# frozen_string_literal: true

require "minitest/autorun"
require "json"
require "open3"
require "tempfile"

# The hook that refuses Ruby edits until the matching conventions have been read.
class RequireConventionsTest < Minitest::Test
  HOOK = File.expand_path("../../.claude/hooks/require_conventions.rb", __dir__)
  RUBY_SKILL = { type: "assistant",
                 message: { content: [{ type: "tool_use", name: "Skill",
                                        input: { skill: "ruby-conventions" } }] } }.freeze
  TYPED_SKILL = { type: "user", message: { content: "<command-name>/ruby-conventions</command-name>" } }.freeze
  SUMMARY = { type: "system", subtype: "compact_boundary" }.freeze

  def run_hook(tool, input, transcript: [])
    Tempfile.create("transcript") do |file|
      file.write(transcript.map { |entry| "#{JSON.generate(entry)}\n" }.join)
      file.flush
      event = { tool_name: tool, tool_input: input, transcript_path: file.path }
      _, message, status = Open3.capture3(RbConfig.ruby, HOOK, stdin_data: JSON.generate(event))
      [status.exitstatus, message]
    end
  end

  def assert_blocked(skill, tool, input, **)
    code, message = run_hook(tool, input, **)

    assert_equal 2, code, input
    assert_includes message, "Skill(skill: \"#{skill}\")"
  end

  def assert_allowed(tool, input, **)
    code, message = run_hook(tool, input, **)

    assert_equal 0, code, "#{input} #{message}"
  end

  def test_blocks_ruby_edits_until_the_skill_is_loaded
    edit = { file_path: "/app/lib/negasonic/dsl/song.rb" }

    assert_blocked "ruby-conventions", "Edit", edit
    assert_allowed "Edit", edit, transcript: [RUBY_SKILL]
    assert_allowed "Edit", edit, transcript: [TYPED_SKILL]
  end

  def test_tests_have_their_own_conventions
    assert_blocked "ruby-testing-conventions", "Write", { file_path: "/app/test/dsl/song_test.rb" },
                   transcript: [RUBY_SKILL]
  end

  def test_the_skill_must_be_read_again_after_a_summary
    edit = { file_path: "/app/lib/a.rb" }

    assert_blocked "ruby-conventions", "Edit", edit, transcript: [RUBY_SKILL, SUMMARY]
    assert_allowed "Edit", edit, transcript: [SUMMARY, RUBY_SKILL]
  end

  def test_blocks_shell_commands_that_write_ruby
    ["cat > lib/a.rb <<'E'", "cat >| lib/a.rb", "echo hi >> lib/a.rb", "echo hi | tee lib/a.rb",
     "sed -i '' 's/a/b/' lib/a.rb",
     "python3 - <<'E'\nopen('lib/a.rb','w').write(s)\nE"].each do |command|
      assert_blocked "ruby-conventions", "Bash", { command: command }
    end
  end

  def test_allows_shell_commands_that_only_read_ruby
    ["cat lib/a.rb", "ruby lib/a.rb > out.txt", "grep -n foo lib/a.rb 2>/dev/null",
     "bundle exec rubocop lib/a.rb"].each do |command|
      assert_allowed "Bash", { command: command }
    end
  end

  def test_ignores_other_files
    assert_allowed "Edit", { file_path: "/app/browser/main.js" }
    assert_allowed "Write", { file_path: "/app/README.md" }
  end
end
