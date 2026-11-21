# Results

RTX 3090, llama.cpp router (b11382), 1 slot per model, q8 KV cache, `cache-reuse 128`.
Reproduce with the commands in the README. Numbers are from small samples
(56 to 160 points per replay row, 4 functions per typing run). The points of
one function move together, so treat differences under ~10 points on a single
row as noise.

The suites of the maintainer's repos follow those repos, so the same row
measured a week apart is a different sample. Go went from 86% to 70% fully
right that way, with the same model and gate. The `x-` suites are pinned to a
commit and do not drift.

## Models

| model                         | FIM format | notes                                                                                             |
| ----------------------------- | ---------- | ------------------------------------------------------------------------------------------------- |
| sweep-next-edit-v2-7B Q5_K_M  | qwen PSM   | The only one that also does next-edit. Least precise of the three, rates its own text too high    |
| Mellum2-12B-A2.5B-Base Q4_K_M | mellum SPM | The default. Most precise with seed. Cannot resume from the middle of a prompt                    |
| Quark-12B-A2.5B v0.7 Q4_K_M   | quark SPM  | A tune of Mellum2, same speed. Shows a ghost more often at the same precision, most on Svelte      |
| Seed-Coder-8B-Base Q8_0       | seed SPM   | Most precise with Mellum2. Slow decode (~80 tok/s), which the streaming gate hides                |
| mellum-4b-dpo Q8_0            | mellum SPM | Level with sweep on the held-out suites. `/infill` breaks it, it needs SPM with `<filename>`      |
| zeta-2.1 Q8_0                 | none       | Next-edit only, lost plain FIM. ~90 tok/s, 2x slower than sweep for the same edits                |

## Current numbers

Everything below uses `confidence = 0.7`, `defs` context and the block policy.
The tables are from before the message floor (`confidence_message`). It moves
these rows by a point at most, see Message strings.

Replay (ghost shown at / fully right / chars saved per point):

| suite    | points | sweep            | mellum2          | seed             |
| -------- | ------ | ---------------- | ---------------- | ---------------- |
| go       | 96     | 79% / 86% / 14.8 | 76% / 90% / 13.4 | 72% / 91% / 13.0 |
| svelte   | 80     | 66% / 81% / 8.3  | 74% / 86% / 9.6  | 68% / 85% / 9.3  |
| astro    | 78     | 74% / 86% / 11.8 | 71% / 93% / 11.8 | 63% / 90% / 10.2 |
| yaml     | 72     | 81% / 78% / 6.9  | 79% / 89% / 7.5  | 69% / 94% / 8.3  |
| lua      | 56     | 68% / 79% / 4.5  | 66% / 86% / 5.4  | 70% / 85% / 5.7  |
| x-go     | 160    | 72% / 83% / 13.6 | 71% / 94% / 14.2 | 70% / 97% / 14.5 |
| x-ts     | 56     | 70% / 67% / 5.8  | 62% / 74% / 5.2  | 57% / 72% / 5.6  |
| x-svelte | 152    | 83% / 83% / 15.7 | 79% / 89% / 15.6 | 76% / 88% / 14.1 |
| x-lua    | 159    | 63% / 75% / 7.0  | 60% / 89% / 7.8  | 61% / 91% / 8.0  |
| x-python | 143    | 56% / 82% / 7.3  | 57% / 94% / 7.4  | 59% / 94% / 8.3  |
| x-rust   | 148    | 73% / 84% / 11.4 | 76% / 90% / 11.2 | 70% / 86% / 11.8 |

Mellum2 and seed are more precise than sweep on every row, by 2 to 16 points,
and save about as much. That holds on the held-out repos, so it is not a quirk of
the maintainer's code.

Typing sim at 100 wpm, 4 functions:

| suite  | model   | keystrokes saved | time to ghost p50 / p90 | ghost wrong from its first word | next ghost right after a full accept |
| ------ | ------- | ---------------- | ----------------------- | ------------------------------- | ------------------------------------ |
| go     | sweep   | 70%              | 51 / 60ms               | 11%                             | 37 of 85                             |
| svelte | sweep   | 65%              | 44 / 63ms               | 11%                             | 18 of 50                             |
| go     | mellum2 | 75%              | 33 / 37ms               | 7%                              | 39 of 80                             |
| astro  | mellum2 | 63%              | 42 / 51ms               | 6%                              | 44 of 151                            |
| go     | seed    | 77%              | 38 / 52ms               | 5%                              | 32 of 68                             |
| astro  | seed    | 62%              | 35 / 58ms               | 7%                              | 42 of 146                            |
| yaml   | seed    | 83%              | 37 / 86ms               | 1%                              | 22 of 43                             |

No mismatches and no flickers in any run.

The svelte rows above are from a repo that is gone. The suite now points at
another of the maintainer's SvelteKit apps, so its rows below are a new sample.

## Quark

Quark-12B-A2.5B v0.7 is a FIM tune of Mellum2 Base on Python, TS, JS and C++.
The GGUF was made with b12606 and loads on b11382. It decodes at 224 tok/s,
Mellum2 at 226.

Its model card lays the prompt out a little differently than `fim.mellum`:
other files come most relevant first, a prompt without them has no `<filename>`
header, and the other files are one-line signatures. Three layouts on go, x-go,
x-ts and x-python at the default gate (455 points, ghost shown at / fully right
/ chars saved per point): `fim.mellum` as it is 69% / 89% / 11.4, the card's
order and header 70% / 89% / 11.4, signatures only 70% / 87% / 11.3. The first
two are level, so the card's layout is in as `fim.quark`. Signatures only is
not, it costs precision on Go.

Replay, both models on the same points (ghost shown at / fully right / chars
saved per point / chars shown past the first mistake, per point):

