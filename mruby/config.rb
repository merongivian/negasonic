# mruby for the browser, with what Negasonic needs: MRUBY_CONFIG=this rake, in mruby's own folder.
GEMS = lambda do |conf|
  conf.gembox "stdlib"
  conf.gembox "stdlib-ext"
  conf.gembox "math"
  conf.gembox "metaprog"
  conf.cc.defines << "MRB_INT64" << "MRB_UTF8_STRING" << "MRB_CALL_LEVEL_MAX=4096" << "MRB_USE_DEBUG_HOOK"
end

MRuby::Build.new("host", "build-host") do |conf|
  conf.toolchain
  GEMS.call(conf)
  conf.gem core: "mruby-bin-mruby"
  conf.gem core: "mruby-bin-mrbc"
end

MRuby::CrossBuild.new("web") do |conf|
  conf.toolchain :emscripten
  GEMS.call(conf)
  conf.cc.defines << "MRB_NO_BOXING"
  conf.cc.flags << "-O2"
end
