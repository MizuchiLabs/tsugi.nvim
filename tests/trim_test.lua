local trim = require "tsugi.trim"

local function eq(want, got)
  if not vim.deep_equal(want, got) then
    error(("want %s, got %s"):format(vim.inspect(want), vim.inspect(got)), 2)
  end
end

local T = {}

T["midline stops at newline"] = function()
  local text, done = trim.fim("resp\nfoo", { "\tEncode(); err" }, 1, 8, false, 8)
  eq("resp", text)
  eq(true, done)
end

T["midline keeps streaming until newline"] = function()
  local text, done = trim.fim("re", { "\tEncode(); err" }, 1, 8, false, 8)
  eq("re", text)
  eq(false, done)
end

T["midline drops repeated rest of line"] = function()
  local text = trim.fim("resp); err != nil {\n", { "if err := Encode(); err != nil {" }, 1, 17, false, 8)
  eq("resp", text)
end

T["midline keeps short closing paren the model wrote itself"] = function()
  local text = trim.fim("foo(bar)\n", { "x := wrap()" }, 1, 10, false, 8)
  eq("foo(bar)", text)
end

T["midline stops at a closer when more than closers follow"] = function()
  local text, done = trim.fim("r, &in); err != nil {", { "if err := readJSON() {" }, 1, 19, false, "block")
  eq("r, &in", text)
  eq(true, done)
end

T["midline runs past closers that end the line"] = function()
  local text, done = trim.fim("r, &in); err != nil {\n\treturn", { "if err := readJSON()" }, 1, 19, false, "block")
  eq("r, &in); err != nil {", text)
  eq(true, done)
end

---The pieces of a ghost for `line` with the cursor at byte `col`.
local function across(raw, line, col)
  return trim.across((trim.fim(raw, { line }, 1, col, true, "block")), line:sub(col + 1))
end

T["across puts the text around the closer that is already there"] = function()
  eq({ "r, &in", "; err != nil {" }, across("r, &in); err != nil {", "if err := readJSON()", 19))
end

T["across handles a quote and a bracket in a row"] = function()
  eq({ "hello %s", ", name", "" }, across("hello %s\", name)", "fmt.Println(\"\")", 13))
end

T["across leaves later closers alone when the text ends early"] = function()
  eq({ "hello", "" }, across("hello\"", "fmt.Println(\"\")", 13))
end

T["across keeps an escaped quote"] = function()
  eq({ [[say \"hi\" now]], ", x", "" }, across([[say \"hi\" now", x)]], "fmt.Println(\"\")", 13))
end

T["across skips a closer inside a string literal"] = function()
  eq({ "\")\"", "" }, across("\")\")\n", "fmt.Println()", 12))
end

T["across stops at the closer when the cursor is in a string"] = function()
  eq({ "lo\"", "" }, across("lo\")\n", "fmt.Println(\"hel)", 16))
end

T["across skips the closer between two lifetimes"] = function()
  eq({ "x: &'a str", " -> &'a str {" }, across("x: &'a str) -> &'a str {\n", "fn f<'a>()", 9))
end

T["across has nothing to do when the text ends before the closer"] = function()
  eq(nil, across("r, &in", "if err := readJSON()", 19))
end

T["across has nothing to do when more than closers follow"] = function()
  eq(nil, trim.across("a) + b", ") + c"))
end

T["across keeps later lines in the last piece"] = function()
  eq({ "a", " {\n\tb\n}" }, trim.across("a) {\n\tb\n}", ")"))
end

T["until_closer cuts at a closer after an apostrophe in a comment"] = function()
  local text, cut = trim.until_closer("/* don't */ x) + it's", ")")
  eq("/* don't */ x", text)
  eq(true, cut)
end

T["until_closer keeps a prefixed string whole past a closer inside it"] = function()
  local text, cut = trim.until_closer("f'a)b' + Rb'c)') + it's", ")")
  eq("f'a)b' + Rb'c)'", text)
  eq(true, cut)
end

T["until_closer leaves text alone when no closer follows the cursor"] = function()
  local text, cut = trim.until_closer("foo)", "")
  eq("foo)", text)
  eq(false, cut)
end

T["until_closer keeps brackets the text opened itself"] = function()
  eq("a(b)[c]", (trim.until_closer("a(b)[c]) + 1", ")")))
end

T["multiline stops at dedent below cursor indent"] = function()
  local lines = { "func f() error {", "\t", "}" }
  local raw = "if err != nil {\n\t\treturn err\n\t}\n\treturn nil\n}\n\nfunc g() {"
  local text, done = trim.fim(raw, lines, 2, 1, false, 8)
  eq("if err != nil {\n\t\treturn err\n\t}\n\treturn nil", text)
  eq(true, done)
end

T["multiline stops at blank line after a statement group"] = function()
  local text, done = trim.fim("a := 1\n\tb := 2\n\n\tc := 3\n", { "\t" }, 1, 1, false, 8)
  eq("a := 1\n\tb := 2", text)
  eq(true, done)