| suite    | points | mellum2                  | quark                    |
| -------- | ------ | ------------------------ | ------------------------ |
| go       | 96     | 76% / 90% / 14.1 / 1.44  | 76% / 89% / 13.8 / 1.15  |
| svelte   | 80     | 65% / 83% / 8.9 / 1.64   | 72% / 84% / 12.6 / 1.40  |
| astro    | 75     | 75% / 84% / 10.6 / 1.27  | 79% / 86% / 10.4 / 0.87  |
| yaml     | 64     | 70% / 89% / 7.5 / 0.25   | 73% / 89% / 7.7 / 0.61   |
| lua      | 56     | 66% / 86% / 5.1 / 0.93   | 66% / 84% / 5.6 / 0.82   |
| x-go     | 160    | 71% / 94% / 14.3 / 0.86  | 72% / 93% / 14.1 / 0.69  |
| x-ts     | 56     | 61% / 74% / 5.1 / 1.48   | 66% / 70% / 5.3 / 2.29   |
| x-svelte | 152    | 79% / 87% / 15.0 / 2.56  | 84% / 89% / 17.5 / 2.09  |
| x-lua    | 159    | 62% / 85% / 7.7 / 0.42   | 62% / 83% / 7.6 / 0.60   |
| x-python | 143    | 57% / 93% / 7.7 / 0.36   | 64% / 92% / 9.2 / 0.50   |
| x-rust   | 148    | 76% / 91% / 11.3 / 0.85  | 77% / 89% / 11.5 / 1.22  |
| own      | 371    | 71% / 87% / 9.8 / 1.16   | 74% / 87% / 10.6 / 1.00  |
| held-out | 818    | 68% / 89% / 10.8 / 1.04  | 71% / 88% / 11.5 / 1.10  |

Quark shows a ghost more often and is as often right. The gain is in Svelte
and Python. Go, Lua, YAML and Rust, which it was not tuned on, are level. At a
floor of 0.8 the two stay as far apart: 61% / 93% / 9.3 against 63% / 93% / 9.9
on the held-out repos.

Its probabilities are as honest. Share of whole uncut ghosts that were right,
by the joint probability the model gave them (818 held-out points):

| joint probability | mellum2 | quark |
| ----------------- | ------- | ----- |
| under 0.1         | 1%      | 3%    |
| 0.1 to 0.3        | 21%     | 20%   |
| 0.3 to 0.5        | 46%     | 35%   |
| 0.5 to 0.7        | 74%     | 70%   |
| 0.7 to 0.9        | 88%     | 86%   |
| 0.9 and up        | 96%     | 95%   |

Typing sim at 100 wpm, 4 functions, only the model under test loaded:

| suite    | model   | keystrokes saved | time to ghost p50 / p90 | ghost wrong from its first word |
| -------- | ------- | ---------------- | ----------------------- | ------------------------------- |
| go       | mellum2 | 75%              | 31 / 38ms               | 8%                              |
| go       | quark   | 75%              | 31 / 35ms               | 8%                              |
| svelte   | mellum2 | 59%              | 31 / 39ms               | 6%                              |
| svelte   | quark   | 63%              | 30 / 41ms               | 6%                              |
| astro    | mellum2 | 59%              | 36 / 46ms               | 6%                              |
| astro    | quark   | 64%              | 35 / 43ms               | 7%                              |
| x-svelte | mellum2 | 69%              | 32 / 42ms               | 11%                             |
| x-svelte | quark   | 70%              | 34 / 44ms               | 10%                             |
| x-python | mellum2 | 40%              | 36 / 38ms               | 4%                              |
| x-python | quark   | 40%              | 32 / 38ms               | 5%                              |

No mismatches and no flickers. Seed and sweep were not run against it.

The typing sim used to send text byte by byte. Half of a `·` left the editor
waiting for the rest and the run hung, which is why x-svelte had no typing row
before. It sends whole characters now.

## What moved the needle

1. **Stop policy.** Letting the model run to 8 lines made most suggestions wrong
   in the tail. `block` (one statement, or the block it opens) took Svelte from
   18% to 42% exact with Mellum.
2. **Joint probability gate.** The ghost ends before the first token that takes
   the product of the token probabilities below 0.7, and it shows while it
   streams. Against the old mean-logprob gate: 4 to 9 times fewer wrong chars
   shown in the replay, time to ghost from ~140ms to ~50ms, Svelte from 49% to
   65% of keystrokes saved.
3. **Context.** Of the strategies, `defs` (definitions of identifiers near the
   cursor, from other open buffers) helped Go and Svelte by 3 to 7 points.
   `similar` (Jaccard chunks from all buffers) was equal at twice the prompt size.
   `recent` buffers were slightly worse than no context. With 100+ buffers open,
   picking by what the code references beats picking by recency.
4. **Not repeating the closer.** With an autopairs plugin almost every ghost
   inside a fresh bracket wrote the closer a second time. Stopping at it took
   Go from 20% to 91% right in that spot.

5. **A lower floor for messages.** Inside `slog.Error("|")` the strict gate
   showed a ghost at 1 point in 3 and cut it after a word or two. A floor of
   0.15 for the message of a logging or error call shows one at 9 in 10 and
   doubles the chars a user takes from it. Other code is untouched.

## Joint probability gate

The old gate showed a ghost when the mean token logprob was above -0.1. A mean
lets one shaky token hide among many sure ones. On Go with sweep it showed 203
ghosts. 24 of them had a joint probability under 0.3, and none of those was
right. Of 58 multi-line ghosts it showed, 22 were right.

The models' probabilities are honest. Share of whole ghosts that were right, by
the joint probability the model gave them (829 points on the held-out repos):

| joint probability | sweep | mellum2 | seed |
| ----------------- | ----- | ------- | ---- |
| under 0.1         | 2%    | 2%      | 2%   |
| 0.1 to 0.3        | 12%   | 20%     | 19%  |
| 0.3 to 0.5        | 39%   | 43%     | 40%  |
| 0.5 to 0.7        | 57%   | 55%     | 60%  |
| 0.7 to 0.9        | 64%   | 76%     | 76%  |
| 0.9 and up        | 94%   | 97%     | 96%  |

So the gate keeps the longest run of tokens whose joint probability stays at or
above `confidence`. A later token can only lower it, so the cut is final. That
lets the ghost show token by token, and the request is cancelled at the cut.

Both gates on the same raw outputs (ghosts shown / fully right / chars saved /
wrong chars shown). These came from scratch runs with per-token logs, before
the replay logged tokens itself:

