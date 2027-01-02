// What Negasonic needs to know about a song's text: its syntax tree, from the Prism that mruby compiles with, and which
// call of the song each part of Ruby's stack is in.
#include <mruby.h>
#include <mruby/array.h>
#include <mruby/class.h>
#include <mruby/debug.h>
#include <mruby/error.h>
#include <mruby/opcode.h>
#include <mruby/proc.h>
#include <mruby/string.h>
#include <mruby/variable.h>
#include <string.h>
#include "mrc_ccontext.h"

typedef struct {
  mrb_state *mrb;
  const pm_parser_t *parser;
  mrb_value children;
} reading;

static mrb_value read_node(reading *r, const pm_node_t *node);

static mrb_value sym(mrb_state *mrb, const char *name) { return mrb_symbol_value(mrb_intern_cstr(mrb, name)); }

static mrb_value name_of(reading *r, pm_constant_id_t id)
{
  pm_constant_t *name = pm_constant_pool_id_to_constant(&r->parser->constant_pool, id);
  return mrb_symbol_value(mrb_intern(r->mrb, (const char *)name->start, name->length));
}

static void push_place(reading *r, mrb_value to, const uint8_t *at)
{
  pm_line_column_t place = pm_newline_list_line_column(&r->parser->newline_list, at, 1);
  mrb_ary_push(r->mrb, to, mrb_fixnum_value(place.line));
  mrb_ary_push(r->mrb, to, mrb_fixnum_value(place.column));
}

static mrb_value maybe(reading *r, const void *node)
{
  return node ? read_node(r, (const pm_node_t *)node) : mrb_nil_value();
}

static mrb_value all_of(reading *r, const pm_node_list_t *nodes)
{
  mrb_value all = mrb_ary_new(r->mrb);
  for (size_t i = 0; i < nodes->size; i++) mrb_ary_push(r->mrb, all, read_node(r, nodes->nodes[i]));
  return all;
}

static bool visit(const pm_node_t *node, void *data)
{
  reading *r = (reading *)data;
  mrb_value children = r->children;
  mrb_value made = read_node(r, node);
  r->children = children;
  mrb_ary_push(r->mrb, children, made);
  return false;
}

static mrb_value children_of(reading *r, const pm_node_t *node)
{
  mrb_value outer = r->children, all = r->children = mrb_ary_new(r->mrb);
  pm_visit_child_nodes(node, visit, r);
  r->children = outer;
  return all;
}

static mrb_value integer(reading *r, const pm_integer_t *number)
{
  mrb_int value = number->values ? number->values[0] | ((mrb_int)(number->length > 1 ? number->values[1] : 0) << 32)
                                 : number->value;
  return mrb_int_value(r->mrb, number->negative ? -value : value);
}

static mrb_value params_of(reading *r, const pm_node_t *params)
{
  mrb_value names = mrb_ary_new(r->mrb);
  if (!params) return mrb_nil_value();
  if (PM_NODE_TYPE_P(params, PM_IT_PARAMETERS_NODE)) mrb_ary_push(r->mrb, names, sym(r->mrb, "it"));
  if (PM_NODE_TYPE_P(params, PM_NUMBERED_PARAMETERS_NODE)) mrb_ary_push(r->mrb, names, sym(r->mrb, "_1"));
  if (PM_NODE_TYPE_P(params, PM_BLOCK_PARAMETERS_NODE) && ((pm_block_parameters_node_t *)params)->parameters) {
    pm_node_list_t *list = &((pm_block_parameters_node_t *)params)->parameters->requireds;
    for (size_t i = 0; i < list->size; i++) {
      if (PM_NODE_TYPE_P(list->nodes[i], PM_REQUIRED_PARAMETER_NODE))
        mrb_ary_push(r->mrb, names, name_of(r, ((pm_required_parameter_node_t *)list->nodes[i])->name));
    }
  }
  return names;
}

