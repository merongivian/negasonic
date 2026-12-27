# frozen_string_literal: true

require "json"
require "open3"

# Runs when Claude is about to finish. If RuboCop finds problems, Claude has to fix them first.
exit if JSON.parse($stdin.read)["stop_hook_active"] # it has already been asked once

output, status = Open3.capture2e("bundle", "exec", "rubocop", "--format", "simple")
exit if status.success?

warn("RuboCop found problems. Fix them before finishing:\n\n#{output.lines.last(40).join}")
exit(2)
