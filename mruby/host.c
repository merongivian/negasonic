// Negasonic in mruby, for a page: start() once, and then ask(code), which gives back a string.
#include <emscripten.h>
#include <mruby.h>
#include <mruby/compile.h>
#include <mruby/irep.h>
#include <mruby/string.h>
#include <mruby/variable.h>

extern const uint8_t negasonic_code[];
static mrb_state *mrb;

void init_tree(mrb_state *mrb);
void init_random(mrb_state *mrb);

// Page.now: the page's clock, in seconds. It counts while Ruby works.
static mrb_value now(mrb_state *mrb, mrb_value self) { return mrb_float_value(mrb, emscripten_get_now() / 1000); }

EMSCRIPTEN_KEEPALIVE int start(void)
{
  mrb = mrb_open();
  if (!mrb) return 1;
  init_tree(mrb);
  init_random(mrb);
  mrb_define_module_function(mrb, mrb_define_module(mrb, "Page"), "now", now, MRB_ARGS_NONE());
  mrb_load_irep(mrb, negasonic_code);
  if (mrb->exc) { mrb_print_error(mrb); return 2; }
  return 0;
}

EMSCRIPTEN_KEEPALIVE const char *ask(const char *code)
{
  int arena = mrb_gc_arena_save(mrb);
  mrb_value made = mrb_load_string(mrb, code);
  if (mrb->exc) {
    made = mrb_inspect(mrb, mrb_obj_value(mrb->exc));
    mrb->exc = NULL;
  }
  mrb_gv_set(mrb, mrb_intern_lit(mrb, "$answer"), made);
  mrb_gc_arena_restore(mrb, arena);
  return mrb_string_cstr(mrb, mrb_obj_as_string(mrb, made));
}
