# Introduction

Carla gives you the control of C without its hidden parts: the layout of your data, the calls to the system and what runs at compile time are all written in the source.

It is a multi-paradigm systems language with its own backend, Morgana. There is no LLVM to install, no libc to link and no runtime to start: a hello world is a static binary of about 14 KiB.

- **Explicit.** No implicit conversions and no hidden allocations in the core language.
- **One keyword, one meaning**, whatever the context.
- **Tuples instead of structs**, with behavior attached by `extend`.
- **Reflection at compile time.** Names, sizes and notes of a type become plain values in your program.
- **The same source for a PC and for a chip.** `constexpr` picks the block that each target needs.

Carla is in alpha: expect breaking changes, and read [known limitations](carla/known-limitations) before a serious project.

## References
- Getting started|carla/getting-started
- Source code|https://github.com/devlucasfs/carla

# Getting started

From nothing to a native binary in four commands, and the project has only files that you can read.

Install Carla with this command, on Linux. It compiles everything from source into `~/.carla`, and tells you if a tool is missing:

```shell
bash <(curl -fsSL https://raw.githubusercontent.com/devlucasfs/carla/main/install.sh)
```

On Windows, use the [installer](https://github.com/devlucasfs/carla-windows-installer/releases).

## Your first project

Three commands take you from an empty folder to a native binary:

```shell | run
mkdir hello && cd hello
carla init      # creates src/main.crl, target.eva, Sake and core/constexpr.lua
carla build     # the result goes to target/
```

A complete program:

```carla file:src/main.crl
const io := @import("stdio");

@_start
int main = fn() {
    let language := "Carla";
    io.printf("Hello, World in %!\n", language);
    0
}
```

```output
Hello, World in Carla!
```

`@_start` brings the entry point that calls `main`. The last expression, `0`, is the exit code.

## How to read the examples

To stay short, the other examples leave out the imports of `basic` and `stdio` (as `io`) and the `main` function: the lines after `-- in main` go inside `main`. The **Copy** button of those examples gives you the whole program, ready to build.

## References
- target.eva|eva/project-files
- Sake|sake/overview

# Variables and constants

`:=` infers the type and `const` disappears at compile time, so short code doesn't cost you anything at run time.

```carla
const limit := 4 * 1024;      -- compile-time constant

-- in main
let a := 5;                   -- inferred type
int b = 6;                    -- explicit type
int c;                        -- declared now, assigned later
c = a + b;
c += 1;
c++;
io.printf("% %\n", c, limit);
```

```output
13 4096
```

A constant has no address: each use of it is the value itself, so it can also be the size of an array (`.[int; limit]`).

A constant can also say its type, `const limit: uint8 = 200;`, and live inside a function. Only constants are global: a program has no variables outside its functions.

`let` and `var` declare the same variable. The difference between them only shows in a [binding](carla/if), and both can be assigned again. A parameter can't: copy it to a variable to change it.

## No implicit conversions

A literal adapts to the type it is used with. Anything else needs `as`, so a truncation is always visible in the code:

```carla
-- in main
let big := 300;
let small := big as ubyte;
io.printf("%\n", small);
```

```output
44
```

## Footer
Group expressions with `.( )`. `as` reads a whole type, so write `.(x as int) * 2`: without the group, `int *` would be read as a pointer type.

# Literals and text {#literals}

What you write is what you get: a number keeps all its digits until it has a type, and two texts side by side are one text, joined at compile time.

```carla
const name := "Carla";

-- in main
io.printf("% % % %\n", 255, 0xFF, 0o377, 0b1111_1111);
io.printf("% % %\n", 1e3, .5, 1.5e-3);
io.println("Hello, " name "!" " One text, no call.");
io.println("tab:\there, quote: \", backslash: \\, byte: \x41");
```

```output
255 255 255 255
1000.0 0.5 0.0015
Hello, Carla! One text, no call.
tab:	here, quote: ", backslash: \, byte: A
```

| Literal | Type |
| --- | --- |
| `12`, `0xFF`, `0o17`, `0b1010_0101` | `int`, or the type it is used with. `_` separates the digits of the ones with a prefix |
| A number that doesn't fit in 64 bits | The smallest wide integer that holds it |
| `1.5`, `.5`, `1e3`, `1.5e-3` | `float64`, or the type it is used with |
| `true`, `false` | `bool` |
| `"text"` | `c_strz` |
| `nil`, `nullptr` | The address 0, a `generic_ptr` that compares with any pointer |

The escapes are `\n`, `\r`, `\t`, `\0`, `\\`, `\"` and `\xNN`. There is no literal for a character: `"a"[0]` is one.

## Comments

`--` starts a comment that goes to the end of the line. Glued to a name and followed by `;`, it is the decrement:

```carla
-- in main
let x := 5;  -- a comment
x--;         -- a decrement, and a comment
io.printf("%\n", x);
```

```output
4
```

# Operators

They are the ones of C, minus the surprises: a comparison is a `bool`, the bitwise operators bind tighter than it, and a chain such as `a < b < c` is an error instead of a bug.

```carla
-- in main
let a := 17;
let b := 5;
io.printf("% % % % %\n", a + b, a - b, a * b, a / b, a % b);
io.printf("% % % % %\n", a & b, a | b, a ^ b, a << 2, a >> 2);
io.printf("% % %\n", a > b && b > 0, a < b || b == 5, !true);
io.printf("%\n", .(a + b) * 2);
```

```output
22 12 85 3 2
1 21 20 68 4
1 1 0
44
```

From the ones that bind less to the ones that bind more:

| Operators | Use |
| --- | --- |
| `\|\|` | Or; the right side only runs when it is needed |
| `&&` | And; the same |
| `==` `!=` `<` `<=` `>` `>=` | Comparisons, which give a `bool` and can't be chained |
| `\|` | Bitwise or |
| `^` | Bitwise xor. `x ^ -1` inverts all the bits: there is no `~` |
| `&` | Bitwise and |
| `<<` `>>` | Shifts; `>>` keeps the sign of a signed number |
| `+` `-` | Sum and subtraction |
| `*` `/` `%` | Product, division and remainder. Between integers the division truncates |
| `as` | Conversion to a type |
| `-x` `!x` `&x` `&&x` | Negative, not, address, address of a temporary |
| `x.*` `x->0` `x[i]` `x.f()` `x::f()` | Access |

## Assignment

`=`, `+=`, `-=`, `*=`, `/=`, `%=`, `&=`, `|=`, `^=`, `<<=`, `>>=`, `++` and `--` are statements and not values, so an `=` never hides inside a condition.

A function can be called only for what it does. If it returns something that nothing uses, the compiler gives a warning, and `_ =` says that it's on purpose:

```carla
int save = fn(c_strz name) { io.printf("saved %\n", name); 0 }

-- in main
_ = save("notes");
defer _ = save("the end");
```

```output
saved notes
saved the end
```

`syscall!`, `atomic!` and the builtins, such as `@setfield`, give no warning.

```carla
-- in main
let flags := 0b0001;
flags |= 0b0100;
flags <<= 1;
flags++;
io.printf("%\n", flags);
```

```output
11
```

## Footer
`.( )` groups. Plain parentheses are only for calls and parameters, so a group is never confused with one.

# Types

The width of a number is part of its name, from 8 to 2048 bits, so the same code means the same thing on every machine.

| Types | Meaning |
| --- | --- |
| `int`, `uint` | Integer with the size of the target's word |
| `int8` `byte` `ibyte`, `uint8` `ubyte` `char` | 8 bits |
| `int16` `short` `ishort`, `uint16` `ushort` | 16 bits |
| `int32` `word` `iword`, `uint32` `uword` | 32 bits |
| `int64` `long` `ilong`, `uint64` `ulong` | 64 bits |
| `int128` to `int2048`, `uint128` to `uint2048` | Wide integers, where the target has them |
| `float16` `half`, `float32` `float`, `float64` `double` | IEEE 754 floating point |
| `float128` to `float1024` | Floating point with 34, 71, 147 and 300 digits |
| `bool` | `true` / `false` |
| `T*`, `generic_ptr`, `fn_ref` | Typed pointer, untyped pointer, function address |
| `c_strz` | NUL-terminated text, the type of `"..."` |
| `string`, `heap_string` | Length and pointer, from `basic` |

```carla
-- in main
let third := 1.0 / 3.0;
let small := third as float;
io.printf("% % %\n", third, small, .(third * 10.0) as int);
```

```output
0.3333333333333333 0.33333334 3
```

Floats print with the fewest digits that give the same number back.

# Type names {#using}

`using` gives a name to a type, and the name is a type of its own: an `Id` isn't passed by accident where a `Price` goes.

```carla
using Id = int;
using Point = |int, int|;

Id next_id = fn(Id last) { .(last as int + 1) as Id }

-- in main
let id := next_id(41 as Id);
let p := Point { 3, 4 };
io.printf("% %, % bytes\n", @typename(id), id as int, @sizeof(Point));
io.printf("%\n", sizeof(int32));
```

```output
Id 42, 16 bytes
4
```

Going from a type to its other name needs `as`, which costs nothing when both have the same layout. `sizeof(T)` is the short form of `@sizeof`.

## Types inside types

A `using` inside `extend` belongs to the type, and is read with a dot:

```carla
using Buffer = |generic_ptr, uint|;
extend Buffer { using Size = uint16; }

-- in main
Buffer.Size n = 512 as Buffer.Size;
io.printf("%\n", n as int);
```

```output
512
```

`ns_using` does the same as `using`.

# Wide numbers {#wide-numbers}

Integers of up to 2048 bits are ordinary numbers in Carla. In C you would bring a library such as GMP and give up the operators.

```carla
-- in main
let big := .(1 as uint256) << 200;
int1024 debt = -5;
float128 third = .(1 as float128) / 3;
io.printf("%\n%\n%\n", big + 1, debt * 1000000007, third);
```

```output
1606938044258990275541962092341162602522202993782792835301377
-5000000035
0.3333333333333333333333333333333333
```

Each target has its own limit: x86_64 and LLVM go up to 2048 bits, AVR and Xtensa up to 64. A type that the target doesn't have is a compile error, never a wrong result.

## Footer
Integers are native code (chains of `adc`, `mul`, SSE2 copies). The wide floats are functions of the library `wide`, and much slower than `float64`. A program that doesn't use these numbers doesn't carry them.

# Functions

A function is a declaration like any other, whose value is a `fn`. You learn one form and it works at the top level, inside `extend` and inside a namespace.

```carla
int implicit = fn(int x) { x + 1 }            -- last expression, no `;`
int explicit = fn(int x) { return x + 2; }    -- keyword, always with `;`
int one_line = fn(int x) -> x + 3;            -- single expression

-- in main
io.printf("% % %\n", implicit(1), explicit(1), one_line(1));
```

```output
2 3 4
```

Parameters of the same type can share it, `fn(int w, h)`. Use `return` for early exits:

```carla
int clamp = fn(int x) {
    if x > 100 : return 100;
    if x < 0 : return 0;
    x
}

-- in main
io.printf("% % %\n", clamp(500), clamp(-3), clamp(42));
```

```output
100 0 42
```

## Several values

A function returns several values as a tuple. No output pointers and no struct made just for the return:

```carla
|int, bool| find = fn(int x) {
    if x > 2 { return x * 2, true; }
    0, false
}

-- in main
if let value, ok := find(4); ok { io.printf("%\n", value); }
```

```output
8
```

## Nothing

A `void` function ends by itself. `return;` leaves it before that, and `_` is the implicit form: the last thing of a block, without `;`.

```carla
void countdown = fn(int n) {
    if n < 0 { io.println("negative"); return; }
    if n == 0 { io.println("liftoff"); _ }
    io.printf("%\n", n);
    countdown(n - 1);
}

-- in main
countdown(2);
countdown(-1);
```

```output
2
1
liftoff
negative
```

`void f = fn() -> _;` is a function that does nothing.

## References
- Pass a function to another|carla/fn-ref
- Use a function of C|carla/unfold

# If and else {#if}

An `if` can be a statement, a value or a binding with a condition, so a result and its check stay together.

```carla
c_strz size_of = fn(int x) {
    if x > 100 { "big" } else if x > 10 { "medium" } else { "small" }
}

-- in main
io.println(size_of(50));
```

```output
medium
```

Conditions must be `bool`: write `x != 0`, not `x`. That is one class of C bugs that doesn't compile here.

## Without a block

`:` replaces the braces when the body is a single statement. In the `else` it's optional:

```carla
-- in main
let x := 5;
if x > 9 : io.println("huge"); else : io.println("not huge");
if x == 1 : io.println("one"); else if x == 5 : io.println("five"); else : io.println("other");
```

```output
not huge
five
```

## As a value

An `if` with an `else` is an expression, and can go anywhere that one can. Only the branch that is chosen runs.

```carla
int sign = fn(int n) { return if n < 0 : -1 else if n == 0 : 0 else 1; }

-- in main
let age := 17;
let kind := if age >= 18 : "adult" else "minor";
io.printf("% %\n", kind, sign(-9));

let total := 100 + if age > 12 { let extra := age * 2; extra } else { 0 };
io.printf("% %\n", total, .(if age > 12 : 1 else 2) + 10);
```

```output
minor -1
134 11
```

Both branches need a value of the same type. A literal takes the type of the other branch, and `nullptr` the type of the other pointer. The value of an inline `else` goes on as far as it can, so group the `if` with `.( )` to use it in the middle of a calculation.

## With a binding

`let` keeps the names inside the `if`; `var` leaves them in the surrounding scope; `_` ignores a value.

```carla
|int, c_strz| parse = fn(int x) {
    if x < 0 { return -1, "negative number"; }
    x, nullptr
}

-- in main
if let value, err := parse(-4); err != nullptr { io.println(err); }

if var n, _ := parse(8); false {}
io.printf("%\n", n);
```

```output
negative number
8
```

## The same name again

A `var` can take the name of any other variable of the function, also with another type. Names like `err` don't need a number at the end.

```carla
using File = |int|;
extend File { void close = fn(self) { io.printf("closed %\n", self->0.*); } }

|File, c_strz| open = fn(int id) { return File { id }, "ok"; }
|int, bool| size_of = fn(File* f) { return f->0.* * 100, true; }

void work = fn() unsafe! {
    if var file, err := open(1); false {}
    defer file.close();
    if var size, err := size_of(&file); false {}      -- `err` was a `c_strz`, now it's a `bool`
    io.printf("% %\n", size, err);

    if var file, err := open(2); false {}             -- the first file is closed here
    defer file.close();
    io.println(err);
}

-- in main
work();
```

```output
100 1
closed 1
ok
closed 2
```

- **It's another variable.** A pointer to the old one still points to the old one, and in an inner block the old one comes back at the end of the block.
- **The `defer`s of the old one** that are in the same block run right after the new one has its value, and only once. In a `while var` or a `for var` they wait for the end of the block.
- **It gives a warning,** that says the type before and after. `unsafe!;` at the top of a file turns it off in that file, and `fn() unsafe! { ... }` in one function. It turns off nothing else.

A `let` never takes a name that is in use.

## Together with nopanic!

`unsafe!`, [nopanic!](carla/panic) and [volatile!](carla/volatile) go after the parameters, in any order and each one once:

```carla
|int, bool| half_of = fn(int x) { if x < 0 { panic!("negative"); } x / 2, true }
|int, c_strz| read = fn(int x) { x, "ok" }

int safe_half = fn(int n) nopanic! unsafe! {
    if var value, err := read(n); false {}
    if var value, err := half_of(value); false {}     -- no warning
    value
}

-- in main
io.printf("% %\n", safe_half(8), safe_half(-8));
```

```output
4 0
```

`nopanic!` stops the panic, so the second call gives zero. `unsafe!` only turns the warning off: the code that is generated is the same.

## Footer
`if var ...; false {}` is the idiom that destructures a tuple into the current scope.

# Switch

Cases never fall through, one arm can match several values, and `where` adds a guard: the forgotten `break` of C can't happen.

```carla
c_strz describe = fn(int status) {
    switch status {
        case 200: "ok"
        case 301, 302: "redirect"
        case let code where code >= 500: "server error"
        default: "unknown"
    }
}

-- in main
io.println(describe(200));
io.println(describe(302));
io.println(describe(503));
io.println(describe(404));
```

```output
ok
redirect
server error
unknown
```

| Form | Matches |
| --- | --- |
| `case 1:` | One value. A literal takes the type of what is in the `switch`, such as a `char` |
| `case 1, 2, 3:` | Any of the values |
| `case 1, 2 where cond:` | One of the values, if the guard is also true |
| `case let x:` | Anything, with the value bound to `x` |
| `case let x where cond:` | Anything that passes the guard |
| `default:` | Whatever is left |

# Enums {#enum}

A value that is one of a few names. In the machine it is a number, and in your code it can't be anything else by accident.

```carla
using Parity = enum { none, even = 2, odd };

Parity other = fn(Parity p) {
    switch p {
        case .none: .none
        case .even: .odd
        default: .even
    }
}

-- in main
let p := Parity.even;
if other(p) == .odd { io.println("odd"); }
io.printf("% %\n", p as int, p != .none);
```

```output
odd
2 1
```

The first name is 0, and one without a number has the one before plus 1. `.even` takes the type of the place where it goes: an argument, a `return`, a comparison, a `case`. Where nothing says the type, as in `let p := .even;`, write `Parity.even`.

A number isn't a `Parity`, nor the opposite: `as` goes from one to the other. It is a `uint8` in the memory if its values fit, and `enum[16] { ... }` asks for another size.

## Footer
`as` doesn't look if the number has a name, and the hardware can also give one that has none: a `switch` over it should have a `default`.

## References
- Registers with fields|carla/register-types

# Loops

Ranges for counting, `while let` for reading until something ends, and the C form when you need it. All of them compile to the same machine code as a hand-written loop.

```carla
-- in main
for let i : 0..3 { io.printf("% ", i); }             -- range, end not included
for 0..2 { io.print("x "); }                          -- no variable
for int i = 0; i < 6; i += 2 { io.printf("% ", i); }  -- C style
for uint8 i : 1..=3 { io.printf("% ", i); }           -- end included, and a type
io.println("");
```

```output
0 1 2 x x 0 2 4 1 2 3
```

`for ;; { ... }` never ends by itself. The C form also takes a binding, with a name for each value:

```carla
|int, int| limits = fn() { 1, 5 }

-- in main
for let low, high := limits(); low < high; low++ { io.printf("% ", low); }
```

```output
1 2 3 4
```

## While

With a binding, the expression runs again on every turn:

```carla
int next = fn(int x) { x + 1 }

-- in main
let i := 0;
while i < 3 { i++; }
while let n := next(i); n < 8 { i = n; }
io.printf("%\n", i);
```

```output
7
```

## Repeat

The body runs before the test, so it always runs at least once. The final `;` is required.

```carla
-- in main
let i := 10;
repeat {
    io.printf("i is %\n", i);
    i++;
} while i < 3;
```

```output
i is 10
```

`break` and `continue` work in every loop, and all of them accept the `:` form.

# Value blocks

A variable can be computed by its own block. The temporary names stay inside it, so the function around it stays readable.

```carla
-- in main
let age := 20;

let next_decade := { int ->
    let tens := age / 10;
    tens * 10 + 10
};

let label := { c_strz ->
    switch age {
        case let n where n < 18: "minor"
        default: "adult"
    }
};

io.printf("% %\n", next_decade, label);
```

```output
30 adult
```

# Defer

Write the cleanup next to the allocation. `defer` runs a call when the function ends, whatever `return` was taken, and the last one runs first.

```carla
void bye = fn(c_strz who) { io.println(who); }

-- in main
defer bye("first deferred");
defer bye("second deferred");
io.println("body");
```

```output
body
second deferred
first deferred
```

A more useful one, with memory:

```carla
-- in main
let text := io.sprintf("% + % = %", 2, 3, 2 + 3);
defer text.deinit();
io.println(text);
```

```output
2 + 3 = 5
```

Inside the body of an `if` or of a loop, it runs at the end of that body, on every turn.

# Panic {#panic}

For what can't go on: an index that makes no sense, a state that shouldn't exist. `panic!` writes the reason and the place, and ends the program with the code 101. For an error that the caller can handle, [return it](stdlib/errors).

```carla
int percent = fn(int part, int all) {
    if all == 0 { panic!("percent of nothing"); }
    part * 100 / all
}

-- in main
io.printf("%\n", percent(1, 4));
io.printf("%\n", percent(1, 0));
```

```output
25
[exit 101]
```

The message goes to the standard error, with the file, the line and the column:

```text
panic at src/main.crl:5:19: percent of nothing
```

## A function that never panics

A `nopanic!` function always comes back. If it panics, or anything that it calls does, the `defer`s on the way run and it returns zero:

```carla
void closing = fn(c_strz what) { io.printf("closing %\n", what); }

int read_all = fn(int size) {
    defer closing("the file");
    if size > 100 { panic!("too big"); }
    size * 2
}

int safe_read = fn(int size) nopanic! { read_all(size) + 1 }

-- in main
io.printf("%\n", safe_read(10));
io.printf("%\n", safe_read(500));
io.println("still here");
```

```output
closing the file
21
closing the file
0
still here
```

It is made when compiling, with a second version of the functions that can panic. There is no table to unwind, it works in the microcontrollers, and a program without `nopanic!` pays nothing.

The zero doesn't say if there was a panic or if the answer was really 0. When that matters, return `|T, bool|`, with `true` in the way that went well.

## Before the end

A function called `on_panic` receives the reason and the place:

```carla
void on_panic = fn(c_strz why, c_strz place) { io.printf("saving everything: %\n", why); }

-- in main
panic!("no more memory");
```

```output
saving everything: no more memory
[exit 101]
```

## On a board

| Board | What happens |
| --- | --- |
| ESP32 | Writes the message and restarts |
| STM32 | Writes the message to the serial port and stops there |
| Arduino Uno | Stops there, with the interrupts off and without a message. Use `on_panic` to write it |

## Footer
A panic inside a library that was already compiled can't be stopped. A function called by its address from a `nopanic!` has to be `nopanic!` too, and the compiler says so.

# Tuples

Carla has no `struct` or `union`. A tuple groups data in declaration order, with a layout that you can predict and measure.

```carla
using Person = |int, c_strz|;

Person make = fn() { 7, "Lucas" }
void birthday = fn(Person* p) { p->0.* += 1; }

-- in main
let p := make();
birthday(&p);

let q := Person { 30, "Ana" };         -- built in place

if let age, name := p; true { io.printf("% %\n", name, age); }
if let age, name := q; true { io.printf("% %\n", name, age); }
```

```output
Lucas 8
Ana 30
```

`p->0` is a pointer to member 0 and `p->0.*` is the member itself, to read or write. It also works on the variable: `q->0.*`. The type doesn't need a name: `|int, bool| { 12, false }`.

## Footer
A variable with a tuple or an array refers to its data: after `let b := a;`, a change through `b` is seen in `a`. For another one, build it again from the members.

## References
- Give the members names|carla/notes
- Add functions to it|carla/extend

# Arrays

An array lives where you declare it and has its size in its type. `{::}` only reserves the space, for a buffer that you are going to fill anyway.

```carla
-- in main
let a := .[int32; 3] { 1, 2, 3 };
a[1] = 20;

let sum := 0 as int32;
for let i : 0..3 { sum += a[i]; }

let buffer := .[ubyte; 16] {::};      -- only reserves the space
buffer[0] = 9;

io.printf("% %\n", sum, buffer[0]);
```

```output
24 9
```

## Arrays of arrays

The inner braces don't repeat the type. `.[T; N]*` is a pointer to an array:

```carla
int last = fn(.[int; 3]* list) { list.*[2] }

-- in main
let grid := .[.[int; 2]; 2] { { 1, 2 }, { 3, 4 } };
let list := .[int; 3] { 7, 8, 9 };
io.printf("% %\n", grid[1][0], last(&list));
```

```output
3 9
```

An index that is a literal is checked: `list[5]` doesn't compile. One that is only known at run time isn't.

# Pointers and memory {#pointers}

Reading through a pointer is `p.*`, after the name, so a chain reads from left to right instead of from the inside out.

```carla
-- in main
let x := 1;
let p := &x;        -- address of a variable
p.* = 10;           -- write through it
let t := &&5;       -- address of a temporary
io.printf("% %\n", x, t.*);
```

```output
10 5
```

Sums on a pointer count elements, as in C, and `p[i]` is `.(p + i).*`:

```carla
-- in main
let list := .[int; 4] { 1, 2, 3, 4 };
let first := &list as int*;
let last := first + 3;
io.printf("% %\n", first[1], last.*);

let nothing := nil as int*;
if nothing == nil : io.println("null");
```

```output
2 4
null
```

`generic_ptr` is a pointer without a type: give it one with `as` before you read it.

## The heap

`alloc(size)` gives zeroed memory and `dump(ptr)` gives it back. On Linux they are direct system calls, without a libc:

```carla
..@import("memory");

-- in main
let squares := alloc(32 as ulong) as int*;
defer dump(squares as byte*);

for let i : 0..4 { squares[i] = i * i; }
io.printf("% % %\n", squares[1], squares[2], squares[3]);
```

```output
1 4 9
```

# Extensions {#extend}

`extend` gives methods to any type, including `int`. You get the ergonomics of objects while the data stays a plain tuple, without a vtable or a hidden field.

```carla
using Person = |int, c_strz|;

extend Person {
    Person make = fn(int age, c_strz name) { age, name }
    void birthday = fn(self) { self->0.* += 1; }
    void show = fn(self) {
        if let age, name := self.*; true { io.printf("% is %\n", name, age); }
    }
}

extend int {
    int twice = fn(self) { self.* * 2 }
}

-- in main
let p := Person.make(17, "Lucas");     -- no self: called on the type
p.birthday();
p.show();
Person.show(&p);                        -- the same call, written out
Person.make(3, "Ana")::show();          -- `::` accepts a temporary
io.printf("%\n", 21::twice());
```

```output
Lucas is 18
Lucas is 18
Ana is 3
42
```

## Arrays of every length

`N` is available inside:

```carla
extend .[int32; N] {
    int32 sum = fn(self) {
        let total := 0 as int32;
        for let i : 0 as ulong..N { total += self.*[i]; }
        total
    }
}

-- in main
let a := .[int32; 3] { 1, 2, 3 };
io.printf("%\n", a.sum());
```

```output
6
```

# Concepts

A concept says what a type must be able to do. A function names a type with `<T: Concept>` once, and the concept holds in all of it. The compiler checks it where you call the function, so the error is about your type, not about line 40 of somebody's template.

```carla
concept Shape = T where (int) T.area() && (bool) T.fits_in(T);

using Box = |int, int, int|;
extend Shape for Box {
    int area = fn(self) { self->0.* * self->1.* }
    bool fits_in = fn(self, Box other) { let o := &other; self->0.* <= o->0.* && self->1.* <= o->1.* }
}
extend Shape for int {                        -- a square with this side
    int area = fn(self) { self.* * self.* }
    bool fits_in = fn(self, int other) { self.* <= other }
}
Box make_box = fn(int w, h) { return w, h, 0; }

T biggest = fn<T: Shape>(T a, T* b, T c) {
    let best := a;
    if b.*.area() > best.area() { best = b.*; }
    if c.area() > best.area() { best = c; }
    best
}

-- in main
let big := make_box(4, 5);
let box := biggest(make_box(2, 3), &big, make_box(1, 1));
let side := 8;
io.printf("% %\n", box.area(), biggest(3, &side, 5));
```

```output
20 8
```

The names after `where` are the methods, with what they return in parentheses and what they receive after. The type can be of any size, a tuple included.

## Extend a concept for a type

`extend Shape for Box { }` is an [extend](carla/extend) that also promises something: everything that `Shape` asks for has to be there, with the right types, and nothing else. A plain `extend Box { }` with the same methods is enough to be a `Shape` too, but nobody checks it until the first call.

```carla | fails
concept Shape = T where (int) T.area();

extend Shape for int { int size = fn(self) { self.* } }

-- in main
io.println("never here");
```

```output
`.size` isn't of `Shape`: put it in an `extend int`
```

## More than one

`+` joins concepts, in a function, in an `extend` and in a concept of its own:

```carla
concept Shape = T where (int) T.area();
concept Named = T where (c_strz) T.name();
concept Solid = Shape + Named;

using Square = |int|;
extend Shape + Named for Square {
    int area = fn(self) { self->0.* * self->0.* }
    c_strz name = fn(self) { "square" }
}
extend Shape for int { int area = fn(self) { self.* } }
Square square_of = fn(int side) { return side,; }

void show = fn<T: Solid>(T* it) { io.printf("% %\n", it.*.name(), it.*.area()); }
int both = fn<A, B>(A: Shape a, B: Shape + Named b) { a.area() + b.area() }

-- in main
let s := square_of(3);
show(&s);
io.printf("%\n", both(1, s));
```

```output
square 9
10
```

The concept can also go beside the parameter, as in `both`. Say it in one of them, and it is valid for every `T` of the function.

## Nothing, or only a mark

`concept Any = T where _;` asks for nothing, so every type has it. A concept without `where` is a mark, like the `Send` and `Sync` of Rust: only a type with an `extend` for it has it, even if it's empty.

```carla | fails
concept Send = T;
extend Send for int { }

void give = fn<T: Send>(T _v) { io.println("given"); }

-- in main
give(5);
give(2.5);
```

```output
Type `float64` does not satisfy concept `Send`: there is no `extend Send for float64 {}`
```

## Footer
`&&` goes between the methods of a `where`, and `+` between concepts.

## References
- What happens inside of the function|carla/generics
- The concepts that already exist|stdlib/concepts

# One function for every type {#generics}

A function with `<T: Concept>` is compiled once, whatever the types that call it. The caller sends a hidden table with the size of `T` and the address of its methods, so ten types don't make the program ten times bigger.

```carla
concept Any = T where _;
concept Order = T where (int) T.compare(T);
extend Order for int { int compare = fn(self, int other) { self.* - other } }

void swap_them = fn<T: Any>(T* a, T* b) { let old := a.*; a.* = b.*; b.* = old; }

int bytes_of = fn<T: Any, U: Any>(T* _a, U* _b) { @sizeof(T) + @sizeof(U) }

T most = fn<T: Order>(T* list, int count) {
    let best := list[0];
    let i := 1;
    while i < count { if list[i].compare(best) > 0 { best = list[i]; } i++; }
    best
}

-- in main
let x := 1 as int8; let y := 2 as int8;
swap_them(&x, &y);
io.printf("% %\n", x, y);

let wide := 5.0;
io.printf("%\n", bytes_of(&x, &wide));

let list := .[int; 4] { 3, 9, 4, 1 };
io.printf("%\n", most(&list as int*, 4));
```

```output
2 1
9
9
```

`T` comes from the arguments, so at least one parameter has to mention it. A number without an `as` takes the type of the other arguments.

## What a T can do

Inside of the function nobody knows which type `T` is. You can copy it, return it, keep it in a variable, walk a `T*`, ask for `@sizeof(T)`, call the methods of its concepts and pass it to another function that asks for the same or less. What needs the type itself is an error:

```carla | fails
concept Any = T where _;
bool less = fn<T: Any>(T a, b) { a < b }

-- in main
io.printf("%\n", less(1, 2));
```

```output
operator Lt doesn't apply to `T`: inside of the function only the methods of its concepts are known (e.g. `a.compare(b) < 0`, with `T: Ordered`)
```

The same goes for `printf` of a `T`, a cast such as `0 as T`, `@typename(T)`, and a tuple or an array with a `T` inside. Ask for a method that does it: `Summed` of [concepts](stdlib/concepts) has `zero` and `plus`.

## What it costs

A call through the table for each method, one or two nanoseconds. It doesn't show in a sort of texts, and it does in a loop that only adds numbers. Where that matters, write the function for the type, or repeat it with [@for](carla/norn-control):

```carla
@for t in (int, float64) {
    $t sum_all = fn($t* list, int count) {
        let sum := 0 as $t;
        let i := 0;
        while i < count { sum += list[i]; i++; }
        sum
    }
}

-- in main
let list := .[float64; 3] { 1.5, 2.0, 4.0 };
io.printf("%\n", sum_all(&list as float64*, 3));
```

```output
7.5
```

## The address

Inside of a function that has the `T`, `::name<T>` is the address of another one. A call by address doesn't add the hidden table, so send it first, with `@vtable(T)`:

```carla
concept Shape = T where (int) T.area();
extend Shape for int { int area = fn(self) { self.* * self.* } }

void show_area = fn<T: Shape>(T* v) { io.printf("%\n", v.*.area()); }

void later = fn<T: Shape>(T* v) {
    let f := ::show_area<T>;
    fn f(@vtable(T), v);
}

-- in main
let side := 4;
later(&side);
```

```output
16
```

The table lasts as long as the call that brought it: don't keep its address.

## Footer
A method can't have type parameters of its own: write it as a function. For a whole type that changes with `T`, use a [macro](carla/macros), as `VEC` and `MAP` of [containers](stdlib/containers) do.

## References
- Say what `T` has to do|carla/concepts
- Function addresses|carla/fn-ref

# Overloads

Functions can share a name when their parameters differ, so callers don't need to remember `show_int` and `show_text`. The choice is made at compile time.

```carla
void show = fn(c_strz text) { io.println(text); }
void show = fn(int n) { io.printf("number %\n", n); }

-- in main
show("text");
show(5);
```

```output
text
number 5
```

# Variadic functions {#variadics}

The function knows how many arguments it got and, with `dyn`, the type of each one. `va_arg` of C knows neither.

```carla
int sum = fn([]int nums) {
    if var count, list := nums; false {}
    let total := 0;
    for let i : 0 as ulong..count { total += list[i]; }
    total
}

void kinds = fn([]dyn) {
    if var count, types, values := varargs; false {}
    for let i : 0 as ulong..count { io.println(types[i]); }
}

-- in main
io.printf("% %\n", sum(1, 2, 3), sum());
kinds(1, "a", true);
```

```output
6 0
int
c_strz
bool
```

`[]T` takes any number of `T`s. `[]dyn` takes values of any type, with their type names. Without a name, the parameter is called `varargs`.

# Function addresses {#fn-ref}

A function can be an argument, as in C, but the call says it: `fn f(...)` calls an address and `f(...)` calls a name, so you always know which one you are reading.

```carla
extend int { void show = fn(self) { io.printf("int %\n", self.*); } }

void greet = fn(c_strz who, int times) { io.printf("% x%\n", who, times); }
void apply = fn(fn_ref f) { fn f("Ana", 2); }

-- in main
apply(::greet);                 -- `::name` is the address

let g := ::greet;               -- it can be in a variable
fn g("Lucas", 1);

let show := ::int.show;         -- a method takes a pointer to its value
let n := 5;
fn show(&n);
```

```output
Ana x2
Lucas x1
int 5
```

## Footer
A `fn_ref` is only an address: the arguments aren't checked and the call gives no value back, so write the result through a pointer. There are no closures and no functions without a name, and an overloaded name has no single address. A function with a [concept](carla/generics) gives its address as `::name<T>`, inside of another one that has the `T`.

# Declarations {#unfold}

Functions can be used before the line where they are written, because the precompiler declares them for you. `unfold` is that declaration, for when you need it by hand.

```carla
unfold int is_odd = fn(int n);

int is_even = fn(int n) { if n == 0 { 1 } else { is_odd(n - 1) } }
int is_odd  = fn(int n) { if n == 0 { 0 } else { is_even(n - 1) } }

-- in main
io.printf("% %\n", is_even(10), is_odd(10));
```

```output
1 0
```

| Form | Use |
| --- | --- |
| `unfold T name = fn(...);` | The function comes later in the same program |
| `extern T name = fn(...);` | The function comes from another program, such as a library of C |
| `export T name = fn(...) { ... }` | Keeps the raw name of the symbol, so that others can link it. It can't have overloads |

## From C and to C

```carla
export int triple = fn(int x) { x * 3 }   -- `long triple(long)`, for a header of C

-- in main
io.printf("%\n", triple(14));
```

```output
42
```

An `extern` needs its library at link time: `carla build -l shared:m`, or the field `libs` of the [artifact](carla/build).

# Namespaces and symbols {#namespaces}

Group names without prefixes, and give a symbol a second name without a wrapper function: `set_symbol!` costs no call.

```carla
namespace math {
    int twice = fn(int x) { x * 2 }
    int four_times = fn(int x) { twice(twice(x)) }
    namespace deep { int thrice = fn(int x) { x * 3 } }
}

set_symbol! dup = math.twice;        -- another name for the same symbol
set_symbol! m = math;                -- works for namespaces too

-- in main
io.printf("% % % %\n", math.four_times(2), math.deep.thrice(2), dup(4), m.twice(5));
```

```output
8 6 8 10
```

Types, constants and `extend` can also go in a namespace. The same namespace can be opened more than once, and inside it its names don't need the prefix.

# Macros

The precompiler, Norn, repeats code for you before the compiler sees it. It is the shortest way to give the same method to many types.

```carla
@define SQUARE(T) {
    extend T { T square = fn(self) { self.* * self.* } }
}

@for t in (int, int32) { SQUARE($t) }

-- in main
let x := 5;
io.printf("%\n", x.square());
```

```output
25
```

A macro is private to its file, and `our @define` or `our @match` also gives it to whoever imports the file.

## Values

A value is one literal: a number, a text, `true`, `false` or `nil`. For any other code use braces.

```carla
@define SIZE 4;
@define NAME "Carla";
@define DEBUG;                  -- it exists, without a value

const first := SIZE;
@redef SIZE 8;                  -- changes it from here on
const second := SIZE;
@undef SIZE;                    -- `SIZE` is a common name again

-- in main
io.printf("% % %\n", first, second, "I am " NAME);
```

```output
4 8 I am Carla
```

## Parameters

A parameter can say what it takes, so a mistake shows up in the call and not inside the macro. The same name can have several forms, chosen by the arguments.

```carla
int max_of = fn(int a, b) { if a > b { a } else { b } }

@define MAX(a) { a }
@define MAX(a, b) { max_of(a, b) }

@define GETTER(name: identifier, value: int) {
    int get_ ## name = fn() { value }      -- `##` joins two names
    c_strz name ## _text = fn() { #name }  -- `#` makes a text
}
GETTER(age, 17)

