// The Mersenne Twister, with which Ruby makes its random numbers. The rest of them is in random.rb.
// Its authors: Makoto Matsumoto and Takuji Nishimura, 2002.
#include <mruby.h>
#include <mruby/array.h>
#include <mruby/class.h>
#include <mruby/data.h>

enum { SIZE = 624, SHIFT = 397 };
typedef struct { uint32_t state[SIZE]; int next; } twister;

static const struct mrb_data_type type = { "Twister", mrb_free };

static void fill(twister *t, uint32_t seed)
{
  t->state[0] = seed;
  for (int i = 1; i < SIZE; i++) t->state[i] = 1812433253u * (t->state[i - 1] ^ (t->state[i - 1] >> 30)) + i;
  t->next = SIZE;
}

static void mix(uint32_t *state, int *i, uint32_t times, uint32_t add)
{
  state[*i] = (state[*i] ^ ((state[*i - 1] ^ (state[*i - 1] >> 30)) * times)) + add;
  if (++*i == SIZE) { state[0] = state[SIZE - 1]; *i = 1; }
}

static void renew(twister *t)
{
  uint32_t *state = t->state;
  for (int i = 0; i < SIZE; i++) {
    uint32_t joined = (state[i] & 0x80000000u) | (state[(i + 1) % SIZE] & 0x7fffffffu);
    state[i] = state[(i + SHIFT) % SIZE] ^ (joined >> 1) ^ (joined & 1 ? 0x9908b0dfu : 0);
  }
  t->next = 0;
}

static uint32_t next_number(twister *t)
{
  if (t->next == SIZE) renew(t);
  uint32_t y = t->state[t->next++];
  y ^= y >> 11;
  y ^= (y << 7) & 0x9d2c5680u;
  y ^= (y << 15) & 0xefc60000u;
  return y ^ (y >> 18);
}

// Twister.new(words): a seed, as numbers of 32 bits, the lowest first.
static mrb_value initialize(mrb_state *mrb, mrb_value self)
{
  const mrb_value *words;
  mrb_int size;
  mrb_get_args(mrb, "a", &words, &size);
  twister *t = (twister *)mrb_malloc(mrb, sizeof(twister));
  mrb_data_init(self, t, &type);
  if (size == 1) {
    fill(t, (uint32_t)mrb_integer(words[0]));
    return self;
  }
  if (mrb_integer(words[size - 1]) == 1) size--; // as Ruby does
  int i = 1;
  fill(t, 19650218u);
  for (int k = 0; k < (size > SIZE ? size : SIZE); k++)
    mix(t->state, &i, 1664525u, (uint32_t)mrb_integer(words[k % size]) + (uint32_t)(k % size));
  for (int k = 1; k < SIZE; k++) mix(t->state, &i, 1566083941u, -(uint32_t)i);
  t->state[0] = 0x80000000u;
  return self;
}

static twister *twister_of(mrb_state *mrb, mrb_value self) { return (twister *)mrb_data_get_ptr(mrb, self, &type); }

static mrb_value whole(mrb_state *mrb, mrb_value self) { return mrb_int_value(mrb, next_number(twister_of(mrb, self))); }

// From 0 to 1, and only with `true` can it be 1.
static mrb_value decimal(mrb_state *mrb, mrb_value self)
{
  mrb_bool with_one;
  mrb_get_args(mrb, "b", &with_one);
  twister *t = twister_of(mrb, self);
  uint32_t a = next_number(t), b = next_number(t);
  if (!with_one) return mrb_float_value(mrb, ((a >> 5) * 67108864.0 + (b >> 6)) / 9007199254740992.0);

  unsigned __int128 both = ((unsigned __int128)a << 32) | b, times = ((unsigned __int128)1 << 53) | 1;
  return mrb_float_value(mrb, (double)(uint64_t)((both * times) >> 64) / 9007199254740992.0);
}

void init_random(mrb_state *mrb)
{
  struct RClass *made = mrb_define_class(mrb, "Twister", mrb->object_class);
  MRB_SET_INSTANCE_TT(made, MRB_TT_DATA);
  mrb_define_method(mrb, made, "initialize", initialize, MRB_ARGS_REQ(1));
  mrb_define_method(mrb, made, "whole", whole, MRB_ARGS_NONE());
  mrb_define_method(mrb, made, "decimal", decimal, MRB_ARGS_REQ(1));
}