// [kind, line, column, last line, last column, value, parts]
static mrb_value read_node(reading *r, const pm_node_t *node)
{
  mrb_state *mrb = r->mrb;
  int arena = mrb_gc_arena_save(mrb);
  mrb_value made = mrb_ary_new_capa(mrb, 7), parts = mrb_nil_value(), value = mrb_nil_value();
  const char *kind = "other";
  const uint8_t *end = node->location.end;

#define PART(one) mrb_ary_push(mrb, parts, maybe(r, one))
#define AS(type) ((const type *)node)
  switch (PM_NODE_TYPE(node)) {
  case PM_CALL_NODE: {
    const pm_call_node_t *call = AS(pm_call_node_t);
    bool block = call->block && PM_NODE_TYPE_P(call->block, PM_BLOCK_NODE);
    kind = call->receiver ? (call->call_operator_loc.start ? "dot" : "operator") : (call->opening_loc.start ? "parens" : "call");
    value = name_of(r, call->name);
    if (block) {
      end = call->closing_loc.end;
      if (!end && call->arguments) end = call->arguments->base.location.end;
      if (!end) end = call->message_loc.end;
    }
    parts = mrb_ary_new(mrb); PART(call->receiver); PART(call->arguments); PART(call->block);
    break;
  }
  case PM_ARGUMENTS_NODE: kind = "arguments"; parts = all_of(r, &AS(pm_arguments_node_t)->arguments); break;
  case PM_ARRAY_NODE: kind = "array"; parts = all_of(r, &AS(pm_array_node_t)->elements); break;
  case PM_HASH_NODE: kind = "hash"; parts = all_of(r, &AS(pm_hash_node_t)->elements); break;
  case PM_KEYWORD_HASH_NODE: kind = "hash"; parts = all_of(r, &AS(pm_keyword_hash_node_t)->elements); break;
  case PM_ASSOC_NODE: kind = "assoc"; parts = mrb_ary_new(mrb); PART(AS(pm_assoc_node_t)->key); PART(AS(pm_assoc_node_t)->value); break;
  case PM_SYMBOL_NODE: {
    const pm_string_t *text = &AS(pm_symbol_node_t)->unescaped;
    kind = "symbol"; value = mrb_symbol_value(mrb_intern(mrb, (const char *)pm_string_source(text), pm_string_length(text)));
    break;
  }
  case PM_STRING_NODE: {
    const pm_string_t *text = &AS(pm_string_node_t)->unescaped;
    kind = "string"; value = mrb_str_new(mrb, (const char *)pm_string_source(text), pm_string_length(text));
    break;
  }
  case PM_INTEGER_NODE: kind = "integer"; value = integer(r, &AS(pm_integer_node_t)->value); break;
  case PM_FLOAT_NODE: kind = "float"; value = mrb_float_value(mrb, AS(pm_float_node_t)->value); break;
  case PM_LOCAL_VARIABLE_READ_NODE: kind = "local"; value = name_of(r, AS(pm_local_variable_read_node_t)->name); break;
  case PM_IT_LOCAL_VARIABLE_READ_NODE: kind = "local"; value = sym(mrb, "it"); break;
  case PM_IF_NODE: kind = "if"; parts = mrb_ary_new(mrb); PART(AS(pm_if_node_t)->predicate); PART(AS(pm_if_node_t)->statements); PART(AS(pm_if_node_t)->subsequent); break;
  case PM_UNLESS_NODE: kind = "unless"; parts = mrb_ary_new(mrb); PART(AS(pm_unless_node_t)->predicate); PART(AS(pm_unless_node_t)->statements); PART(AS(pm_unless_node_t)->else_clause); break;
  case PM_ELSE_NODE: kind = "inside"; parts = mrb_ary_new(mrb); PART(AS(pm_else_node_t)->statements); break;
  case PM_PARENTHESES_NODE: kind = "inside"; parts = mrb_ary_new(mrb); PART(AS(pm_parentheses_node_t)->body); break;
  case PM_RANGE_NODE: kind = "range"; value = mrb_bool_value(PM_NODE_FLAG_P(node, PM_RANGE_FLAGS_EXCLUDE_END)); parts = mrb_ary_new(mrb); PART(AS(pm_range_node_t)->left); PART(AS(pm_range_node_t)->right); break;
  case PM_STATEMENTS_NODE: kind = "statements"; parts = all_of(r, &AS(pm_statements_node_t)->body); break;
  case PM_PROGRAM_NODE: kind = "block"; parts = mrb_ary_new(mrb); mrb_ary_push(mrb, parts, mrb_nil_value()); PART(AS(pm_program_node_t)->statements); break;
  case PM_BLOCK_NODE: kind = "block"; value = params_of(r, AS(pm_block_node_t)->parameters); parts = mrb_ary_new(mrb); PART(AS(pm_block_node_t)->parameters); PART(AS(pm_block_node_t)->body); break;
  case PM_BLOCK_ARGUMENT_NODE: kind = "block_argument"; parts = children_of(r, node); break;
  case PM_SPLAT_NODE: kind = "splat"; parts = children_of(r, node); break;
  case PM_LAMBDA_NODE: case PM_DEF_NODE: case PM_CLASS_NODE: case PM_MODULE_NODE: case PM_SINGLETON_CLASS_NODE:
    kind = "scope"; parts = children_of(r, node); break;
  default: parts = children_of(r, node);
  }
#undef PART
#undef AS
  mrb_ary_push(mrb, made, sym(mrb, kind));
  push_place(r, made, node->location.start);
  push_place(r, made, end);
  mrb_ary_push(mrb, made, value);
  mrb_ary_push(mrb, made, parts);
  mrb_gc_arena_restore(mrb, arena);
  mrb_gc_protect(mrb, made);
  return made;
}