@define CONST(p: |identifier, literal|) { const p::0 := p::1; }
CONST(|answer, 42|)

@define COUNT(list: []expr) { list::len }

-- in main
io.printf("% %\n", MAX(3), MAX(3, 8));
io.printf("% % % %\n", get_age(), age_text(), answer, COUNT(1, 2, 3));
```

```output
3 8
17 age 42 3
```

| Kind | Takes |
| --- | --- |
| `identifier` | A name |
| `literal`, `string`, `int` | Any literal, a text, an integer |
| `expr` | An expression |
| `type` | A type |
| `block` | A `{ ... }` |
| `token`, `tt` | One token; one token or a whole group |
| `any` | Whatever comes, the same as no kind |
| `\|a, b\|` | A tuple of kinds: `p::0` and `p::1` are its items |
| `[]kind` | Any number of them: `list::len` counts them |

## Footer
A macro runs before the compiler knows any type. To decide by type, use [reflection](carla/reflection); to decide by machine, use [constexpr](carla/constexpr).

## References
- Repeat and choose code|carla/norn-control
- Syntax of your own|carla/match
- Norn|https://github.com/devlucasfs/norn

# Repeat and choose code {#norn-control}

A table of values written once can become constants, functions and the check that they agree. When a line is added to the table, nothing else is forgotten.

```carla
@for |name, value| in (|red, 1|, |green, 2|, |blue, 4|) {
    const $name := $value;
}
@for i in 1..=3 { int square_$i = fn() { $i * $i } }

