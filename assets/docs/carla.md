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

Integers can be decimal, hexadecimal (`0xFF`), octal (`0o17`) or binary (`0b101`). Comments start with `--`.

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

`using Name = Type;` gives a type a name.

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

Use `return` for early exits:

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

`:` replaces the braces when the body is a single statement:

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
| `case 1:` | One value |
| `case 1, 2, 3:` | Any of the values |
| `case 1, 2 where cond:` | One of the values, if the guard is also true |
| `case let x:` | Anything, with the value bound to `x` |
| `case let x where cond:` | Anything that passes the guard |
| `default:` | Whatever is left |

# Loops

Ranges for counting, `while let` for reading until something ends, and the C form when you need it. All of them compile to the same machine code as a hand-written loop.

```carla
-- in main
for let i : 0..3 { io.printf("% ", i); }             -- range, end not included
for 0..2 { io.print("x "); }                          -- no variable
for int i = 0; i < 6; i += 2 { io.printf("% ", i); }  -- C style
io.println("");
```

```output
0 1 2 x x 0 2 4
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

Write the cleanup next to the allocation. `defer` runs it when the function ends, whatever `return` was taken, and the last one runs first.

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

# Tuples

Carla has no `struct` or `union`. A tuple groups data in declaration order, with a layout that you can predict and measure.

```carla
using Person = |int, c_strz|;

Person make = fn() { 7, "Lucas" }
void birthday = fn(Person* p) { p->0.* += 1; }

-- in main
let p := make();
birthday(&p);

let q := .(Person { 30, "Ana" });      -- built in place

if let age, name := p; true { io.printf("% %\n", name, age); }
if let age, name := q; true { io.printf("% %\n", name, age); }
```

```output
Lucas 8
Ana 30
```

`p->0` is a pointer to member 0 and `p->0.*` is the member itself, to read or write.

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
let p := Person.make(14, "Lucas");     -- no self: called on the type
p.birthday();
p.show();
Person.show(&p);                        -- the same call, written out
Person.make(3, "Ana")::show();          -- `::` accepts a temporary
io.printf("%\n", 21::twice());
```

```output
Lucas is 15
Lucas is 15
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

A concept says what a type must be able to do, and the compiler checks it where you call the function. The error is about your type, not about line 40 of somebody's template.

```carla
concept Scalable = T where (int) T.twice && (int) T.half;

extend int {
    int twice = fn(self) { self.* * 2 }
    int half = fn(self) { self.* / 2 }
}

extend int32 {
    int twice = fn(self) { .(self.* as int) * 2 }
    int half = fn(self) { .(self.* as int) / 2 }
}

int both = fn<T>(T: Scalable v) { v.twice() + v.half() }

-- in main
let a := 10;
let b := 20 as int32;
io.printf("% %\n", both(a), both(b));
```

```output
25 50
```

A type that lacks one of the functions doesn't compile:

```carla | fails
concept Scalable = T where (int) T.twice;
int doubled = fn<T>(T: Scalable v) { v.twice() }

-- in main
let flag := true;
io.printf("%\n", doubled(flag));
```

```output
Type `bool` does not satisfy concept `Scalable`: missing extended method `.twice`
```

## Footer
For now the value has to fit in a machine word. To use a concept with a tuple, extend a pointer to it (`using SquareRef = Square*;`).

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

| Directive | Use |
| --- | --- |
| `@define`, `@redef`, `@undef` | Macros |
| `@match` | Macros with a pattern |
| `@for`, `@zip` | Repeat code |
| `@if`, `@elseif`, `@else`, `@assert` | Conditions over macros |
| `@embed("./file")` | The text of a file |

## References
- Norn|https://github.com/devlucasfs/norn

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
Person make = fn() { 7, 14 as byte }

-- in main
let p := make();

@destruct(p);
io.printf("% %\n", id, age);

@destruct(p, "json");
io.printf("% %\n", user_id, years);
```

```output
7 14
7 14
```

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
| `@field(ptr, "key", "value")` | The member itself, to read or write |
| `@destruct(v)` | One variable per member |
| `@json(v / ptr)` | The value as JSON |

## A member by its note

`@field` finds a member by name instead of by position, so adding one at the front of the tuple breaks nothing:

```carla
using Person = |int `id:"id"`, byte `id:"age"`|;
Person make = fn() { 7, 14 as byte }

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

# JSON

One call serializes a type, and the keys are already in the binary: the compiler walks the type, so nothing is discovered at run time.

```carla
..@import("json");

using Address = |string `json:"street"`, uint16 `json:"number"`|;
using Person = |int `id:"id" json:"user_id"`, byte `id:"age"`,
                Address `json:"address"`, int `json:"-"`|;

Person make = fn() {
    7, 14 as byte, Address { "Main \"St\""::to_string(), 12 as uint16 }, 999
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
{"user_id":7,"age":14,"address":{"street":"Main \"St\"","number":12}}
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
- Inside a library, `@outside { ..@import("strings"); }` keeps those imports out of the namespace of the library.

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
| `os` | `Linux`, `Windows`, `Darwin`, `NO_OS`... |
| `larch` | With `-t llvm`, the machine chosen by `--larch` |
| `floats`, `wide` | 1 when the program uses floats, or numbers of more than 64 bits |

## References
- Add your own definitions|runa/definitions

# Low level {#low-level}

System calls, registers and function addresses are part of the language. No inline assembly, no compiler attribute and no vendor header.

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
| `syscall! 0xNN(...)` | Direct system call |
| `extern T name = fn(...);` | A function defined elsewhere, such as in C |
| `export T name = fn(...) {...}` | Keeps the raw symbol name, for others to link |
| `reg[...]` | A register, an I/O port or a memory address |

## Registers

You say what kind of location it is, how many bits it has and which of them you want:

```carla file:src/main.crl | target:avr_atmega328p board:arduino
@_start
void main = fn() {
    reg[io, 0x04, 8, 5..6] = 0b1;      -- DDRB, bit 5: the LED pin is an output
    reg[io, 0x05, 8, 5..6] = 0b1;      -- PORTB, bit 5: LED on
    while true { }
}
```

| Location | Meaning |
| --- | --- |
| `reg[reg, ax, 64]` | General register |
| `reg[sreg, ccount, 32]` | Special register |
| `reg[vreg, xmm0, 128]` | SIMD register |
| `reg[mem, 0x2000, 32, ro]` | Memory-mapped address, read only |
| `reg[io, 0x25, 8, 0..3]` | Bits of an I/O port |

## Footer
Slices of bits are written with `=` and a binary literal, and read with `.*`. To build this example, add the override of the [Sake docs](sake/override) to your project.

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
| `carla build` | Compiles (`-t` target, `-M` board, `-m` entry file, `-o` formats, `-l` libs) |
| `carla upload` | Flashes a microcontroller (`-t` target, `-m` board, `-d` device, `-b` baud rate) |
| `carla pkg` | `-i author@lib` installs, `-u author@lib` updates, `-g` uses the global path |
| `carla version`, `carla help` | Version; every command with its flags |

With `-g` a package is imported by its name, `@import("foo.h")`. Installed in the project, it is imported by its path. Then add `shared:foo` to the `libs` of the artifact.

## References
- target.eva|eva/project-files
- Sake|sake/overview

# Known limitations {#known-limitations}

It is better to read these here than to find them at midnight. They are gaps of the alpha, not decisions of design.

- **Concepts** only accept values that fit in a machine word, and a function can't have two parameters with the same concept.
- **Inclusive ranges** (`0..=9`) are rejected in loops. Use `0..10`.
- **`let p := T { ... };`** with a tuple needs a group: `let p := .(T { ... });`. Arrays don't.
- **Arrays inside tuples** can be measured, but not built.
- **`@field(&p, ...)`** only works for the first member. Keep the pointer in a variable first.
- **Tuple types written inline in a builtin**, as in `@sizeof(|int, byte|)`, are split at the comma. Name the type with `using`.
- **Comparisons inside a returned tuple** (`x, x > 2`) fail to build. Return `true` / `false` from an `if`.
- **`printf` with a `string`** adds an error text after it. Print it with `print` or `println`. `c_strz` and `heap_string` are fine.
- **AVR** needs two lines in the `Sake` of the project, see [override a step](sake/override).
- **Floating point** works on x86_64 and through LLVM, not on AVR or Xtensa. There is no math library yet: declare the functions of C with `extern` and build with `-l shared:m`.
- **Numbers of more than 64 bits** can't be arguments of a C function.
- **Short global names** such as `c` or `i` can clash with local variables of the standard library.
