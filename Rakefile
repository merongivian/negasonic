# frozen_string_literal: true

require "bundler/gem_tasks"
require "erb"
require "rake/testtask"

Rake::TestTask.new(:test) do |t|
  t.libs << "test"
  t.libs << "lib"
  t.test_files = FileList["test/**/*_test.rb"]
end

require "rubocop/rake_task"

RuboCop::RakeTask.new

desc "Check that the page's Ruby gives the same as Ruby, once it's built"
task(:mruby) { ruby "-Ilib", "-Itest", "test/mruby/same_as_ruby.rb" }

desc "Put the songs in examples/ into the README's links"
task :example_links do
  readme = File.read("README.md")
  Dir["examples/*.rb"].each do |path|
    title = File.basename(path, ".rb").tr("_", " ").capitalize
    link = "https://merongivian.github.io/negasonic/browser/#code=#{ERB::Util.url_encode(File.read(path))}"
    readme.sub!(/^- \[#{title}\]\([^)]*\)/, "- [#{title}](#{link})")
  end
  File.write("README.md", readme)
end

task default: %i[test rubocop]