-- in main
let powers := .[int; 4] { @for i in 0..4 sep ", " { $i * $i * $i } };
io.printf("% % %\n", red | blue, square_3(), powers[3]);
```

```output
5 9 27
```

| After `in` | Goes through |
| --- | --- |
| `0..4`, `0..=4` | Numbers, without and with the end |
| `range(0, 10, 2)` | Numbers with a step |
| `(a, b, c)` | A list of anything |
| `(\|a, 1\|, \|b, 2\|)` | A list of tuples, with one name for each item: `@for \|k, v\| in ...` |
| `$name` | A list that is in a `@define name { (a, b, c) }` |

`sep ", "` goes between the turns, and `$_index` is the number of the turn, from 0. `@zip` goes through several lists at the same time:

```carla
@zip name, value in (one, two), (1, 2) { const $name := $value; }

-- in main
io.printf("% %\n", one, two);
```

```output
1 2
```

## Conditions

`@if` keeps a block and throws the others away. `@assert` stops the build with your message.

```carla
@define WORD 8;
@define FAST;

@assert WORD ge 4, "the word is too small";

@if WORD eq 8 and FAST { const mode := "fast, 64 bits"; }
@elseif WORD eq 4      { const mode := "32 bits"; }
@else                  { const mode := "slow"; }