| suite, model           | points | mean -0.1               | joint 0.7               |
| ---------------------- | ------ | ----------------------- | ----------------------- |
| go, sweep              | 287    | 203 / 70% / 4744 / 3627 | 215 / 85% / 4287 / 751  |
| go, mellum2            | 287    | 210 / 73% / 5442 / 3815 | 209 / 92% / 3938 / 314  |
| svelte, sweep          | 120    | 53 / 70% / 1173 / 1142  | 82 / 82% / 1065 / 121   |
| lua, sweep             | 56     | 18 / 61% / 202 / 219    | 36 / 78% / 256 / 98     |
| astro, mellum2         | 230    | 95 / 79% / 2098 / 1272  | 153 / 83% / 2029 / 193  |
| yaml, seed             | 129    | 76 / 88% / 1244 / 391   | 90 / 94% / 1329 / 78    |
| six held-out, sweep    | 829    | 365 / 69% / 8475 / 5765 | 536 / 77% / 8030 / 1460 |
| six held-out, mellum2  | 829    | 374 / 75% / 9122 / 5830 | 498 / 87% / 8154 / 641  |
| six held-out, seed     | 829    | 388 / 74% / 9859 / 5476 | 506 / 86% / 7971 / 824  |

Other floors on the held-out repos (shown / fully right): 0.5 gives 663 / 64%
with sweep, 640 / 75% with mellum2, 639 / 74% with seed. 0.8 gives 475 / 83%,
439 / 92%, 438 / 92%.

Typing sim, same 4 functions before and after:

| suite, model   | gate      | keystrokes saved | time to ghost p50 / p90 | ghost wrong from its first word |
| -------------- | --------- | ---------------- | ----------------------- | ------------------------------- |
| go, sweep      | mean -0.1 | 68%              | 148 / 330ms             | 11%                             |
| go, sweep      | joint 0.7 | 70%              | 51 / 60ms               | 11%                             |
| svelte, sweep  | mean -0.1 | 49%              | 131 / 259ms             | 4%                              |
| svelte, sweep  | joint 0.7 | 65%              | 44 / 63ms               | 11%                             |
| astro, mellum2 | mean -0.1 | 36%              | 67 / 249ms              | 2%                              |
| astro, mellum2 | joint 0.7 | 63%              | 42 / 51ms               | 6%                              |

On Svelte the ghost is wrong from its first word during 11% of the session, up
from 4%, because a ghost is on screen about three times as often. A higher
floor trades that back.

Two details that came with it:

- A ghost of only whitespace no longer counts as shown. Before, an indent token
  that streamed first and was then cut looked like a flicker.
- The prefetch also runs after a cut ghost. The model is often sure again once
  the cut part is accepted. With it the next ghost is on screen right after 34
  of 81 full accepts on Go and 21 of 53 on Svelte. Without it 19 of 81 and 9 of
  52. It costs about 5 more requests per 100 chars.

## Message strings

A log or error message has many right wordings. In `slog.Error("|")` Mellum2
gives `failed` 0.23, `cannot` 0.09, `error` 0.08, and all three start a fine
message. The joint gate reads that as doubt, shows nothing, and after
`"failed ` it stops at `to`. The uncut text was `failed to read config file`.

`replay.lua --strings true` samples such lines: a call whose line names
something that logs or reports, with a string of two or more words. Each is
tried at three spots, with the closers an autopairs plugin leaves:

- `call`: `slog.Error(|)`
- `open`: `slog.Error("|")`
- `mid`: `slog.Error("failed to |")`

229 lines, 49 from the maintainer's repos and 180 from the held-out ones (none
in YAML or hono). The gate now counts doubt inside the message for a share, so
that a message alone may fall to `confidence_message` while code tokens still
answer to `confidence`. The sum only ever goes down, so the ghost still streams
and the cut is still final.

Mellum2, same uncut text under each floor (ghost shown at / exactly the real
text / chars saved per point / chars per ghost / chars shown past the first
difference, per point):

| floor      | call                          | open                           | mid                          |
| ---------- | ----------------------------- | ------------------------------ | ---------------------------- |
| off        | 80% / 92% / 5.4 / 8.0 / 1.0   | 32% / 81% / 4.7 / 17.1 / 0.8   | 52% / 88% / 4.4 / 9.0 / 0.3  |
| 0.25       | 80% / 64% / 9.4 / 17.9 / 4.8  | 77% / 44% / 9.0 / 19.3 / 5.7   | 91% / 54% / 7.5 / 12.2 / 3.5 |
| 0.15 (set) | 80% / 54% / 10.5 / 21.3 / 6.5 | 92% / 36% / 9.8 / 19.8 / 8.3   | 95% / 46% / 7.8 / 13.5 / 4.9 |
| 0.1        | 80% / 48% / 10.9 / 23.3 / 7.7 | 94% / 32% / 10.1 / 21.6 / 10.0 | 96% / 44% / 7.8 / 14.3 / 5.8 |
| 0.05       | 80% / 43% / 11.2 / 26.2 / 9.7 | 95% / 27% / 10.3 / 24.2 / 12.4 | 96% / 43% / 7.8 / 15.3 / 6.8 |

Chars saved counts only text that matches the real message exactly, and it
still doubles. Below 0.15 it stops growing while the text past the first
difference keeps growing, so 0.15 is the default.

"Exactly the real text" is the wrong yardstick for a message, so the wrong
ones were read. Of 60 ghosts at `open` on the held-out repos that differ from
the real text (floor 0.1), about 35 say the same in other words or start it
sensibly: `Profiler is already running` for `Profiler is already enabled`,
`a custom answer cannot be blank` for `must not be blank`. About 25 say
something else. 9 of those are one demo file where every toast repeats the one
above it, and one flips the meaning (`failed after` for `failed before`).

Per suite at the default, from a live run (shown / exact / chars saved per point,
before to after):

