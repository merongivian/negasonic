# frozen_string_literal: true

require "test_helper"

# Whether a new line needs an `end` after it. | is the cursor.
class MissingEndTest < Minitest::Test
  def here?(code) = Negasonic::Editor::MissingEnd.new(*code.split("|", 2)).here?

  def test_lines_that_open_a_block
    ["with_synth :fm do|", "cycle(every: 2) do|\nplay :c4", "if rand > 0.5|", "x = if true|", "while true do|",
     "case 1|", "def hit|", "4.times do # four|"].each { |code| assert here?(code), code }
  end

  def test_a_block_that_takes_a_value
    assert Negasonic::Editor::MissingEnd.new("notes.each do |note|", "").here?
  end

  def test_a_call_on_several_lines
    assert here?("with_fx reverb: { wet: 50 },\n  echo: { wet: 70 } do|")
    assert here?("with_fx reverb: {\n  wet: 50\n} do|")
  end

  def test_lines_that_do_not_open_one
    ["|", "play :c4|", "play :c4 if rand > 0.5|", "def hit = 1|", "cycle { play :c4 }|", "# do|",
     "puts 'do|'", "if 1 then 2 end|"]
      .each { |code| refute here?(code), code }
  end

  def test_a_block_that_has_its_end
    refute here?("with_synth :fm do|\nend")
    refute here?("with_synth :fm do|\n  cycle do\n    play :c4\n  end\nend\ncycle do\nend")
  end

  # The indentation doesn't matter: Ruby would give the only `end` to the inner block.
  def test_a_block_inside_another
    assert here?("with_synth :fm do\n  cycle do|\nend")
    assert here?("with_synth :fm do\ncycle do|\nend")
  end

  def test_other_lines_of_a_block_without_its_end
    ["play :c4|", "|", "else|"].each { |line| refute here?("if true\n#{line}"), line }
  end

  def test_a_mistake_somewhere_else
    assert here?("play :c4,, :e4\ncycle do|")
    assert here?("cycle do|\nplay scale(:c4,\n")
  end

  def test_it_does_not_run_the_code
    assert here?("raise 'ran'\nBEGIN { raise 'ran' }\ncycle do|")
  end
end