-- in main
io.println(mode);
```

```output
fast, 64 bits
```

The comparisons are `eq`, `ne`, `lt`, `le`, `gt` and `ge`, joined by `and`, `or` and `not`. A name alone is true when it is defined.

```carla | fails
@define WORD 2;
@assert WORD ge 4, "the word is too small";

-- in main
io.println("never built");
```

```output
Norn: @assert failed: the word is too small
```

## A file inside the program

`@embed` is the text of a file, so the binary doesn't need it at run time:

```carla file:src/motto.txt | save
small and explicit
```

```carla
-- in main
io.print(@embed("./motto.txt"));
```

```output
small and explicit
```

# Syntax of your own {#match}

`@match` changes a pattern of tokens for a template, wherever it appears. A block such as `unless`, or a small language for your tests, doesn't have to wait for the compiler to have it.

```carla
@match { unless(cond:$expr) body:$block } { if !.($cond) $body }

-- in main
let ready := false;
unless(ready) { io.println("not ready"); }
```

```output
not ready
```

The first token is the anchor and has to be a literal one, such as `unless`. `name:$kind` captures a piece, with the [kinds of the macros](carla/macros), and `$name` puts it in the template. `#$name` puts it as a text.

```carla
@match { show value:$expr; } { io.printf("% = %\n", #$value, $value); }

-- in main
let a := 2;
show a + 3;
```

```output
a + 3 = 5
```

## Pieces that repeat

`name..$( ... )` captures a group many times. After it come the separator and how many: `*` for any number, `+` for at least one.

```carla
@match { print_all[items..$(v:$expr),*]; } { ...$(io.println($items::v);) }
@match { numbers[items..$(v:$expr),+] }    { .[int; 3] { ..$($items::v) } }

-- in main
print_all["a", "b"];
let list := numbers[4, 5, 6];
io.printf("%\n", list[2]);
```

```output
a
b
6
```

In the template, `$items::v` is the piece of this turn. `..$( ... )` repeats with the same separator of the pattern, and `...$( ... )` without any.

A piece that may not be there is a group with `?`:

```carla
@match { log text:$literal $(at line:$int)?; } { io.printf("% [%]\n", $text, #$line); }

-- in main
log "saved" at 12;
log "closed";
```

```output
saved [12]
closed []
```

## Footer
A `$expr` goes on until the next token of the pattern, so put one after it: `unless(cond:$expr)` works, and `unless cond:$expr body:$block` would take the block too.

# Notes

A member of a tuple can carry metadata between backticks. The compiler reads it, your program doesn't pay for it, and the layout doesn't change.

```carla
using Person = |int `id:"id" json:"user_id"`, byte `id:"age" json:"years"`|;

-- in main
io.println(@note(Person, 1, "json"));
```

```output
years
```

Notes are `key:"value"` pairs separated by spaces, like the struct tags of Go. By convention, `id` is the name of the member and `json` is its key in JSON. Any other key is yours to use.