// Each mistake is [line, column, size, message].
static mrb_value mistakes_in(reading *r)
{
  mrb_value all = mrb_ary_new(r->mrb);
  for (pm_list_node_t *node = r->parser->error_list.head; node; node = node->next) {
    const pm_diagnostic_t *mistake = (const pm_diagnostic_t *)node;
    mrb_value one = mrb_ary_new(r->mrb);
    push_place(r, one, mistake->location.start);
    mrb_ary_push(r->mrb, one, mrb_fixnum_value(mistake->location.end - mistake->location.start));
    mrb_ary_push(r->mrb, one, mrb_str_new_cstr(r->mrb, mistake->message));
    mrb_ary_push(r->mrb, all, one);
  }
  return all;
}

// [the tree, the syntax errors], and only one of them.
static mrb_value parse(mrb_state *mrb, mrb_value self)
{
  mrb_value code;
  mrb_get_args(mrb, "S", &code);
  mrc_ccontext *context = mrc_ccontext_new(mrb);
  pm_parser_init(context->p, (const uint8_t *)RSTRING_PTR(code), RSTRING_LEN(code), NULL);
  pm_node_t *root = pm_parse(context->p);
  reading r = { mrb, context->p, mrb_nil_value() };
  mrb_value read = mrb_ary_new(mrb), mistakes = mistakes_in(&r);
  mrb_ary_push(mrb, read, RARRAY_LEN(mistakes) ? mrb_nil_value() : read_node(&r, root));
  mrb_ary_push(mrb, read, mistakes);
  mrc_ccontext_free(context);
  return read;
}

// How long each instruction is, without and with a prefix for bigger numbers.
static const uint8_t plain[] = {
#define Z 1
#define B 2
#define BB 3
#define BBB 4
#define BS 4
#define BSS 6
#define S 3
#define W 4
#define OPCODE(_, x) x,
#include <mruby/ops.h>
#undef OPCODE
#undef Z
#undef B
#undef BB
#undef BBB
#undef BS
#undef BSS
#undef S
#undef W
};
static const uint8_t first_big[] = {
#define Z 0
#define B 1
#define BB 1
#define BBB 1
#define BS 1
#define BSS 1
#define S 0
#define W 0
#define OPCODE(_, x) x,
#include <mruby/ops.h>
#undef OPCODE
#undef B
#undef BS
#undef BSS
#define B 0
#define BS 0
#define BSS 0
};
static const uint8_t second_big[] = {
#define OPCODE(_, x) x,
#include <mruby/ops.h>
#undef OPCODE
#undef Z
#undef B
#undef BB
#undef BBB
#undef BS
#undef BSS
#undef S
#undef W
};

static mrb_bool in_song(mrb_state *mrb, const mrb_irep *irep)
{
  const char *file = irep->debug_info ? mrb_debug_get_filename(mrb, irep, 0) : NULL;
  return file && strcmp(file, "song") == 0;
}

// Which call of its block it is: [name, how many of that name come before it in the block].
static mrb_value call_at(mrb_state *mrb, const mrb_irep *irep, const mrb_code *after)
{
  const mrb_code *at = irep->iseq, *end = irep->iseq + irep->ilen;
  mrb_sym found = 0;
  for (int pass = 0, count = 0; pass < 2; pass++, at = irep->iseq) {
    while (at < end) {
      int big = 0;
      if (*at == OP_EXT1 || *at == OP_EXT2 || *at == OP_EXT3) big = *at++ - OP_EXT1 + 1;
      int op = *at, wide_a = (big & 1) && first_big[op], wide_b = (big & 2) && second_big[op];
      mrb_sym name = 0;
      if (op == OP_SEND || op == OP_SSEND || op == OP_SENDB || op == OP_SSENDB || op == OP_SEND0 || op == OP_SSEND0) {
        const mrb_code *b = at + 2 + wide_a;
        name = irep->syms[wide_b ? (b[0] << 8 | b[1]) : b[0]];
      }
      at += plain[op] + wide_a + wide_b;
      if (pass == 0 && at == after) { found = name; break; }
      if (pass == 1 && name && name == found) {
        if (at == after) {
          mrb_value made[2] = { mrb_symbol_value(found), mrb_fixnum_value(count) };
          return mrb_ary_new_from_values(mrb, 2, made);
        }
        count++;
      }
    }
    if (!found) return mrb_nil_value();
  }
  return mrb_nil_value();
}

