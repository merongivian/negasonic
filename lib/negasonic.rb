# frozen_string_literal: true

# Live coding with the original Negasonic's API and SunVox's synths and effects. dsl/ is what a song can use.
# It has no dependencies, so it runs in the browser too. browser/main.js loads the files listed here.
require_relative "negasonic/version"
require_relative "negasonic/song_error"
require_relative "negasonic/sunvox_module"
require_relative "negasonic/synth"
require_relative "negasonic/device"
require_relative "negasonic/catalog"
require_relative "negasonic/dsl/notes/wrapping_array"
require_relative "negasonic/dsl/notes/note"
require_relative "negasonic/dsl/notes/scale"
require_relative "negasonic/dsl/notes/chord"
require_relative "negasonic/dsl/notes/generation"
require_relative "negasonic/dsl/effects_set"
require_relative "negasonic/dsl/scales"
require_relative "negasonic/dsl/cycle"
require_relative "negasonic/dsl/instrument"
require_relative "negasonic/dsl/song"
require_relative "negasonic/song_reader"
require_relative "negasonic/chain"
require_relative "negasonic/rack"
require_relative "negasonic/engine"