## Names for the members

`@destruct` declares one variable for each member, named after its `id` note or after another key:

```carla
using Person = |int `id:"id" json:"user_id"`, byte `id:"age" json:"years"`|;
Person make = fn() { 7, 17 as byte }

-- in main
let p := make();

@destruct(p);
io.printf("% %\n", id, age);

@destruct(p, "json");
io.printf("% %\n", user_id, years);
```

```output
7 17
7 17
```

## References
- Read them|carla/reflection

# Type reflection {#reflection}

Ask the compiler about a type and get a plain value back. There is no table of types in the binary, as there is in Go or Java.

```carla
using Person = |int `id:"id"`, byte `id:"age" json:"years"`|;

-- in main
io.printf("% % %\n", @sizeof(Person), @alignof(Person), @offsetof(Person, 1));

if let name, size, align, fields := @typeinfo(Person); true {
    io.printf("%: size %, align %, % fields\n", name, size, align, fields);
}

if let type, offset, size, note := @fieldinfo(Person, 1); true {
    io.printf("% at %, % byte, %\n", type, offset, size, note);
}

if @hasnote(Person, 0, "xml") : io.println("has xml"); else : io.println("no xml");
```

```output
16 8 8
Person: size 16, align 8, 2 fields
byte at 8, 1 byte, id:"age" json:"years"
no xml
```

`T / v` means that the builtin accepts a type or a value. Indexes and keys must be literals.

| Builtin | Gives |
| --- | --- |
| `@typeof(v)` | The type of `v`, usable where a type goes |
| `@typename(T / v)` | The name of the type |
| `@sizeof(T / v)`, `@alignof(T / v)` | Size and alignment in bytes |
| `@offsetof(T / v, i)` | Offset of member `i` in bytes |
| `@typeinfo(T / v)` | Name, size, alignment and number of members |
| `@fieldinfo(T / v, i)` | Type, offset, size and note of a member |
| `@note(T / v, i, "key")`, `@hasnote(...)` | The value of a key; whether it exists |
| `@fieldindex(T / v, "key", "value")` | Index of the member with that note |
| `@field(ptr, "key", "value")`, `@field(ptr, i)` | The member itself, to read or write |

## A member by its note

`@field` finds a member by name instead of by position, so adding one at the front of the tuple breaks nothing:

```carla
using Person = |int `id:"id"`, byte `id:"age"`|;
Person make = fn() { 7, 17 as byte }

byte age_of = fn(Person* p) { return @field(p, "id", "age"); }
void set_age = fn(Person* p) { @field(p, "id", "age") = 30; }

-- in main
let p := make();
set_age(&p);
io.printf("%\n", age_of(&p));
```

```output
30
```

## References
- Types and members as values|carla/type-builtins

# Types as values {#type-builtins}

Code for any type needs the types of its parts. These builtins give them, usable where a type goes, so a macro that makes a container or a serializer doesn't need a list of cases. They need a real type, not the `T` of a [concept](carla/generics).

```carla
using Person = |int `id:"id"`, byte `id:"age"`|;

-- in main
let p := Person { 7, 17 };
@typeof(p) copy = p;
@fieldtype(Person, 1) age = 30 as byte;
@elemtype(int32*) n = 5 as int32;
io.printf("% % %\n", @typename(copy), @typename(age), @typename(n));

io.printf("% members\n", @fieldcount(Person));
if @hasfield(Person, "id", "age") : io.println("has an age");
io.printf("% % %\n", @kind(Person), @kind(byte*), @kind(1.5));

let empty := @zero(Person);
io.printf("%:#\n", empty);
```

```output
Person byte int32
2 members
has an age
tuple pointer float
Person {
    id: 0,
    age: 0
}
```

`@kind` looks through the aliases of a type and gives `int`, `uint`, `float`, `bool`, `string`, `c_strz`, `tuple`, `array`, `pointer` or `void`.

## A name that arrives at run time

`@field` needs the name in the source. `@setfield` and `@getfield` take any `c_strz`, such as one from a form or a command line, and need `reflect`:

```carla
..@import("reflect");
using Person = |int `id:"id"`, byte `id:"age"`|;

-- in main
let p := Person { 7, 17 };
let name := "age";

let set  := @setfield(&p, "id", name, 30 as byte);
let miss := @setfield(&p, "id", "a" as c_strz, 30 as byte);

let age := 0 as byte;
let got := @getfield(&p, "id", name, &age);
io.printf("% % % %\n", set, miss, got, age as int);
```

```output
1 0 1 30
```

The type of the value picks the member too: the result is `false`, and nothing changes, when no member **of that type** has the name. When the name is a literal both things are checked at compile time, and a number takes the type of the member: `@setfield(&p, "id", "age", 30)`.

# JSON

One call serializes a type, and the keys are already in the binary: the compiler walks the type, so nothing is discovered at run time.

```carla
..@import("json");

using Address = |string `json:"street"`, uint16 `json:"number"`|;
using Person = |int `id:"id" json:"user_id"`, byte `id:"age"`,
                Address `json:"address"`, int `json:"-"`|;

Person make = fn() {
    7, 17 as byte, Address { "Main \"St\""::to_string(), 12 as uint16 }, 999
}

-- in main
let p := make();
let text := @json(p);
defer text.deinit();
io.println(text);

let nums := .[int32; 3] { 1, -2, 3 };
let list := @json(nums);
defer list.deinit();
io.println(list);
```

```output
{"user_id":7,"age":17,"address":{"street":"Main \"St\"","number":12}}
[1,-2,3]
```

| Carla | JSON |
| --- | --- |
| Tuple with `json` or `id` notes | Object; the key is the `json` note, or else the `id` one |
| Member with `json:"-"` | Left out |
| Tuple without those notes, array | Array |
| Integers of any size, `char` | Number, with all the digits |
| Floats | Number, or `null` for an infinity or a NaN |
| `string`, `heap_string`, `c_strz` | Escaped string, or `null` for a null pointer |

## Footer
The result is allocated: free it with `.deinit()`. Inside an extension, use `@json(self)`. Pointer members and repeated keys are compile errors.

# Read JSON {#json-read}

With a second argument `@json` goes the other way: from a text to a value of your type, already checked. You don't walk a tree of nodes to find out that a number was a string.

```carla
..@import("json");

using Address = |string `json:"street"`, uint16 `json:"number"`|;
using Person = |int `json:"user_id"`, byte `id:"age"`, Address `json:"address"`|;

-- in main
let text := "{\"age\": 17, \"address\": {\"street\": \"Main St\", \"number\": 12}, \"user_id\": 7}";

if let p, ok, error, at := @json(text, Person); ok {
    let again := @json(p);
    io.println(again);
    again.deinit();
    @jsonfree(&p);
}

if let _, ok, error, at := @json("{\"age\": 300}", Person); !ok {
    io.printf("byte %: %\n", at, error);
}
```

```output
{"user_id":7,"age":17,"address":{"street":"Main St","number":12}}
byte 8: the number doesn't fit in the type
```

The text is a `string`, a `heap_string` or a `c_strz`. The result is the value, whether it worked, the error, and the byte of the text where the error is.

- The members come in any order. A key that the type doesn't have is skipped, and a member that the text doesn't have stays at zero, like one that is `null`.
- An array, or a tuple without notes, needs exactly the number of values that it has.
- Integers are checked against the size of the type, and floats are rounded to the nearest one.
- The strings are allocated. `@jsonfree(&p)` frees all the ones of a value. After an error there is nothing to free: the value is at zero.

## Into a value that exists

With a pointer in place of the type, it fills the value and gives only the last three results:

```carla
..@import("json");
using Config = |int `id:"port"`, bool `id:"debug"`|;

-- in main
let config := @zero(Config);
if let ok, error, at := @json("{\"debug\": true, \"port\": 8080}", &config); ok {
    io.printf("%:#\n", config);
}
```

```output
Config {
    port: 8080,
    debug: true
}
```

It replaces the members without freeing the old strings, and doesn't touch the ones with `json:"-"`.

## Footer
Floats of more than 64 bits and pointers can't be read.

# Imports

A module is a value with a name that you choose, and what it shows to others is marked with `our`. Nothing leaks by accident, as a macro of a C header does.

```carla
const io := @import("stdio");     -- everything under the name `io`
..@import("strings");             -- straight into this file, like a C #include

-- in main
io.println("imported");
```

```output
imported
```

A name is a library of `~/.carla/libs`. A path that starts with `./` is a file, relative to the one that imports it.

```carla file:src/shapes.crl
const half_turn := 180;           -- only for this file
our const sides := 4;             -- also `shapes.sides` outside
our @define AREA(a, b) { a * b }  -- can be used by who imports this file
```

```carla file:src/main.crl
const io := @import("stdio");
const shapes := @import("./shapes.crl");

@_start
int main = fn() {
    io.printf("% sides, area %\n", shapes.sides, AREA(3, 5));
    0
}
```

```output
4 sides, area 15
```

- A file is compiled only once, even if several files import it. To repeat it at each `..@import`, start the file with `@pragma always`.
- Inside a library, `@outside { ..@import("strings"); }` keeps those imports out of the namespace that the library is imported into.
- Two files can import each other with `..@import`, but not with a name.

## What a file shows

Functions and types are visible to whoever imports their file. Constants, names of imports and macros are private, unless they have `our`:

| Form | Effect |
| --- | --- |
| `our const sides := 4;` | The constant goes with the import |
| `our const io := @import("stdio");` | So does the name of a module |
| `our ..@import("./colors.crl");` | Passes on what `colors.crl` shows |
| `our @define`, `our @redef`, `our @match` | The macro goes with the import |

Macros also go the other way: the imported file starts with all the macros that the importing one has at that line, `our` or not. It can define its own with the same names.

## References
- The standard library|stdlib/overview

# Compile-time targets {#constexpr}

`constexpr` includes a block only when its condition is true for the target. The other implementations never reach the program, so one file can hold Linux, Windows and a microcontroller.

```carla
c_strz platform = fn() {
    constexpr(runa: os == Linux) { return "linux"; }
    constexpr(runa: os == Windows) { return "windows"; }
    "other"
}

-- in main
io.println(platform());
```

```output
linux
```

Conditions are Lua expressions, evaluated by Runa with the definitions of `core/constexpr.lua`, which each project can change.

| Name | Holds |
| --- | --- |
| `arch` | `x86_64`, `aarch64`, `xtensa_lx7`, `avr`, `llvm`... |
| `os` | `Linux`, `Windows`, `Darwin`, `"android"`, `NO_OS`... |
| `larch` | With `-t llvm`, the machine chosen by `--larch` |
| `chip` | With `--larch` and a chip, its name |
| `libc` | `gnu` when the program links the one of the system, or else `none` |
| `floats`, `wide`, `pretty` | 1 when the program uses floats, numbers of more than 64 bits, or `%:#` |

It also goes around declarations, outside a function: `constexpr(runa: os == Linux and arch == x86_64) { ... }`.

## References
- Add your own definitions|runa/definitions

# Low level {#low-level}