// The blocks that a part of the song is in, from the inner one: [1, 0] is the first one in the second one.
static mrb_value blocks_around(mrb_state *mrb, const struct RProc *proc)
{
  mrb_value made = mrb_ary_new(mrb);
  while (proc->upper && !MRB_PROC_CFUNC_P(proc->upper) && in_song(mrb, proc->upper->body.irep)) {
    const mrb_irep *outer = proc->upper->body.irep;
    for (int i = 0; i < outer->rlen; i++) {
      if (outer->reps[i] == proc->body.irep) mrb_ary_push(mrb, made, mrb_fixnum_value(i));
    }
    proc = proc->upper;
  }
  return made;
}

// Ruby's stack, from the method that asks: [line of the song or nil, method, call, blocks around it]
static mrb_value stack(mrb_state *mrb, mrb_value self)
{
  mrb_value all = mrb_ary_new(mrb);
  int arena = mrb_gc_arena_save(mrb);
  for (mrb_callinfo *ci = mrb->c->ci - 1; ci >= mrb->c->cibase; ci--) {
    mrb_value one = mrb_ary_new_capa(mrb, 4);
    const mrb_irep *irep = ci->proc && !MRB_PROC_CFUNC_P(ci->proc) ? ci->proc->body.irep : NULL;
    mrb_bool song = irep && ci->pc && in_song(mrb, irep);
    mrb_ary_push(mrb, one, song ? mrb_fixnum_value(mrb_debug_get_line(mrb, irep, (uint32_t)(ci->pc - 1 - irep->iseq))) : mrb_nil_value());
    mrb_ary_push(mrb, one, ci->mid ? mrb_symbol_value(ci->mid) : mrb_nil_value());
    if (song) {
      mrb_ary_push(mrb, one, call_at(mrb, irep, ci->pc));
      mrb_ary_push(mrb, one, blocks_around(mrb, ci->proc));
    }
    mrb_ary_push(mrb, all, one);
    mrb_gc_arena_restore(mrb, arena);
  }
  return all;
}

// The variables of the song that the code can use, if it called a name that it wrote alone, like one of them.
// For Object#method_missing, which is the one that asks.
static mrb_value locals(mrb_state *mrb, mrb_value self)
{
  mrb_callinfo *ci = mrb->c->ci - 2;
  if (ci < mrb->c->cibase || !ci->proc || MRB_PROC_CFUNC_P(ci->proc)) return mrb_nil_value();
  const mrb_irep *irep = ci->proc->body.irep;
  if (!ci->pc || ci->pc < irep->iseq + 3 || ci->pc[-3] != OP_SSEND0 || !in_song(mrb, irep)) return mrb_nil_value();

  mrb_value names = mrb_ary_new(mrb);
  for (const struct RProc *proc = ci->proc; proc && !MRB_PROC_CFUNC_P(proc) && in_song(mrb, proc->body.irep); proc = proc->upper) {
    irep = proc->body.irep;
    for (int i = 0; irep->lv && i < irep->nlocals - 1; i++) {
      if (irep->lv[i]) mrb_ary_push(mrb, names, mrb_symbol_value(irep->lv[i]));
    }
  }
  return names;
}

static mrb_int left;
static mrb_value too_long;
static const mrb_irep *last;
static mrb_bool last_in_song;

// mruby calls it before each instruction. All of them count, because a play takes many, but it only stops in the song's
// own code: Negasonic's can't stop in any place.
static void count_step(mrb_state *mrb, const mrb_irep *irep, const mrb_code *pc, mrb_value *regs)
{
  if (--left >= 0) return;
  if (irep != last) {
    last = irep;
    last_in_song = in_song(mrb, irep);
  }
  if (last_in_song && pc > irep->iseq) mrb_exc_raise(mrb, too_long);
}

static mrb_value run_block(mrb_state *mrb, void *block) { return mrb_yield_argv(mrb, *(mrb_value *)block, 0, NULL); }

// Runs the block, and raises the mistake if the song takes more steps than that.
static mrb_value limit(mrb_state *mrb, mrb_value self)
{
  mrb_value block;
  mrb_bool failed;
  mrb_get_args(mrb, "io&!", &left, &too_long, &block);
  last = NULL;
  mrb->code_fetch_hook = count_step;
  mrb_value made = mrb_protect_error(mrb, run_block, &block, &failed);
  mrb->code_fetch_hook = NULL;
  if (failed) mrb_exc_raise(mrb, made);
  return made;
}

void init_tree(mrb_state *mrb)
{
  struct RClass *text = mrb_define_module(mrb, "SongSyntax");
  mrb_define_module_function(mrb, text, "parse", parse, MRB_ARGS_REQ(1));
  mrb_define_module_function(mrb, text, "stack", stack, MRB_ARGS_NONE());
  mrb_define_module_function(mrb, text, "locals", locals, MRB_ARGS_NONE());
  mrb_define_module_function(mrb, text, "limit", limit, MRB_ARGS_REQ(2) | MRB_ARGS_BLOCK());
}