| suite    | lines | open                                 | mid                                 |
| -------- | ----- | ------------------------------------ | ----------------------------------- |
| go       | 37    | 35% / 92% / 4.1 to 95% / 49% / 9.7   | 46% / 94% / 3.0 to 95% / 60% / 7.2  |
| x-go     | 61    | 34% / 90% / 5.9 to 100% / 38% / 13.2 | 52% / 91% / 6.2 to 97% / 53% / 10.3 |
| x-lua    | 33    | 30% / 80% / 4.8 to 79% / 42% / 6.7   | 58% / 95% / 3.4 to 85% / 68% / 6.1  |
| x-python | 48    | 33% / 94% / 7.0 to 92% / 32% / 11.1  | 54% / 81% / 4.5 to 98% / 30% / 7.6  |
| x-svelte | 25    | 24% / 0% / 0.0 to 88% / 14% / 2.4    | 40% / 80% / 2.2 to 96% / 25% / 4.2  |
| x-rust   | 13    | 15% / 100% / 2.0 to 85% / 36% / 7.6  | 46% / 83% / 4.1 to 100% / 15% / 7.6 |

Svelte, Astro and Lua of the maintainer have 6, 4 and 2 such lines, too few to
read anything from.

Which strings get the lower floor decides what it costs elsewhere. On the plain
replay, same uncut text, floor 0.1 (fully right / chars shown past the first
mistake, per point):

| lower floor for                  | maintainer's, 377 points | held-out, 818 points |
| -------------------------------- | ------------------------ | -------------------- |
| nothing                          | 88% / 1.59               | 90% / 0.84           |
| every string                     | 85% / 2.01               | 84% / 1.63           |
| word tokens in every string      | 86% / 1.85               | 86% / 1.35           |
| strings that are a call argument | 88% / 1.63               | 88% / 1.11           |
| strings in a call that reports   | 88% / 1.61               | 89% / 1.05           |

Every string lets through Tailwind class lists, URL templates and shell
commands in YAML, where a guess is plainly wrong. Call arguments still let
through keys and paths (`".attn.q_proj.weight"`, `"jj_core_`). The rule that
is in: the first string of a call, on a line that names something that logs or
reports (`trim.reports`). First string only, so the keys after a slog message
stay strict. It costs messages that come after another string, like the last
argument of `assert.Equal(t, "a", b, "why")`.

Every point that changed on the plain replay is a message. Per suite, same
uncut text (shown / fully right / chars saved per point):

| suite    | points | message floor off | 0.15             |
| -------- | ------ | ----------------- | ---------------- |
| go       | 96     | 76% / 90% / 13.4  | 76% / 90% / 14.1 |
| svelte   | 80     | 74% / 86% / 9.6   | 74% / 86% / 10.0 |
| astro    | 79     | 78% / 87% / 10.9  | 78% / 87% / 10.9 |
| yaml     | 66     | 68% / 89% / 7.8   | 68% / 89% / 7.8  |
| lua      | 56     | 66% / 86% / 5.1   | 66% / 86% / 5.1  |
| x-go     | 160    | 71% / 94% / 14.3  | 71% / 94% / 14.4 |
| x-ts     | 56     | 61% / 74% / 5.1   | 61% / 74% / 5.1  |
| x-svelte | 152    | 78% / 90% / 15.0  | 79% / 87% / 15.0 |
| x-lua    | 159    | 62% / 86% / 7.7   | 62% / 85% / 7.8  |
| x-python | 143    | 57% / 94% / 7.3   | 57% / 93% / 7.7  |
| x-rust   | 148    | 76% / 91% / 11.1  | 76% / 91% / 11.3 |

x-svelte loses 3 points to the toast file named above.

Typing sim with Mellum2, 4 functions, message floor off to 0.15:

| suite  | keystrokes saved | time to ghost p50 / p90 | ghost wrong from its first word |
| ------ | ---------------- | ----------------------- | ------------------------------- |
| go     | 74% to 75%       | 33 / 38ms to 33 / 40ms  | 7% to 9%                        |
| svelte | 62% to 61%       | 33 / 40ms to 31 / 37ms  | 5% to 5%                        |
| x-go   | 74% to 76%       | 29 / 37ms to 33 / 39ms  | 5% to 6%                        |

No mismatches and no flickers.

Sweep behaves the same on go and the held-out repos: at `open` a ghost at 29%
of 180 lines before and 94% after, chars saved 4.2 to 8.2. Its plain replay
goes from 81% to 80% fully right on 312 held-out points. Seed was not run.

`bench/gate.lua` is what made this cheap. It applies a gate to logs of uncut
text (`replay.lua --confidence off`), so a floor or a rule takes a second to
try instead of a replay per try.

## Autopairs

With an autopairs plugin the cursor often sits in `foo(|)`. The model then
writes the rest of the line as if the closer were not there, closer included.
Accepting that leaves `foo(a, b); err != nil {)`. Neither bench saw it: the
replay cut the rest of the line, and the typing sim has no pairs.

`replay.lua --pairs true` puts the cursor right after an opener with its closer
in place. The truth is the text up to that closer. The ghost now stops before a
bracket it did not open itself, or before the quote that ends the string. With
sweep:

| suite  | points | right before | right after |
| ------ | ------ | ------------ | ----------- |
| go     | 60     | 20%          | 91%         |
| svelte | 45     | 41%          | 68%         |

These two rows used the text up to the closer as the truth. The replay now
takes the rest of the line, see below.

A ghost that was on screen before the pair appeared also survives now. It used
to be dropped the moment the text after the cursor changed.

A closer inside a string the ghost opened no longer ends it. In
`fmt.Println(|)` the ghost `")"` used to stop at `"`. The scan now skips quoted
spans. A string still open at the end can mean the cursor sits in one, as in
`fmt.Println("hel|)`, so then the old cut applies and is final only at the
newline. With Mellum2 the pairs and strings replays gave the same ghost at all
1272 points on all 11 suites, before and after. Brackets inside real strings are
almost always balanced, which the old scan handled already. Typing sim, 4
functions: go 75% to 75% keystrokes saved, x-go 76% to 75%, no mismatches.

An apostrophe is not always a quote. One inside a word (`don't`) opens no
string, and one before a letter ends none, so the second `'` in
`&'a str) -> &'a str` leaves the string open and the cut falls back to the
bracket. Without these the closer after a lifetime or between two contractions
was missed and the ghost doubled it. Again no ghost changed at the 1272 points,
and go typing gave 74% keystrokes saved with no mismatches. A lifetime followed
by a char literal later on the line still hides the closer.