System calls and function addresses are part of the language. No compiler attribute and no libc in the middle.

```carla
void hello = fn() { io.println("called through a fn_ref"); }
void run = fn(fn_ref callback) { fn callback(); }

-- in main
syscall! 0x1(1, "straight from the kernel\n", 25);     -- Linux x86_64 `write`
run(::hello);                                           -- `::name` is a function's address
```

```output
straight from the kernel
called through a fn_ref
```

| Keyword | Use |
| --- | --- |
| `syscall! 0xNN(...)` | Direct system call, with the number of your target. It gives an `int` |
| `extern T name = fn(...);` | A function defined elsewhere, such as in C |
| `export T name = fn(...) {...}` | Keeps the raw symbol name, for others to link |
| `reg[...]` | A [register](carla/registers), an I/O port or a memory address |
| `asm!("...")` | [Instructions of the processor](carla/asm), with your variables in its registers |

# Registers and hardware {#registers}

A register of a chip is written as what it is: a place, its width and its bits. The manual of the chip and your code use the same numbers, with no vendor header in between.

```carla file:src/main.crl | target:avr_atmega328p board:arduino
@_start
void main = fn() {
    reg[io, 0x04, 8, 5..6] = 0b1;      -- DDRB, bit 5: the LED pin is an output
    reg[io, 0x05, 8, 5..6] = 0b1;      -- PORTB, bit 5: LED on
    while true { }
}
```

The parts are the kind, the name or the address, the size in bits and then, in any case optional, what you may do with it, a lane or some bits.

| Location | Meaning |
| --- | --- |
| `reg[reg, ax, 64]` | General register |
| `reg[sreg, ccount, 32]` | Special register |
| `reg[vreg, xmm0, 128]` | SIMD register |
| `reg[vreg, xmm0, 128, u32, 2]` | Lane 2 of it, seen as `uint32`s: `u8` to `u128`, `i8` to `i128`, `f16` to `f64` |
| `reg[mem, 0x2000, 32]` | Memory-mapped address |
| `reg[io, 0x25, 8]` | I/O port |
| `reg[mem, 0x2000, 32, ro]` | Read only; also `wo`, write only, and `rw` |
| `reg[io, 0x25, 8, 0..3]`, `0..=2` | Only these bits |

A whole location is a value like any other. Bits are written with `=` and a binary literal, and read with `.*` and an `as`:

```carla
-- in main
reg[reg, r12, 64] = 0b1000;
reg[reg, r12, 64] += 2;
let all := reg[reg, r12, 64];
let some := reg[reg, r12, 64, 1..=3].* as int;
io.printf("% %\n", all, some);

reg[vreg, xmm9, 128, u32, 2] = 7;
let lane := reg[vreg, xmm9, 128, u32, 2];
io.printf("%\n", lane);
```

```output
10 5
7
```

## Does it exist?

`reg_ok[...]` is a `bool` of compile time that says whether the location is valid. `reg[...]` with an invalid one is a compile error.

```carla
-- in main
io.printf("% %\n", reg_ok[vreg, xmm0, 128, u32, 2], reg_ok[vreg, xmm0, 128, u32, 7]);
```

```output
1 0
```

## Footer
The compiler doesn't reserve the registers that you name: between two of your lines it may use them too. For pins, serial, SPI and I2C with names, there is [hal](stdlib/hal).

## References
- Registers with fields|carla/register-types
- Peripherals|carla/peripherals
- Chips and cores|morgana/microcontrollers

# Registers with fields {#register-types}

The bits of a register can have names and types. You write once what the manual says, and the compiler does the shifts and the masks, and refuses what the hardware wouldn't take.

```carla
using Parity = enum { none, even = 2, odd };

using Control = reg[8] {
    0:     clock_edge,                                     -- one bit: a bool
    1..=2: size { five, six, seven, eight } = .eight,      -- what it has after a reset
    3:     stop { one, two },
    4..=5: parity Parity,
};

-- in main
let made := Control { parity: .odd, stop: .two };
io.printf("% % %\n", made as uint8, made.parity == .odd, made.clock_edge);
```

```output
62 1 0
```

A field is its bits, its name and, if you want, a type: an [enum](carla/enum), with a name or written there, or an unsigned integer. Without a type, one bit is a `bool` and more are a number.

The type goes in the place of the size of a [register](carla/registers):

```carla file:src/main.crl | target:avr_atmega328p board:arduino
using Status = reg[8] { 1: double_speed, 5: ro can_send, 6: w1c sent, 7: ro received };
using Control = reg[8] {
    1..=2: size { five, six, seven, eight } = .eight,
    3:     stop { one, two },
    4..=5: parity { none, even = 2, odd },
};

const UCSR0A := reg[mem, 0xC0, Status];
const UCSR0C := reg[mem, 0xC2, Control];

@_start
void main = fn() {
    UCSR0C = { size: .eight, parity: .even };       -- one write: the others go to their reset
    UCSR0C = { .., stop: .two };                    -- `..`: the others stay as they are
    UCSR0C.parity = .none;                          -- only this one
    UCSR0A.double_speed = true;
    while !UCSR0A.can_send {}
    while true {}
}
```

| Before the name | Meaning |
| --- | --- |
| Nothing, or `rw` | Read and written |
| `ro` | Only read: writing it is an error |
| `wo` | Only written: reading it is an error, and so is `..`, because nobody knows what was there |
| `w1c` | Writing a 1 does something, such as cleaning a flag, and a 0 does nothing |

## The flags that you don't clean by accident

To change one field, the register is read, changed and written. If a `w1c` flag was 1, writing it back would clean it, and you would lose it. Here a write that isn't about that flag has a 0 there: `UCSR0A.double_speed = true;` doesn't touch `sent`, and `UCSR0A.sent = true;` cleans it.

A register where nothing else has to be kept isn't read first, and one bit alone is a single `sbi` or `cbi` on the Arduino Uno.

## Functions of its own

With [extend](carla/extend), a type of register has functions. `self` is the register itself, so what they write goes to the hardware, with the same care for the `w1c`:

```carla file:src/main.crl | target:avr_atmega328p board:arduino
using Status = reg[8] { 1: double_speed, 5: ro can_send, 6: w1c sent };
const UCSR0A := reg[mem, 0xC0, Status];

extend Status {
    void wait = fn(self) { while !self.can_send {} }
    void fast = fn(self) {
        self.double_speed = true;
        self.wait();
    }
    Status after_reset = fn() { return Status { double_speed: true }; }
}

@_start
void main = fn() {
    UCSR0A.fast();
    UCSR0A = Status.after_reset();
    while true {}
}
```

`self.* = { .., double_speed: true };` changes many fields at once. A function without `self` belongs to the type: `Status.after_reset()`. Any `Status*` works in the same way, and `&UCSR0A` gives one.

## A copy

`let r := UCSR0A;` is another name of the register: each use reads it. `UCSR0A.*` is what it has now, to look at many fields with only one read.

```carla file:src/main.crl | target:avr_atmega328p board:arduino
using Status = reg[8] { 4: ro frame_error, 5: ro can_send, 7: ro received };
const UCSR0A := reg[mem, 0xC0, Status];

@_start
void main = fn() {
    while true {
        let now := UCSR0A.*;
        if now.received && !now.frame_error {}
    }
}
```

## Footer
The value of a copy, or of `Control { ... }`, is only a number in the memory: there, `ro` and `w1c` don't mean anything, unless you go through a pointer to it. A function gets the address, so a register that isn't `mem` has none of its own. A write with `..` or to one field isn't one operation: if an interrupt changes the same register, turn the interrupts off around it.

## References
- Peripherals|carla/peripherals
- Enums|carla/enum

# Peripherals {#peripherals}

A peripheral is many registers from an address. `reg` without a size says where each one is, in bytes from the start.

```carla file:src/main.crl | target:avr_atmega328p board:arduino
using Status  = reg[8] { 1: double_speed, 5: ro can_send, 6: w1c sent, 7: ro received };
using Control = reg[8] { 3: send, 4: receive };

using Usart = reg {
    0x0: status Status,
    0x1: control Control,
    0x4: baud uint16,
    0x6: data uint8,
};

const USART0 := reg[mem, 0xC0, Usart];

void open = fn(Usart* port, uint16 baud) {
    port.baud = baud;
    port.control = { send: true, receive: true };
}

void put = fn(Usart* port, uint8 c) {
    while !port.status.can_send {}
    port.data = c;
}

@_start
void main = fn() {
    open(USART0, 103);
    put(USART0, 65);
    while true {}
}
```

`USART0` is a `Usart*`: a function takes it as any pointer, and works for all the ones of that kind. What is behind it is always the hardware, so each read and each write is done, in the order that you wrote.

A register can be an integer, a type with [fields](carla/register-types) or another block, with `ro` or `wo` before its name. Many equal ones are a list, and `step` says the bytes from one to the next:

```carla
using Channel = reg { 0x0: control reg[32] { 0: enabled, 4: circular }, 0x4: count uint32 };
using Dma = reg { 0x0: status uint32, 0x8: channels .[Channel; 7] step 0x14 };

void start = fn(Dma* dma, uint n, uint32 count) {
    dma.channels[n].count = count;
    dma.channels[n].control.enabled = true;
}

-- in main
let dma := reg[mem, 0x40020000, Dma];      -- only its address: nothing is read here
io.printf("%\n", dma != nullptr as Dma*);
```

```output
1
```

## Functions of its own

`extend` gives functions to a peripheral, and all the ones of that type have them:

```carla file:src/main.crl | target:avr_atmega328p board:arduino
using Usart = reg {
    0x0: status reg[8] { 5: ro can_send },
    0x1: control reg[8] { 3: send, 4: receive },
    0x4: baud uint16,
    0x6: data uint8,
};
const USART0 := reg[mem, 0xC0, Usart];

extend Usart {
    void open = fn(self, uint16 baud) {
        self.baud = baud;
        self.control = { send: true, receive: true };
    }
    void put = fn(self, uint8 c) {
        while !self.status.can_send {}
        self.data = c;
    }
}

@_start
void main = fn() {
    USART0.open(103);
    USART0.put(65);
    while true {}
}
```

It also works for the types that `carla regs` writes: `extend chip.USART0_REGS { ... }`.

## An address of run time

The address of a `reg[mem, ...]` can be any expression. With a block, it gives the pointer:

```carla
using Port = reg { 0x0: mode uint32, 0x14: output uint32 };

-- in main
let n := 2;
let port := reg[mem, 0x40020000 + n * 0x400, Port];     -- GPIOC of an STM32F4
io.printf("%\n", port == reg[mem, 0x40020800, Port]);
```

```output
1
```

## From the file of the manufacturer

You don't have to write them. `carla regs` reads the file that describes the chip, an SVD (ARM, RISC-V, ESP32) or an ATDF (AVR), and writes the Carla code with the names of the manual:

```shell
carla regs --file ATmega328P.atdf --output src/chip.crl
carla regs --file STM32F103xx.svd --only USART1,GPIOA --output src/chip.crl
```

