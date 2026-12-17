# tsugi.nvim

AI code completion for Neovim on your own GPU. It talks to a llama.cpp server,
shows the rest of your line or block as ghost text, and stays quiet when the
model isn't sure. Pure Lua, no daemon, no cloud. Work in progress.

## Quick start

Needs Neovim 0.12+, `curl`, and [llama.cpp](https://github.com/ggml-org/llama.cpp).

1. Download a model. The default is Mellum2, get `Mellum2-12B-A2.5B-Base.Q4_K_M.gguf` from
   [mradermacher/Mellum2-12B-A2.5B-Base-GGUF](https://huggingface.co/mradermacher/Mellum2-12B-A2.5B-Base-GGUF).

2. Start the server. More on this under [Server](#server).

   ```sh
   llama-server -m Mellum2-12B-A2.5B-Base.Q4_K_M.gguf --ctx-size 8192 --flash-attn on
   ```

3. Install the plugin.

   With lazy.nvim:

   ```lua
   {
     "MizuchiLabs/tsugi.nvim",
     lazy = false,
     opts = {
       url = "http://127.0.0.1:8080",
     },
   }
   ```

   With vim.pack:

   ```lua
   vim.pack.add { "https://github.com/MizuchiLabs/tsugi.nvim" }
   require("tsugi").setup {
     url = "http://127.0.0.1:8080",
   }
   ```

Open a file in a real project and type. Accept the ghost with `<M-f>`.

## Configuration

Everything below is the default. Pass only what you want to change.

```lua
require("tsugi").setup {
  -- llama-server address. Router mode works, the model id picks the model.
  url = "http://127.0.0.1:8080",

  -- Bearer token for a server started with --api-key.
  api_key = os.getenv "TSUGI_API_KEY",

  -- Which entry of `models` to use.
  model = "mellum2",
  models = {
    sweep = { id = "sweep-next-edit-v2-7B-Q5_K_M", fim = "qwen" },
    mellum = { id = "mellum-4b-dpo-all.Q8_0", fim = "mellum" },
    mellum2 = { id = "Mellum2-12B-A2.5B-Base.Q4_K_M", fim = "mellum" },
    quark = { id = "Quark-12B-A2.5B-v0.7-Q4_K_M", fim = "quark" },
    seed = { id = "Seed-Coder-8B-Base.Q8_0", fim = "seed" },
  },

  -- Cross-file context, combined in order.
  --   "defs"    definitions of identifiers near the cursor, from other buffers
  --   "similar" chunks from open buffers that look like the code at the cursor
  --   "recent"  recently visited buffers
  --   "none"    current file only
  context = { "defs" },

  -- "block": one statement, or the whole block it opens.
  -- A number: up to that many lines.
  lines = "block",

  -- How sure the model must be that the shown text is right, from 0 to 1.
  -- The ghost ends before the first token that would take it below.
  -- Higher is stricter. false shows everything.
  confidence = 0.7,

  -- The same floor for the message of a call that logs or reports an error,
  -- like slog.Error("...") or console.log("..."). A message has many right
  -- wordings, so the model is never as sure of one. false treats it like code.
  confidence_message = 0.15,

  -- ms to wait after a keystroke before asking the server.
  debounce = 20,

  -- Ask for the next suggestion while the current one is on screen.
  prefetch = true,

  -- Set a key to false to leave it unmapped. With nothing to accept, the key
  -- does what it normally does. Alt keys are the exception, because terminals
  -- send them as Esc plus the key.
  keymaps = {
    accept = "<M-f>",
    accept_word = "<C-Right>",
    accept_line = "<C-l>",
    dismiss = "<C-]>",
  },
}
```

### Tuning the gate

The models' token probabilities are honest: text they rate 90% or more is
right about 95% of the time, also on code they have never seen. So `confidence`
reads as "how likely is this ghost to be fully right". The gate is strict on
purpose. In a tiny scratch file the model is rarely sure, so ghosts are short
there. In a real project they run longer.

| `confidence` | what you get                                                 |
| ------------ | ------------------------------------------------------------ |
| `0.8`        | shorter ghosts, about 5 points more of them fully right      |
| `0.7`        | the default, 8 to 9 in 10 fully right depending on the model |
| `0.5`        | longer ghosts, about 12 points fewer of them fully right     |
| `false`      | everything the model says                                    |

`:Tsugi stats` tells you how many suggestions the gate cut short or dropped.

Messages get their own floor. In `slog.Error("failed to read config")` there is
no single right text, so the model splits its bet over many wordings and the
strict gate stops after a word. `confidence_message` applies to the first
string of a call whose line names something that logs or reports: log, error,
warn, info, debug, print, fatal, panic, notify, toast, throw, raise, fail, bail.
Keys and arguments after the message stay under `confidence`.

| `confidence_message` | what you get at the opening quote                       |
| -------------------- | ------------------------------------------------------- |
| `0.25`               | a ghost 3 times in 4, often a few words                 |
| `0.15`               | the default, a ghost 9 times in 10, most of the message |
| `0.05`               | whole sentences, more of them not what you meant        |
| `false`              | a ghost 1 time in 3, the same gate as for code          |

A message ghost is a proposal. About one in three is the exact text, more than
half of the rest say the same in other words, and the others say something
else. Take the words you like with `<C-Right>`.

## Usage

| key         | action                 |
| ----------- | ---------------------- |
| `<M-f>`     | accept the whole ghost |
| `<C-Right>` | accept the next word   |
| `<C-l>`     | accept the next line   |
| `<C-]>`     | dismiss                |

| command                       | does                                         |
| ----------------------------- | -------------------------------------------- |
| `:Tsugi`                      | show the current model and context           |
| `:Tsugi model`                | pick a model, it loads on the server at once |
| `:Tsugi model mellum2`        | switch to a model by name                    |
| `:Tsugi context similar defs` | switch context strategies                    |
| `:Tsugi stats`                | requests, accepts, gate drops, time to ghost |

From Lua, `require("tsugi").accept(kind?)` accepts (`"all"`, `"word"`, `"line"`)
and returns false when there is nothing to accept. `require("tsugi").use_model(name?)`
switches models, handy on a keymap.

### With blink.cmp

The ghost stays up while the completion menu is open and hides once you select
an item. To share `<Tab>` with blink, unmap tsugi's accept key and put it
first in blink's chain:

```lua
-- tsugi
opts = { keymaps = { accept = false } }

-- blink.cmp
keymap = {
  ["<Tab>"] = {
    function() return require("tsugi").accept() end,
    "select_next",
    "snippet_forward",
    "fallback",
  },
}
```

### With an autopairs plugin

When a plugin like blink.pairs has already put the closing bracket or quote
after the cursor, the ghost does not write it again. It goes around it: in
`readJSON(|)` the ghost shows `r, &in` before the `)` and `; err != nil {`
after it, and one accept gives the whole line. A ghost that was on screen
before the pair appeared stays up.

## How it works

1. You type. After a short pause (`debounce`) tsugi sends the code around the
   cursor plus relevant snippets from your other buffers (`context`) to the server.
2. The answer streams back and gets cut down to one statement, or the whole
   block when the statement opens one (`lines`). Generation stops as soon as
   the rest would be thrown away.
3. tsugi tracks how sure the model is as the tokens arrive. The ghost ends
   where that drops below `confidence`, and generation stops there. A wrong
   ghost costs more than no ghost. Log and error messages get a lower floor
   (`confidence_message`), since any clear wording is a good one.
4. The ghost appears with the first token. Keep typing and it follows along as
   long as you type what it says. Accept it all, a word, or a line.
5. While you read the ghost, tsugi already asks for what comes after it
   (`prefetch`), so chained accepts often show the next ghost instantly.

## Which model

tsugi uses one model at a time. Switch with `:Tsugi model`.

| key       | model                         | notes                                                                   |
| --------- | ----------------------------- | ----------------------------------------------------------------------- |
| `mellum2` | Mellum2-12B-A2.5B-Base Q4_K_M | the default. MoE, fastest to the first token while you type             |
| `quark`   | Quark-12B-A2.5B v0.7 Q4_K_M   | a tune of Mellum2, same speed. Level on Go, ahead on Svelte and Astro   |
| `seed`    | Seed-Coder-8B-Base Q8_0       | as precise as mellum2, slower decode (~80 tok/s) that you rarely notice |
| `sweep`   | sweep-next-edit-v2-7B Q5_K_M  | quick after a cursor jump, least precise of the three                   |
| `mellum`  | mellum-4b-dpo Q8_0            | the small one. About as precise as sweep, behind mellum2 and seed       |

Mellum2 and Seed-Coder are the most precise. At the default gate about 9 in 10
of their ghosts are fully right, against 8 in 10 for sweep, for about the same
amount of text. That holds on the maintainer's repos and on public repos the
benches keep as a held-out set.

mellum2 is at or near the top in every language we test: Go, Svelte,
TypeScript, Astro, Lua, Python, and Rust. seed wins on YAML and Helm.

Mellum2 and Seed-Coder put the lines below the cursor first in the prompt,
sweep puts them last. That makes typing cheap for the first two, ~35ms to the
ghost against ~50ms. The price is the first ghost after you move the cursor
somewhere else: ~350ms for them, ~50ms for sweep.

Use base or completion-tuned models. Instruct and thinking variants are made for
chat, and thinking ones write reasoning before any code.

Measured with `bench/replay.lua` and `bench/typing.lua`, details and raw
numbers in `bench/RESULTS.md`.

## Server

Any llama-server with the `/completion` endpoint. What we run on one RTX 3090:

```sh
llama-server -m Mellum2-12B-A2.5B-Base.Q4_K_M.gguf --ctx-size 8192 --flash-attn on
```

In router mode the same goes into the preset file, one section per model:

```ini
[Mellum2-12B-A2.5B-Base.Q4_K_M]
c = 8192

[sweep-next-edit-v2-7B-Q5_K_M]
c = 16384
cache-reuse = 128
```

- Set `--ctx-size`. The default is the model's training size, 131k for Mellum2
  and 32k for sweep and seed, and all of it is reserved in VRAM. tsugi's
  completion prompts are 1k to 2k tokens.
- Leave speculative decoding off (`--spec-type`). Speculated tokens come back
  without their probabilities, so the confidence gate can't judge them.
- Keep the model loaded. An idle unload (`--sleep-idle-seconds`) makes the next
  suggestion take seconds.
- Leave `--cache-ram` on, which it is by default. Coming back to a place you
  edited before then costs ~45ms instead of ~250ms.
- On a 24GB card, keep one or two models loaded. Three of these at once run out
  of VRAM and latency goes up tenfold.

If you run sweep, also set `--cache-reuse 128`. It lets the server keep its
work when the prompt window moves down the file. Without it every such jump
recomputes the whole prompt (~220ms), with it the jump takes ~50ms. It does
nothing for Mellum2.

## Development

```sh
nvim -l tests/run.lua                               # unit tests
stylua lua bench tests                              # format
VIMRUNTIME=$(nvim --clean --headless +'lua io.write(vim.env.VIMRUNTIME)' +qa 2>&1) \
  lua-language-server --check .                     # types and lint, uses .luarc.json
nvim -l bench/run.lua [case] [strategy]             # formats and latency, tiny hand cases
nvim -l bench/replay.lua --suite go --model sweep   # quality on real repos, many buffers open
nvim -l bench/replay.lua --suite go --pairs true    # same, cursor inside brackets an autopair closed
nvim -l bench/replay.lua --suite go --strings true  # same, cursor in log and error messages
nvim -l bench/gate.lua --logs 'bench/out/go-*'      # other floors on logged text, no server needed
nvim -l bench/typing.lua --suite go --funcs 3       # real-time typing sim against the plugin
nvim -l bench/typing.lua --suite go --pairs true    # same, with an autopairs in the editor
nvim -l bench/typing.lua --rhythm bursty --pauses 0.25  # uneven key gaps, counts ghosts missing at a pause
```

Benches talk to `TSUGI_URL` (default `http://127.0.0.1:8080`) and send
`TSUGI_API_KEY` if set. Suites live in
`bench/suites.lua`, results and open problems in `bench/RESULTS.md`. The `x-`
suites are public repos pinned to a commit. They are fetched into `bench/cache`
on first use (~600MB) and tell you whether a change helps on code that is not
yours.
See `AGENTS.md` for the rules of the road.