A string prefix is no word, though. The rule above took the `'` in `f'`, `b'`
or `rb'` for an apostrophe, so `f'a)b')` stopped at the `)` inside the string.
A quote after a Python prefix opens a string again, t-strings included. No
ghost changed at the 1272 points. The typing sim had no mismatches on go and
x-python, but the server slowed down midway, so its numbers are left out.

### The ghost runs past the closer

Stopping at the closer left a hole. After accepting `r, &in` in
`readJSON(r, &in|)` nothing came until the `)` was typed. Mellum2 on 50 lines
of go, x-go and x-ts that go on after the closer: with the cursor before the
closer a ghost at 0 of 50, with the cursor after it a ghost at 44, right at 42.

The model writes the whole line anyway. So when only closers follow the
cursor, the text is no longer cut at the first one. `trim.across` lays it over
them: in `readJSON(|)` the ghost shows `r, &in` before the `)` and
`; err != nil {` after it. One accept gives the whole line, a word accept or
typing steps over the closer. The gate is unchanged, so the tail only shows
while the model is sure of it.

The truth of `replay.lua --pairs true` is now the rest of the real line, closer
included. A ghost cut at the closer scores as before. Mellum2 (ghost shown at /
fully right / first line whole / chars saved per point):

| suite    | points | cut at the closer      | runs past it            |
| -------- | ------ | ---------------------- | ----------------------- |
| go       | 60     | 90% / 94% / 0% / 14.2  | 90% / 94% / 69% / 17.5  |
| astro    | 51     | 53% / 93% / 0% / 6.5   | 53% / 93% / 37% / 9.2   |
| lua      | 23     | 57% / 85% / 0% / 4.7   | 57% / 85% / 31% / 5.5   |
| x-go     | 66     | 88% / 91% / 0% / 13.0  | 88% / 91% / 50% / 16.8  |
| x-ts     | 25     | 72% / 89% / 0% / 7.6   | 72% / 78% / 22% / 8.2   |
| x-svelte | 80     | 89% / 89% / 0% / 12.8  | 90% / 85% / 47% / 14.4  |
| x-lua    | 97     | 75% / 90% / 0% / 7.3   | 75% / 89% / 44% / 9.3   |
| x-python | 45     | 69% / 94% / 0% / 9.7   | 69% / 94% / 42% / 10.7  |
| x-rust   | 76     | 67% / 86% / 0% / 8.3   | 68% / 83% / 35% / 9.4   |

Of the 523 points 290 gave the same ghost, 212 a longer one that is still
right, and 6 went from right to wrong. All 6 have the old part right and miss
in the new tail, like `find) == "function" then` for `find) == "table" then`.

Messages (`--strings true`, ghost shown at / exactly the real text / chars
saved per point). The `call` rows did not move:

| suite    | lines | open                                 | mid                                 |
| -------- | ----- | ------------------------------------ | ----------------------------------- |
| go       | 37    | 95% / 49% / 9.7 to 95% / 46% / 11.6  | 95% / 60% / 7.2 to 95% / 57% / 9.7  |
| x-go     | 61    | 98% / 40% / 13.1 to 98% / 37% / 14.6 | 97% / 51% / 10.3 to 97% / 44% / 14.0 |
| x-python | 48    | 92% / 34% / 11.3 to 92% / 34% / 11.8 | 98% / 30% / 7.9 to 98% / 26% / 9.0  |

`typing.lua --pairs true` gives the sim a small autopairs, so the byte check
now covers accepts and typing over closers. Mellum2, 4 functions:

| suite    | ghost             | keystrokes saved | time to ghost p50 / p90 |
| -------- | ----------------- | ---------------- | ----------------------- |
| go       | cut at the closer | 73%              | 31 / 69ms               |
| go       | runs past it      | 75%              | 31 / 50ms               |
| x-go     | cut at the closer | 74%              | 30 / 53ms               |
| x-go     | runs past it      | 76%              | 31 / 39ms               |
| astro    | runs past it      | 59%              | 36 / 49ms               |
| x-ts     | runs past it      | 59%              | 32 / 44ms               |
| x-python | runs past it      | 38%              | 32 / 39ms               |

No mismatches and no flickers. Without pairs: go 74% at 32 / 36ms, x-go 75% at
29 / 36ms, as before.

## Asking again

Two ways the engine went quiet until the next key, both found by hand and then
counted with `typing.lua --rhythm bursty --pauses 0.25`:

- A key landed while a request was in flight and the answer did not fit it.
  The answer was dropped and nothing was asked for the new spot.
- The answer was typed to its end while it streamed. The prefetch for the next
  spot then ran, but nothing showed its result.

The engine now asks again by itself in both cases. At a pause the sim checks
for a ghost. With none there it asks by hand, and a ghost that only shows then
counts as missed. Mellum2, 150 wpm, 4 functions:

| suite | engine | pauses | ghost there | missed |
| ----- | ------ | ------ | ----------- | ------ |
| go    | before | 119    | 79          | 6      |
| go    | after  | 125    | 93          | 0      |
| x-go  | before | 79     | 62          | 3      |
| x-go  | after  | 79     | 59          | 0      |

Keystrokes saved and time to ghost did not move. It costs under one more
request per 100 chars. At an even 100 wpm it never showed, since keys are then
~120ms apart and a request takes ~50ms. Real typing has pairs of keys 30ms apart.

Entering insert mode with `i` asked nothing either, since it moves no cursor
and changes no text. `o`, `O`, `A`, `a`, `cc`, `S` and `C` did ask. InsertEnter
asks now.

## Suffix follows the cursor

The window used to end on a grid row. Pressing Enter then pushed the last
suffix line out of it. In a suffix-first prompt that change sits near the
start, so the whole prefix was computed again. Mellum2 is worse off still: it
cannot resume from the middle of a prompt at all, so it redid all 1894 tokens
(277ms) where a normal keystroke costs 2 tokens (17ms).

The suffix is now a fixed number of lines below the cursor. Adding a line
above it leaves it the same text. Mellum2 on Go, 4 functions:

| window end         | keystrokes saved | time to ghost p50 / p90 |
| ------------------ | ---------------- | ----------------------- |
| on a grid row      | 74%              | 33 / 352ms              |
| follows the cursor | 75%              | 33 / 37ms               |

The replay moved by 3 of 96 points, which is noise.

## Cursor jumps