```carla file:src/main.crl | save
const chip := @import("./chip.crl");

void open = fn() {
    chip.USART0.UBRR0 = 103;
    chip.USART0.UCSR0C = { UCSZ0: 3, UPM0: .DISABLED };
    chip.USART0.UCSR0B = { TXEN0: true };
}
```

| Flag | What it does |
| --- | --- |
| `--file`, `-f` | The SVD or the ATDF |
| `--only`, `-n` | Only these peripherals, with a comma between them |
| `--output`, `-o` | Where to write. Without it, the code goes to the terminal |

## Footer
The code is as good as the file. Many, as the ones of ST, don't say which flags are cleaned by a write: look at the manual and add the `w1c`. For AVR, `carla regs` already knows the flags of the classic ATmega.

## References
- Registers with fields|carla/register-types
- Chips and cores|morgana/microcontrollers

# Inline assembly {#asm}

For the instruction that the language doesn't have. `asm!` takes the text, and then the operands that say which of your values go in and come out, and in which registers. The compiler saves and restores around it what the rest of your function needs.

```carla
int ones = fn(ulong x) {
    asm!("popcnt {0}, {1}", out(reg) int, in(reg) x)      -- a type in `out`: it's the value
}

-- in main
let total := 40;
asm!("add {0}, {1}", inout(reg) total, in(reg) 2);
io.printf("% %\n", total, ones(0xFF00FF));
```

```output
42 16
```

`{0}` is the first operand, `{1}` the second, in the order that you wrote them.

| Operand | What it does |
| --- | --- |
| `in(R) value` | The value is in `R` when the text starts. The text must leave it as it was: to change it there is `inout` |
| `out(R) place` | What the text leaves in `R` goes to a variable or to `p.*` |
| `out(R) type` | The same, but it is the value of the `asm!`. Only one |
| `inout(R) place` | The value goes in, and what is there in the end comes out |
| `clobber(R, ...)` | Other registers that the text changes. It has no number in the text |

`R` is the name of a register, such as `rax`, `xmm0`, `x3`, `r24` or `a8`. When any one will do, it is `reg`, or `vreg` for one of floats, and the compiler chooses a free one. An operand is an integer of up to 64 bits, a pointer, a `float32` or a `float64`.

## Registers with a name

Some instructions choose their registers. Name them, and put in `clobber` those that change and that you don't want. If you forget one, the compiler may have something of yours there. The flags and the memory are always taken as changed.

```carla
ulong cycles = fn() {
    asm!("rdtsc",
         "shl rdx, 32",
         "or rax, rdx",
         out(rax) ulong, clobber(rdx))
}

-- in main
let before := cycles();
io.printf("%\n", cycles() > before);

let leaf := 0 as uint32;
let vendor := 0 as uint32;
asm!("cpuid", inout(eax) leaf, out(ebx) vendor, clobber(ecx, edx));
io.printf("%\n", vendor != 0);
```

```output
1
1
```

Texts with a comma between them are separate lines, and so are those with a `;` inside of one text.

## Sizes

The register in the text has the size of the type: a `uint32` in `rax` is written `eax`. A number after the `:` asks for another one.

```carla
-- in main
let n := 0 as ulong;
asm!("mov {0:32}, 0x1234; mov {0:8}, 0xFF", out(reg) n);
io.printf("%\n", n == 0x12FF);
```

```output
1
```

| Processor | `reg` | `vreg` |
| --- | --- | --- |
| x86_64 | `{0:8}`, `{0:16}`, `{0:32}`, `{0:64}` | `{0:128}`, `{0:256}` |
| ARM64 | `{0:32}`, `{0:64}` | `{0:32}`, `{0:64}`, `{0:128}`, `{0:v}` |
| AVR | `{0:0}`, `{0:1}`...: one byte of the operand, each one in its register | None |
| Xtensa | Only `{0}`, of up to 32 bits | None |

## Labels

Use a label with only a number, and `b` (before) or `f` (forward) to jump to it. A label with a name can exist only once in the program. In x86_64, stay away from `0:` and `1:` in a jump, because `0b` and `1b` can be read as binary numbers.

```carla
-- in main
let sum := 0;
let turns := 100;
asm!("2: add {0}, {1}; dec {1}; jnz 2b", inout(reg) sum, inout(reg) turns);
io.printf("%\n", sum);
```

```output
5050
```

## One text for each processor

The text is of one processor: Intel's syntax in x86_64, and what the assembler takes in the others. A brace of the text is written twice, `{{`. On the Arduino Uno:

```carla file:src/main.crl | target:avr_atmega328p board:arduino
@_start
void main = fn() {
    let n := 1000 as uint16;
    asm!("swap {0:0}; com {0:1}", inout(reg) n);     -- its two bytes
    asm!("sbi 0x04, 5; sbi 0x05, 5");                -- no operands: the LED
    while true { }
}
```

For a library that works in many, choose with [constexpr](carla/constexpr).

## Footer
The registers of the stack and of the frame (`rsp` and `rbp` in x86_64) can't be operands. A wrong instruction or register is an error of the assembler or of Morgana, which doesn't show the line of your file.

## References
- Registers and hardware|carla/registers
- What Morgana makes of it|morgana/asm

# Volatile {#volatile}

For memory that changes without your code: a register of the hardware, or a variable that an interrupt writes. Without `volatile!` the compiler may read it once and keep the value forever.

```carla
void wait_ready = fn(uint8* status) volatile! {
    while status.* == 0 {}                -- read again in each turn
}

int read_twice = fn(int* sensor) {
    let first := 0;
    let second := 0;
    volatile! {                            -- or only a piece of the function
        first = sensor.*;
        second = sensor.*;
    }
    first + second
}

-- in main
let status := 1 as uint8;
wait_ready(&status);
let sensor := 21;
io.printf("%\n", read_twice(&sensor));
```

```output
42
```

Each read and each write through a pointer is done, once, and in the order that you wrote it. A variable of the function counts when you take its address with `&`.

It goes after the parameters, and can be together with [nopanic!](carla/panic): `fn() volatile! nopanic! { ... }`, and with [unsafe!](carla/if). The functions that it calls aren't volatile, unless they say so.

## Footer
It says nothing about other threads or cores: the processor may still show them the writes in another order. That is what [atomics](carla/atomics) are for.

## References
- Registers and hardware|carla/registers

# Atomics {#atomics}

A number that two threads change at the same time loses changes, because `n += 1` is a read, a sum and a write. An `atomic!` is one operation that nobody sees half done.

```carla
..@import("threads");

void work = fn(int* n) {
    let i := 0;
    while i < 100000 { _ = atomic! add(n, 1); i++; }
}

-- in main
let total := 0;
let a := thread.start(::work, &total);
let b := thread.start(::work, &total);
a.join();
b.join();
io.printf("%\n", total);
```

```output
200000
```

| Operation | Does |
| --- | --- |
| `atomic! load(p)` | Reads |
| `atomic! store(p, v)` | Writes. Gives nothing back |
| `atomic! swap(p, v)` | Writes, and gives what was there |
| `atomic! add(p, v)`, `sub`, `and`, `or`, `xor` | Changes, and gives what was there **before** |
| `atomic! cas(p, old, new)` | Writes `new` only if there was `old`. It did it when what it gives is equal to `old` |
| `atomic! fence()` | Puts the reads and writes around it in order |
| `atomic! pause()` | Tells the processor that this loop is only waiting |

`p` points to an integer of up to 64 bits, or to another pointer. Where the processor has an instruction for it, that is all there is: `lock xadd` on x86_64, `ldadd` on ARM64.

`cas` makes any other operation. This one keeps the biggest number:

```carla
void biggest = fn(int* p, int v) {
    let was := atomic! load(p);
    while v > was {
        let now := atomic! cas(p, was, v);
        if now == was { return; }          -- it was us
        was = now;                          -- somebody else changed it: look again
    }
}

-- in main
let top := 5;
biggest(&top, 9);
biggest(&top, 7);
io.printf("%\n", top);
```

```output
9
```

## The order of the memory

A processor may let other cores see your writes in another order. The last argument says how much of that you accept. Without it you get `.seq_cst`, the strongest one, which is always right:

| Order | Promises |
| --- | --- |
| `.monotonic` | Only this number is safe. For counters that nobody waits for. Not in `fence` |
| `.acquire` | What comes after it stays after. To read a flag, or to take a lock. Not in `store` |
| `.release` | What comes before it stays before. To write the flag, or to give the lock back. Not in `load` |
| `.acq_rel` | The two. Not in `load` nor `store` |
| `.seq_cst` | The two, and every thread sees the same order. The default |

```carla
..@import("threads");
using Post = |int, int|;                       -- a value, and whether it's ready

void writer = fn(Post* p) {
    p->0.* = 42;
    atomic! store(p->1, 1, .release);          -- who sees the 1 also sees the 42
}

Post empty = fn() { return 0, 0; }

-- in main
let post := empty();
let p := &post;
let t := thread.start(::writer, p);
while atomic! load(p->1, .acquire) == 0 { atomic! pause(); }
io.printf("%\n", p->0.*);
t.join();
```

```output
42
```

An order that makes no sense for the operation doesn't compile.

## What it doesn't do

- **Two in a row aren't one.** Between a `load` and a `store`, another thread can go in. Use `cas`, or a `mutex` of [threads](stdlib/threads).
- **It is for memory, not for registers of the hardware.** A timer keeps counting between the read and the write of an `add`. On the Arduino Uno, one bit of a port is safe (`atomic! or(port, 32);`), because that is a single `sbi` or `cbi`. The other operations turn the interrupts off, which stops an interrupt and not the hardware.

## Footer
On the Uno, `cas` goes up to 32 bits, and on the ESP32 every operation is of 32 bits. When the result doesn't matter, `atomic! add(n, 1);` alone is enough.

## References
- Threads, locks and channels|stdlib/threads
- What Morgana makes of it|morgana/atomics

# Targets {#targets}

One compiler covers a desktop, a phone and a chip with 2 KiB of RAM. You change a flag, not the toolchain in your head.

```shell | run
carla build                                   # this machine
carla build -t aarch64-darwin                 # macOS, from Linux too
carla build -t llvm --larch:stm32f405         # a whole firmware: .elf, .bin and .hex
carla build -t llvm --larch:riscv64-linux     # cross compiling through LLVM
carla build -t llvm --larch:armv7em+fp -o static-archive   # any Cortex-M4F, to link with your startup
```

| Target | Machine | Needs |
| --- | --- | --- |
| `x86_64-linux` | PC | `as`, `ld` |
| `x86_64-windows` | PC | MinGW-w64 |
| `aarch64-linux` | ARM64 servers and boards | GNU binutils for AArch64 |
| `aarch64-android` | Phones | Android NDK, or Termux on the phone |
| `aarch64-windows` | Windows on ARM | llvm-mingw |
| `aarch64-darwin` | Apple Silicon | clang and `ld64.lld`, or Xcode |
| `avr_atmega328p` | ATmega328P (`-M arduino`) | `avr-gcc` |
| `xtensa_lx7` | ESP32 (`-M esp32`) | ESP-IDF |
| `llvm --larch:<chip>` | `stm32f103`, `stm32f205`, `stm32f405`, `esp32c3` | LLVM; ESP-IDF for the C3 |
| `llvm --larch:<core>` | Any Cortex-M, any RV32 | LLVM and the startup of your chip |