end

T["multiline stops when it reaches the next existing line"] = function()
  local lines = { "\t", "\treturn nil", "}" }
  local text, done = trim.fim("x := 1\n\treturn nil\n", lines, 1, 1, false, 8)
  eq("x := 1", text)
  eq(true, done)
end

T["multiline keeps partial last line while streaming"] = function()
  local text, done = trim.fim("if x {\n\t\tret", { "\t" }, 1, 1, false, 8)
  eq("if x {\n\t\tret", text)
  eq(false, done)
end

T["final output trims trailing whitespace"] = function()
  local text, done = trim.fim("return nil  \n", { "\t" }, 1, 1, true, 8)
  eq("return nil", text)
  eq(true, done)
end

T["block keeps a single statement"] = function()
  local text, done = trim.fim("x := load()\n\ty := 2\n", { "\t" }, 1, 1, false, "block")
  eq("x := load()", text)
  eq(true, done)
end

T["block keeps the whole block a statement opens"] = function()
  local raw = "if err != nil {\n\t\treturn err\n\t}\n\treturn nil\n"
  local text, done = trim.fim(raw, { "\t" }, 1, 1, false, "block")
  eq("if err != nil {\n\t\treturn err\n\t}", text)
  eq(true, done)
end

T["block starts at the first line with code"] = function()
  local raw = "\n\tx := 1\n\ty := 2\n"
  local text = trim.fim(raw, { "func f() {", "}" }, 1, 10, false, "block")
  eq("\n\tx := 1", text)
end

---Tokens from pairs of text and probability.
local function tokens(list)
  local out, pos = {}, 0
  for i = 1, #list, 2 do
    out[#out + 1] = { at = pos + 1, len = #list[i], logprob = math.log(list[i + 1]) }
    pos = pos + #list[i]
  end
  return out
end

T["sure keeps everything while the joint probability holds"] = function()
  eq(8, trim.sure(tokens { "foo", 0.9, "(bar)", 0.9 }, 8, 0.7))
end

T["sure cuts before the token that drops below the floor"] = function()
  eq(7, trim.sure(tokens { "foo", 0.9, "(bar", 0.9, ")", 0.5 }, 8, 0.7))
end

T["sure adds up small doubts"] = function()
  eq(2, trim.sure(tokens { "a", 0.85, "b", 0.85, "c", 0.85 }, 3, 0.7))
end

T["sure shows nothing when the first token is a guess"] = function()
  eq(0, trim.sure(tokens { "foo", 0.3, "(bar)", 0.99 }, 8, 0.7))
end

T["sure ignores tokens past the kept text"] = function()
  eq(3, trim.sure(tokens { "foo", 0.9, "\nbar", 0.1 }, 3, 0.7))
end

T["sure does not trust text without a probability"] = function()
  eq(3, trim.sure(tokens { "foo", 0.9 }, 8, 0.7))
end

T["sure counts doubt about loose tokens for a share"] = function()
  local toks = tokens { "f(\"", 0.9, "no", 0.3, " file", 0.5, "\")", 0.99 }
  eq(3, trim.sure(toks, 12, 0.7))
  eq(12, trim.sure(toks, 12, 0.7, { [4] = true, [6] = true }, 0.1))
end

T["sure still cuts loose tokens once their share adds up"] = function()
  local toks = tokens { "a", 0.2, " b", 0.2, " c", 0.2 }
  eq(3, trim.sure(toks, 5, 0.7, { true, true, true, true, true }, 0.1))
end

---The part of text that trim.message marks.
local function message(before, text)
  local marked, out = trim.message(before, text), {}
  for i = 1, #text do
    out[i] = marked[i] and text:sub(i, i) or "."
  end
  return table.concat(out)
end

T["message is the first string of a call that reports"] = function()
  eq(".no file\".......", message("slog.Error(", "\"no file\", \"err\""))
end

T["message goes on from a string the cursor is in"] = function()
  eq("to open\"......", message("return fmt.Errorf(\"failed ", "to open\", err)"))
end

T["message is not a string in a call that reports nothing"] = function()
  eq("............", message("os.Getenv(", "\"HOME PATH\")"))
end

T["message is not a key or a table field inside the call"] = function()
  eq("...........", message("log.Println(m[", "\"some key\"]"))
  eq("......", message("vim.notify(msg, { title = \"", "A b\" }"))
end

T["message is not a string outside of a call"] = function()
  eq(".......", message("local warning = ", "\"oh no\""))
end

T["message keeps an escaped quote and ends at the real one"] = function()
  eq([[.a \"b\" c".]], message("panic(", [["a \"b\" c")]]))
end

T["message does not reach into the next line"] = function()
  eq(".no\".............", message("t.Fatal(", "\"no\")\n\tx := \"a b\""))
end

return T