The typing sim types top-down and never moves the cursor elsewhere. Doing that
by hand in a 2000-token prompt (tokens redone, prompt time):

| step                     | sweep (prefix first) | seed (suffix first) | mellum2 (suffix first) |
| ------------------------ | -------------------- | ------------------- | ---------------------- |
| a keystroke              | 116, 31ms            | 2, 14ms             | 2, 16ms                |
| cursor 10 lines down     | 227, 52ms            | 1462, 311ms         | 2219, 325ms            |
| cursor 25 lines up       | 88, 25ms             | 1563, 347ms         | 1970, 278ms            |
| back to an earlier place | 332, 65ms            | 1, 13ms             | 3, 13ms                |

A suffix-first prompt starts with the lines below the cursor, so moving the
cursor changes it near the start. The first ghost at a new place then takes
~350ms with seed and mellum2 and ~50ms with sweep. After that they are the
faster ones. Coming back to a place is cheap for all three, the server keeps
old prompt states in RAM.

## Held-out suites

The maintainer's repos are what tsugi was tuned on. The `x-` suites are six
public repos pinned to a commit: ollama (Go), hono (TS), shadcn-svelte,
snacks.nvim (Lua), pydantic-ai (Python) and jj (Rust). Regions come only from
files added since early 2026, except in snacks.nvim, which had none.

The gate carries over. The calibration table above is from these repos, and
sweep's is the same on the maintainer's code. What does not carry over as well:

- Block ghosts need a bracket to open the block. Only 3 of 159 ghosts in Lua
  and 4 of 153 in Python had more than one line, against 43 of 158 in Go.
- `defs` finds definitions by patterns for Go, Lua, JS/TS and Python. Rust and
  others get no cross-file context from it.

## Server settings

Measured with sweep unless noted.

| what                                              | result                                                                                  |
| ------------------------------------------------- | --------------------------------------------------------------------------------------- |
| `cache-reuse 128`, window start jumps down        | prompt 218ms to 49ms (median of 29 jumps, reused at 27), same text at 22 of 27          |
| `cache-reuse 128` on Mellum2                      | no effect                                                                               |
| `spec-type ngram-simple` (n 3, m 8)               | 120 to 132-312 tok/s, same text, but speculated tokens lose their probabilities         |
| draft model (`draft-simple`, qwen2.5-coder 0.5b)  | never switched on                                                                       |
| `ubatch-size 2048`                                | cold prompt 258ms to 238ms                                                              |
| `ctx-size`                                        | defaults are 32768 (sweep, seed) and 131072 (Mellum2). 8192 to 16384 changes no speed   |
| `cache-ram` (on by default)                       | back to an earlier window: 46ms instead of 253ms                                        |
| q8 KV cache instead of f16                        | 92 of 96 texts the same, gate verdict as good                                           |
| a keystroke, 12 suffix lines                      | ~120 tokens redone, 30ms                                                                |
| a new window                                      | ~1050 to 1350 tokens, 205 to 260ms. After an `n_predict 0` request 97ms instead of 304ms |
| fixed cost per request                            | ~12ms: curl spawn 4.3ms, TLS handshake 6.3ms                                            |
| killing curl                                      | frees the slot at once                                                                  |
| sampler chain, `n_probs`                          | the chain costs nothing, `n_probs` ~6% of decode speed                                  |

Keep speculative decoding off. With it the streamed response has no
probability entry for speculated tokens (189 of 287 Go ghosts had gaps), and
the plain response reports them as certain. The gate does not trust text
without a probability, so it cut there and chars saved fell by 38%.

`cache-reuse` only helps when text was removed before a long unchanged part,
like the window start moving down. It does nothing when text is inserted
before it. That is why the old test (insert a token before a long tail) showed
no reuse. The flag also never reached the model processes until the router got
a preset file. `GET /v1/models` lists the arguments of each model.

Pin the image to a build. b11706 runs Mellum2 at 535 tok/s prompt and 7.6 tok/s
decode, with all layers on the GPU. b11382 does 6950 and 233. Sweep runs at
full speed on both, so it hits the MoE model only. Stay on b11382 until a newer
build is measured.

## Other models tried

Replay on the held-out suites (ghost shown at / fully right / chars saved per
point). For reference: sweep 69% / 81% / 10.7, mellum2 68% / 90% / 10.9, seed
67% / 90% / 11.0.

| model                          | held-out          | notes                                                                             |
| ------------------------------ | ----------------- | --------------------------------------------------------------------------------- |
| mellum-4b-dpo Q8_0             | 70% / 82% / 10.0  | the small model in `config.models`. Better than its old numbers suggested         |
| granite-4.1-3b Q8_0            | 64% / 73% / 7.8   | works with the bare FIM tokens, prefix first. Not added, mellum-4b beats it       |
| granite-4.2-3b Q8_0            | 12% / 60% / 0.6   | x-go only. A reasoning model, it no longer fills in. The tokens are still there   |
| gemma-4-E2B-it QAT Q4_K_XL     | 58% / 62% / 7.2   | x-go only. No FIM tokens. Continues the text above the cursor, blind to the rest  |

Granite 4.1 details:

- Format: `<|fim_prefix|>prefix<|fim_suffix|>suffix<|fim_middle|>` with no chat
  wrapper. On 5 Go lines that got 5 right, the chat wrapper from IBM's README 4,
  and the same with its newlines around the tags 3.
- Suffix first gives a ghost at ~5% of points and none of them right.
- Typing sim, 4 functions: Go 64% saved at 45 / 53ms, Svelte 57% at 39 / 51ms.
  Sweep does 70% and 65% on the same functions.
- The model card names the `-base` variants as the ones for FIM. Only the
  instruct 3b was tried.

Gemma without the gate is right at 23% of points on x-go and 38% on Go. An
instruction prompt with a cursor marker ignored the marker in 5 of 5 tries.

## Tried, no gain

- **Token healing.** Roll the prefix back to the start of the word and force
  the typed part with a grammar. Same text at 130 of 142 mid-word points on Go
  and 47 of 57 on Svelte. Mid-word points are no worse than others to begin with.
- **Line-prefix gate.** Keep the longest run of whole lines whose mean passes.
  198 ghosts at 73% right on Go, against 203 at 70% for the plain mean.