On the STM32 chips `write()` goes to USART1 and `alloc()` takes from the free RAM, so the hello world of this page prints there too.

## References
- Cores and chips|morgana/microcontrollers

# Projects and packages {#projects}

A project is four readable files, and a package is a Git repository. There is no registry to log in to and no lock on how you organize the rest.

```text
workspace/
├── src/main.crl          entry file
├── core/constexpr.lua    compile-time definitions
├── target.eva            entry file, targets, precompiler
├── Sake                  build operations
└── target/               generated files
```

| Command | Description |
| --- | --- |
| `carla init` | Makes the current folder a Carla project |
| `carla build` | Compiles, with [these flags](carla/build) |
| `carla upload` | Flashes a microcontroller (`-t` target, `-m` board, `-d` device, `-b` baud rate) |
| `carla pkg` | [Packages](carla/packages): `-i author@lib` installs, `-u author@lib` updates, `-g` uses the global path |
| `carla regs` | The registers of a chip, from the file of its manufacturer: [peripherals](carla/peripherals) |
| `carla lsp` | The language server, for the [editors](carla/editors) |
| `carla version`, `carla help` | Version; every command with its flags |

## References
- target.eva|eva/project-files
- Sake|sake/overview

# Build outputs {#build}

One build can give the program, a library for C and one for each machine you support. The list lives in `target.eva`, so everybody who clones the project gets the same files.

```eva file:target.eva
@target
main: "src/main.crl"
constexpr: "core/constexpr.lua"
artifacts: [
    "auto",
    {
        target: "aarch64-linux"
        outputs: [ "static-archive", "shared-object" ]
        libs: [ "shared:m" ]
    }
]
```

An artifact is the name of a target, or a map with these fields:

| Field | Meaning | Default |
| --- | --- | --- |
| `target` | A [target](carla/targets), or `"auto"` for this machine | Needed |
| `outputs` | `native-bin`, `static-archive`, `shared-object` | `[ "native-bin" ]` |
| `libs` | Libraries to link, as `"shared:name"` or `"static:name"` | None |

Each result goes to its own folder: `target/<target>/<output>/`.

## Flags

The flags win over the file, for one build:

| Flag of `carla build` | Use |
| --- | --- |
| `-t`, `--target` | Target |
| `-M`, `--mcu` | Board, such as `arduino` or `esp32` |
| `-m`, `--main` | Entry file |
| `-C`, `--constexpr` | The Lua file with the definitions of `constexpr` |
| `-o`, `--output-format` | Outputs, separated by commas |
| `-l`, `--libs` | Libraries, as `shared:m,static:foo` |

| Flag of `carla upload` | Use | Default |
| --- | --- | --- |
| `-t`, `--target` and `-m`, `--mcu` | Target and board | |
| `-d`, `--device` | Serial port | `/dev/ttyUSB0`; `COM3` on Windows; `/dev/tty.usbserial` on macOS |
| `-b`, `--baudrate` | Speed | `115200` |

## Tricks

A trick is a flag for the whole compiler, and not for one command:

| Trick | Use |
| --- | --- |
| `--platform:<name>` | The defaults of the flags come from `@<name>` of `target.eva`, and not from `@target` |
| `--larch:<machine>` | The machine of `-t llvm`: `x86_64-linux`, `riscv64-linux`, a core or a chip |
| `--libc` | With `-t llvm` on Linux, links the glibc of that machine. By default there is no libc |

## References
- target.eva|eva/project-files
- Cores and chips|morgana/microcontrollers

# Publish a package {#packages}

A package is a repository that has a header. Who installs it types one line, and with the libraries already built, nothing is compiled there.

```shell
carla pkg -i author@lib        # into the project
carla pkg -i author@lib -g     # for all the projects
carla pkg -u author@lib        # update
```

The files of the repository:

- `include.h.crl`, in the root, in `lib-binaries` or in `src`, is the header: `extern` functions and types. It is installed as `<repository>.h.crl`.
- `lib-binaries/`, if it exists, has the libraries ready, as `libfoo-x86_64-linux.so` and `libfoo-x86_64-windows.dll`. The one of the machine is installed as `libfoo.so`, together with the ones of the same architecture for the other systems.
- Without that folder, Carla builds the project of the repository and takes the libraries that come out, so its `target.eva` needs `shared-object` in the `outputs`.

| | Libraries go to | Header goes to | Import |
| --- | --- | --- | --- |
| In the project | `./libs` | `./libs` | `@import("./../libs/foo.h.crl")`, from `src` |
| With `-g` | `~/.carla/shared` | `~/.carla/libs` | `@import("foo.h")` |

Then add `"shared:foo"` to the `libs` of the [artifact](carla/build). Packages come from GitHub, and `-p` chooses another provider.

# Editors {#editors}

The editor asks the compiler itself, so an error that you see while you type is the one that `carla build` would give, and a type shown is the real one.

```shell
carla lsp      # started by the editor, not by you
```

It is a language server: errors while you type, completion, hover, signatures, go to definition, references, symbols, the types of the variables and a formatter. It reads the text that isn't saved yet.

## Zed

The extension [Carla](https://github.com/devlucasfs/carla-zed) has the colors of Carla, Eva and Sake and the language server, in one package. It uses the `carla` of the `PATH`, or else the one in `~/.carla/bin`. For another one, in the settings:

```json
{ "lsp": { "carla": { "binary": { "path": "/path/to/carla", "arguments": ["lsp"] } } } }
```

## Other editors

Any editor with LSP can start `carla lsp` for the files `.crl`. In a folder with a `target.eva` the program starts at its `main`; a file that `main` doesn't import is checked alone. `constexpr` is evaluated for the machine where the editor is.

## The formatter

It puts the indentation and the spaces in order, leaves at most one blank line and aligns the notes and the comments that are together. A tuple with notes gets one member per line. In the rest, where a line breaks and the columns that you aligned stay as you wrote them. While a bracket, a text or a note is open it changes nothing.

# Known limitations {#known-limitations}

It is better to read these here than to find them at midnight. They are gaps of the alpha, not decisions of design.

- **Methods** can't have type parameters. A [function](carla/generics) can.
- **Arrays inside tuples** can be measured, but not built. `@json(text, ptr)` can fill one that is in allocated memory.
- **`@field(&p, ...)`** only works for the first member. Keep the pointer in a variable first.
- **Tuple types written inline in a builtin**, as in `@sizeof(|int, byte|)`, are split at the comma. Name the type with `using`.
- **Bits of a register** (`reg[mem, 0x2000, 32, 0..3]`) are only written with `=` and a binary literal, and read with `.*`. A type with [fields](carla/register-types) takes any value.
- **One bit through a pointer**, as in a function with `self`, is a read and a write, and not one instruction. `PORTB.led = true;`, by the name, is a single `sbi` on the Arduino Uno.
- **`half` and `float16`**, like `short` and `int16`, are different names: going from one to the other needs `as`.
- **Files that import each other** have to do it with `..@import`, not with a name.
- **Floating point** works on x86_64 and through LLVM, not on AVR or Xtensa. `float16` needs a processor with F16C.
- **Numbers of more than 64 bits** can't be arguments of a C function. On Windows they haven't been tested yet.
- **`nopanic!`** gives zero after a panic, without saying that there was one. Return `|T, bool|` when that matters.
- **`atomic!` in a register of the hardware** compiles, but is only safe as described in [atomics](carla/atomics).
- **`asm!`** only goes inside of a function, its operands have up to 64 bits (32 on the ESP32), and an argument of the function can't be an `out`: copy it to a `let` first.
- **Common global names** such as `c`, `i` or `total` can clash with local variables of the standard library: the error points to a file of `~/.carla/libs`.

# Every word of the language {#words}

The whole vocabulary fits in one page. If a word isn't here, it is the name of something that you or a library wrote.

| Keyword | Where |
| --- | --- |
| `let`, `var`, `const`, `mut` | [Variables and constants](carla/variables-and-constants); `mut self` in a method says to the reader that it changes the value |
| `fn`, `return`, `dyn`, `varargs` | [Functions](carla/functions), [one for every type](carla/generics), [variadic functions](carla/variadics) |
| `if`, `else`, `switch`, `case`, `default`, `where` | [If](carla/if), [switch](carla/switch), [concepts](carla/concepts) |
| `for`, `while`, `repeat`, `break`, `continue` | [Loops](carla/loops) |
| `defer` | [Defer](carla/defer) |
| `using`, `ns_using`, `as`, `sizeof` | [Type names](carla/using) |
| `extend`, `self` | [Extensions](carla/extend); `extend Concept for Type` in [concepts](carla/concepts) |
| `concept` | [Concepts](carla/concepts) |
| `namespace`, `set_symbol!` | [Namespaces and symbols](carla/namespaces) |
| `unfold`, `extern`, `export` | [Declarations](carla/unfold) |
| `our` | [Imports](carla/imports) |
| `constexpr`, `runa` | [Compile-time targets](carla/constexpr) |
| `reg`, `reg_ok` | [Registers and hardware](carla/registers), [with fields](carla/register-types), [peripherals](carla/peripherals) |
| `ro`, `wo`, `rw`, `w1c`, `step` | Only inside of a `reg`: [fields](carla/register-types), [peripherals](carla/peripherals) |
| `enum` | [Enums](carla/enum) |
| `syscall!` | [Low level](carla/low-level) |
| `asm!` | [Inline assembly](carla/asm) |
| `panic!`, `nopanic!` | [Panic](carla/panic) |
| `unsafe!` | [The same name again](carla/if) |
| `volatile!` | [Volatile](carla/volatile) |
| `atomic!` | [Atomics](carla/atomics) |
| `thread!` | What [threads](stdlib/threads) is made of on Linux: use the library |
| `true`, `false`, `nil`, `nullptr`, `_` | [Literals](carla/literals); `_` ignores a value, or returns nothing |

| Builtin | Where |
| --- | --- |
| `@import`, `@outside`, `@pragma` | [Imports](carla/imports) |
| `@_start` | [Getting started](carla/getting-started) |
| `@typeof`, `@typename`, `@sizeof`, `@alignof`, `@offsetof`, `@typeinfo`, `@fieldinfo`, `@fieldindex`, `@field`, `@note`, `@hasnote` | [Type reflection](carla/reflection) |
| `@fieldtype`, `@elemtype`, `@fieldcount`, `@hasfield`, `@kind`, `@zero`, `@setfield`, `@getfield` | [Types as values](carla/type-builtins) |
| `@destruct` | [Notes](carla/notes) |
| `@json`, `@jsonfree` | [JSON](carla/json), [read JSON](carla/json-read) |
| `@define`, `@redef`, `@undef` | [Macros](carla/macros) |
| `@for`, `@zip`, `@if`, `@elseif`, `@else`, `@assert`, `@embed` | [Repeat and choose code](carla/norn-control) |
| `@match` | [Syntax of your own](carla/match) |
| `@uncert` | [errors](stdlib/errors) |