- **Snap a cut ghost back to a word.** Of 390 ghosts the gate cut on 1109
  points, 12 end inside a word, and 9 of those are right so far. Dropping the
  half word moves chars saved from 10.81 to 10.76 on the held-out repos.
- **Let sure tokens through after the floor.** Where the gate cuts, the next
  token is almost always the unsure one itself, not a sure one that earlier
  doubt used up. Keeping tokens of 0.95 and up past the 0.7 floor moves chars
  saved from 10.81 to 11.16 and ghosts that end with their line from 50% to
  52% (held-out, 818 points). A plain floor of 0.6 gives 12.50 at 85% right
  instead of 89%.

Checked, not a problem:

- The token limit. 4 of 1109 uncut texts reach `n_predict` 128, and none of
  them passes the gate.
- Probabilities on non-ASCII text. Umlauts, arrows, emoji and CJK come with one
  probability entry per token and matching byte counts on b11382.
- Prompt size. The server answers a prompt over its context (8192 tokens for
  Mellum2, ~26k chars) with a 400, and tsugi then shows nothing and says
  nothing. The largest prompt on the maintainer's repos is ~16k chars.

## Open problems and next steps

- The first ghost after a cursor jump takes ~350ms with the default model, see
  Cursor jumps. Asking for the prompt early would hide it: on InsertEnter, and
  when the cursor rests in normal mode. An `n_predict 0` request did that by
  hand (304ms to 97ms for the first keystroke). Not built or benched yet.
- mellum2 is the default since it is as precise as seed and a little quicker.
  quark is level or ahead of it on every suite, see Quark. Making it the
  default is open. A model per filetype is still open.
- The ghost runs past closers only when nothing else follows them. In
  `if foo(|) {` it still stops at the `)`. A block ghost also does not start
  after a closer, the line comes first and the block with the next request.
- A block rule by indentation, so Lua, Python and YAML get block ghosts too.
- Messages: the call is only seen when it starts on the cursor line, and a
  message after another string keeps the strict floor. Code inside a message
  (`${style.name}`, `{exc}`, `%d`) gets the lower floor too and is often what
  differs. Comments and UI text have the same many-wordings problem and are
  not covered.
- `defs` by treesitter or LSP symbols instead of per-language patterns.
- Time to ghost is ~50ms p50 with sweep. 30ms of it is the suffix, which a
  prefix-first prompt redoes on every keystroke. The suffix-first models are at
  ~35ms. Plain http and a kept-alive connection would take ~10ms more off.
- The maintainer's suites drift with their repos. Pinning them to a commit like
  the `x-` suites would make rows comparable over time.
- Next-edit lane with sweep (`format.nes.sweep` exists, bench/run.lua covers
  it). Cancel the stream once the output rejoins the original, which was
  lossless for single edits and cut latency to ~250 to 800ms.
- More FIM models to try: Qwen2.5-Coder-7B base, Qwen3-Coder-30B-A3B. Each
  needs a `config.models` entry and a bench run on both groups of suites.
  From a web search in November 2026, not checked here: Ki-Complete-7B is a
  Qwen2.5-Coder tune that was trained to answer nothing when nothing is
  missing. A quant study puts Mellum2 Q4 at 6 to 7 times the KL divergence of
  Q6_K. Quark's card says its Q4_K_M scores like its bf16 weights.
- llama.cpp, also from that search and not checked here: the slow MoE builds
  are said to start at PR 30584 and end with PR 30861, which would explain
  b11706. Builds after it also have a faster greedy path (PR 29797).

## History

Older runs, kept for the record. They used the mean-logprob gate and older
samples of the repos.

### Replay: exact-match rate by suite (block policy, `defs` context)

| suite              | sweep | mellum |
| ------------------ | ----- | ------ |
| go (kagi)          | 66%   | 57%    |
| svelte (suimon)    | 51%   | 38%    |
| astro (lyvo)       | 38%   | 34%    |
| yaml (nokku, helm) | 48%   | 46%    |
| lua (nvim config)  | 38%   | 21%    |

### Typing sim at 100 wpm (sweep, defs, block)

| suite  | gate | keystrokes saved | ghost wrong from its first word |
| ------ | ---- | ---------------- | ------------------------------- |
| go     | -0.1 | 67%              | 9% of keystrokes                |
| go     | off  | 77%              | 29%                             |
| svelte | -0.1 | 55%              | 7%                              |
| svelte | off  | 61%              | 18%                             |

Time to ghost p50 58 to 70ms back then, but that counted ghosts the gate later
wiped (see below). No mismatches: every retyped function came out
byte-identical. Word accepts carry a lot: most ghosts are right until a literal
(a URL, a message string) and word-accept takes the right part.

### Flicker fix: the ghost waits for the gate's verdict

The gate judges the mean logprob of the whole kept text, but the ghost used to
stream in token by token. A late shaky token then wiped a ghost the user had
already seen. The typing sim now counts flickers: a ghost that disappears with
no keystroke since it last changed.

| suite  | ghost shown     | keystrokes saved | hides / 100 chars | flickers / 100 chars | time to ghost p50 / p90 |
| ------ | --------------- | ---------------- | ----------------- | -------------------- | ----------------------- |
| go     | while streaming | 67%              | 12.4              | 9.4                  | 59 / 71ms               |
| go     | after verdict   | 67%              | 2.7               | 0.0                  | 126 / 229ms             |
| svelte | after verdict   | 54%              | 4.9               | 0.0                  | 123 / 273ms             |

Same savings, no flicker, but the first ghost now costs the whole generation
(~8ms per token at 130 tok/s). Also, blink opens its menu on almost every
identifier char, and the ghost used to hide whenever the menu was open. It now
hides only once a menu item is selected.

### Speculative decoding (server side, b11223)

Set on the router command, it applies to every model. Not switchable per
request. The text stays identical. The logprobs do not, see Server settings.

| `--spec-type`                      | drafts accepted (24 kagi points)                           | decode tok/s |
| ---------------------------------- | ---------------------------------------------------------- | ------------ |
| none / `ngram-mod`                 | ~0, `ngram-mod` matches 24 tokens, completions are shorter | ~127         |
| `ngram-simple`, size-n 3, size-m 8 | 130 of 289                                                 | ~200         |

Typing sim with `ngram-simple`:

| suite  | keystrokes saved | time to ghost p50 / p90   |
| ------ | ---------------- | ------------------------- |
| go     | 69 to 70%        | 122 to 130 / 290 to 297ms |
| svelte | 51%              | 124 / 214ms               |

Faster decoding did not move p50. The typical ghost is a few tokens, so time
to ghost is mostly time to first token. Breakdown for go (p50 of user requests
that ran to the end): ttft 62ms, of which the prompt is 38ms for 153 new tokens.
The rest is TLS (~7ms, a fresh handshake per curl), the router proxy hop and
streaming. The typing sim now prints this breakdown.

### Suffix length (qwen format)

Each keystroke changes the end of the prefix, and in PSM the suffix comes after
it, so the server re-evaluates the whole suffix every time. `format.suffix.qwen`
sets how many lines below the cursor go in. Replay with sweep and `defs`, scored
with the -0.1 gate (shown / right / chars saved):

| lines    | go (96 points) | svelte (79 points) |
| -------- | -------------- | ------------------ |
| 20 (old) | 63 / 56 / 1903 | 47 / 33 / 725      |
| 12       | 66 / 58 / 1970 | 47 / 32 / 770      |
| 8        | 66 / 58 / 1859 | 41 / 30 / 675      |
| 4        | 62 / 54 / 1687 | 42 / 31 / 715      |

12 is as good as 20, 8 starts losing on Svelte. Typing sim with 12, `ngram-simple` on:

| suite            | lines | keystrokes saved | time to ghost p50 / p90 | ttft p50 | new prompt tokens |
| ---------------- | ----- | ---------------- | ----------------------- | -------- | ----------------- |
| go (3 funcs)     | 20    | 70%              | 130 / 290ms             | 62ms     | 153               |
| go (3 funcs)     | 12    | 68%              | 105 / 164ms             | 49ms     | 110               |
| svelte (6 funcs) | 20    | 53%              | 123 / 244ms             | 70ms     | 223               |
| svelte (6 funcs) | 12    | 51%              | 105 / 188ms             | 50ms     | 110               |

### Mellum2 vs sweep

Replay with `defs`, scored at the -0.1 gate (shown / right / precision / chars saved).
Both models are about equally precise at -0.1, so one threshold works for both.

| suite  | sweep                | mellum2              |
| ------ | -------------------- | -------------------- |
| go     | 67 / 58 / 86% / 1970 | 58 / 53 / 91% / 1688 |
| svelte | 47 / 33 / 70% / 779  | 49 / 30 / 61% / 523  |
| astro  | 25 / 18 / 72% / 436  | 31 / 23 / 74% / 571  |
| yaml   | 27 / 20 / 74% / 465  | 34 / 26 / 76% / 592  |
| lua    | 15 / 14 / 93% / 332  | 15 / 12 / 80% / 303  |

Typing sim (3 funcs):

| suite | model   | keystrokes saved | time to ghost p50 / p90 |
| ----- | ------- | ---------------- | ----------------------- |
| go    | sweep   | 68%              | 105 / 164ms             |
| go    | mellum2 | 65%              | 74 / 251ms              |
| astro | sweep   | 35%              | 80 / 235ms              |
| astro | mellum2 | 61%              | 68 / 360ms              |

SPM puts the suffix first, so typing within a line re-evaluates ~2 prompt
tokens. But every new line shifts the suffix and re-evaluates the whole prompt
(~1400 tokens, ~170ms), which is the p90.

### Seed-Coder and Mellum2 Q8

Replay at the -0.1 gate (shown / right / precision / chars saved), `defs` unless noted:

| suite  | sweep                | mellum2 Q4           | mellum2 Q8           | seed                 | seed, no context     |
| ------ | -------------------- | -------------------- | -------------------- | -------------------- | -------------------- |
| go     | 67 / 58 / 86% / 1970 | 58 / 53 / 91% / 1688 | 58 / 55 / 94% / 1736 | 64 / 53 / 82% / 1750 | 67 / 56 / 83% / 1943 |
| svelte | 47 / 33 / 70% / 779  | 49 / 30 / 61% / 523  | 49 / 33 / 67% / 677  | 51 / 35 / 68% / 793  | 49 / 33 / 67% / 686  |
| astro  | 25 / 18 / 72% / 436  | 31 / 23 / 74% / 571  | 30 / 24 / 80% / 596  | 34 / 25 / 73% / 662  | 34 / 24 / 70% / 634  |
| yaml   | 27 / 20 / 74% / 465  | 34 / 26 / 76% / 592  | 32 / 29 / 90% / 656  | 40 / 35 / 87% / 896  | 39 / 34 / 87% / 884  |
| lua    | 15 / 14 / 93% / 332  | 15 / 12 / 80% / 303  | 16 / 12 / 75% / 303  | 23 / 14 / 60% / 313  | 22 / 14 / 63% / 313  |

Typing sim, only the model under test loaded (3 funcs):

| suite | model      | keystrokes saved | time to ghost p50 / p90 |
| ----- | ---------- | ---------------- | ----------------------- |
| astro | sweep      | 34%              | 84 / 223ms              |
| astro | mellum2 Q4 | 61%              | 68 / 360ms              |
| astro | mellum2 Q8 | 62%              | 157 / 519ms             |
| astro | seed       | 62%              | 138 / 637ms             |
| yaml  | sweep      | 32%              | 58 / 101ms              |
| yaml  | mellum2 Q8 | 35%              | 63 / 109ms              |
| yaml  | seed       | 34%              | 69 / 141ms              |

On Astro both SPM models save nearly twice what sweep does. The YAML typing
sim can't tell the models apart on 3 blocks, even though the replay favors seed.
Q8 buys Mellum2 precision in the replay but not keystrokes in the sim, and costs
latency. With several models loaded at once the 3090 runs out of VRAM and
latency explodes (sweep went to 727ms p50), so benches unload the rest first
(`POST /models/unload`).

### Cache reuse

`--cache-reuse 64` changed nothing. A direct test (insert one token before a
~560-token tail) reused only the part before the edit, so the tail is not being
shifted. Unclear whether the setting reaches the model process or whether this
build skips reuse for this setup.
