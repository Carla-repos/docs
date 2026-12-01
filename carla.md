# Carla
### Carla is a compiled, embeddable systems programming language that combines low-level control over memory, registers and syscalls with explicit syntax and a lightweight abstraction model.

The language sits at a systems programming level of abstraction: manual memory management, no runtime global variables, no implicit type conversions and direct hardware access, while still letting you organize data with tuples and attach behavior with `extend`.

### How a Hello World looks like?

```carla printf.crl
const io := @import("stdio");

@_start
int main = fn() {
    io.printf("Hello, world\n");
    0
}
```

Why `printf`? Because in Carla a string literal has type `c_strz` (a zero-terminated byte pointer, `byte*`), while `println` expects a `string` tuple (`|ulong, c_strz|`). You can convert a literal with `"text"::to_string()` when calling `println`.

Notice `@_start` above `main`: it expands the standard `entry` module (`..@import("entry")`), which wires the OS/architecture entry point (`_start` or `app_main`) to your `main` function and passes its return value as the exit code.

## References
- [Stdlib](stdlib)
- [Fn](carla/fn)
- [Basic types](carla/basic-types)

# Comments
### Comments let you leave notes or explanations in the source without affecting the generated code.

In Carla, line comments are written with `--`. Pay attention: `--` is the only token with two meanings in Carla—it is both a line comment and the decrement operator.

To avoid ambiguity with `x--`, `--` starts a comment **only** when the previous token is `;`, `{`, `}`, `,` or at the start of the file.

```carla comments-inc-dec.crl
int i = 12;
i--; -- i is now 11
```

## References
- [Syntax basics](carla/syntax-basics)

# Syntax basics
### Carla enforces explicit syntax rules at the lexer and expression parser level so blocks and expressions never collide.

Expressions that start with `(` must be prefixed with `.` (for example `.(1 + 2) * 3`). Bare `(...)` is parsed as an argument or condition block rather than a prefix expression, so the leading `.` tells the parser to evaluate a grouped expression.

Integer literals can be written in decimal (`10`, `-5`), hexadecimal (`0x10`) or octal (`0o10`). Binary literals (`0b0101`, up to 127 digits with optional `_`) are accepted only in bit-slice assignments (`reg[..., lo..hi] = 0b01;`). Floating-point literals are tokenized by the scanner, but rejected by the parser because the backend does not support `float` yet.

String literals cannot span multiple source lines and support `\n`, `\r`, `\t`, `\0`, `\\`, `\"` and `\xHH`. `sizeof(Type)` computes the byte size of any fixed-layout type at compile time.

```carla syntax.crl
let grouped := .(1 + 2) * 3;
let hex_val := 0x10;
let oct_val := 0o10;
let ptr_bytes := sizeof(byte*);
```

## References
- [Comments](carla/comments)
- [Basic types](carla/basic-types)

# Basic types
### Basic types are the primitive types built into the compiler, with no implicit conversions between them.

Carla provides two families of integer names:

* **Architecture word**: `int` and `uint` (size matches the target word; stored with width `0` internally).

* **Fixed-width integers**: `byte` / `int8` / `ibyte` (signed 8-bit), `char` / `ubyte` / `uint8` (unsigned 8-bit), `short` / `int16` / `ishort` (16-bit), `ushort` / `uint16`, `word` / `int32` / `iword` (32-bit), `uword` / `uint32`, `long` / `int64` / `ilong` (64-bit) and `ulong` / `uint64`.

Other built-in types are `bool` (8-bit signed integer), `void`, `c_strz` (alias for `byte*`), `generic_ptr` (untyped pointer) and `fn_ref` (function pointer). The special literal `nil` is an untyped pointer.

Because the right-hand side of a declaration cannot see the left-hand side type, a plain integer literal like `0` always has type `int`. Assigning it to any other type requires an explicit `as` cast. `as` allows conversions between integer and integer, pointer and pointer, and pointer and 64-bit integer (`int`, `uint`, `int64`, `uint64`, `long`, `ulong`).

```carla integers.crl
int a = 0;
short b = 0 as short;
word c = 0 as word;

int8 d = 0 as int8;
int16 e = 0 as int16;
```

## References
- [Let](carla/let)
- [Using](carla/using)

# Using
### `using` creates a named alias for a primitive, pointer, array or tuple type so complex layouts stay readable.

Carla deliberately has no `struct` or `union` declarations. Instead, you group fields into tuples (`|T1, T2|`) and name them with `using` (or its keyword alias `ns_using`).

Because `int` and `uint` have internal bit-width `0`, tuple elements that will be destructured or sized with `sizeof(...)` must use fixed-width types like `int32`, `int64` or `ulong`. Fixed-size array types (`T[N]`) are also valid inside type declarations and `sizeof(T[N])`, though direct array indexing is not implemented yet.

```carla using.crl
using type_name = int16;
using Pair = |int64, int64|;

type_name x = 1 as type_name;
```

## References
- [Basic types](carla/basic-types)
- [Extend](carla/extend)
- [Var](carla/var)

# Let
### `let` infers a variable's type from its initializer so you do not have to repeat long type names on both sides of `=`.

In Carla, the right side of a definition cannot reach the left side. Writing `short b = 0 as short;` is redundant, so `let` with `:=` infers the type directly from the expression.

```carla let.crl
let name := "John Doe"; -- c_strz
let age := 21 as byte;  -- 21 defaults to int, cast to byte
```

You can also use `let` in the header of `if`, `while` and C-style `for` statements to bind a value or destructure a tuple into the statement's local scope. Use `_` to discard an element.

## Examples

```carla if_let.crl
if let a, b := make_pair(3 as int64, 4 as int64); b != 0 as int64 {}
```

```carla while_let.crl
int acc = 0;
while let x, y := make_pair(1 as int64, 2 as int64); acc < 3 {
    acc += x as int;
}
```

## References
- [Basic types](carla/basic-types)
- [Var](carla/var)
- [If](carla/if)
- [While](carla/while)
- [For](carla/for)

# Var
### `var` destructures a tuple in `if`, `while` or `for` just like `let`, except it declares the bindings in the enclosing parent scope.

You cannot use `var` as a standalone declaration outside `if`, `while` or `for`. When used inside a statement header, the extracted variables survive after the statement ends.

Because Carla does not yet support direct tuple assignment (`t = ...`), `if var a, b := tuple; false {}` is also the standard idiom to unpack a tuple's fields into local variables.

```carla var.crl
..@import("strings");
..@import("sys");

ulong reverse_print = fn(string str) {
    for var sz, ptr := str; sz > 0; sz -= 1 {
        write(1, ptr + sz - 1, 1); -- x86-64-linux
    }
    return sz; -- sz is available here
}

@_start
int main = fn() {
    reverse_print("Testing in Carla"::to_string()) as int
}
```

## References
- [Let](carla/let)
- [Using](carla/using)
- [While](carla/while)
- [For](carla/for)

# Operators and Pointers
### Carla provides explicit arithmetic, bitwise, logical and pointer operators with strict type matching and zero hidden coercions.

Binary arithmetic (`+`, `-`, `*`, `/`, `%`), bitwise (`&`, `|`, `^`, `<<`, `>>`) and comparison (`==`, `!=`, `<`, `<=`, `>`, `>=`) operators require identical types on both sides (integer literals automatically adapt to the other operand's integer type when they fit). Comparisons cannot be chained: write `a < b && b < c`.

Logical `&&` and `||` strictly require `bool` on both sides; integers are never truthy. Unary `!` negates integers (including `bool`), and unary `-` negates signed integers.

Compound assignments (`+=`, `-=`, `*=`, `/=`, `%=`, `&=`, `|=`, `^=`, `<<=`, `>>=`) and `++`/`--` work on variables, `p.*` and `p[i]`, provided the place contains no function calls.

Pointers use `&var` to take an address, `p.*` to dereference for read or write, and `p[i]` to index element `i` (where `i` is a 64-bit integer scaled by `sizeof(*p)`). Adding or subtracting an integer offset (`ptr + n`, `ptr - n`) also scales by `sizeof(*p)`, which requires `*p` to have a fixed byte size.

```carla pointers.crl
let x := 10;
let px := &x;
px.* = 42;
px[0] += 1;
```

## References
- [Basic types](carla/basic-types)
- [Comments](carla/comments)

# Fn
### Functions are the executable units of a Carla program and are defined as typed bindings using `fn`.

A function definition starts with its return type, followed by `name = fn(params)`. Unlike variables, the type on the left specifies the **return type** of the function. Parameters that share the same type can omit the repeated type name (for example `fn(int a, b)`).

Single-expression functions can skip `{}` and use `->` followed by an expression ending with `;`.

```carla fns.crl
-- Block function
int a = fn(int x) {
    let b := x + 5;
    b * 20
}

-- Single-expression function
@_start
int main = fn() -> a(10) - 300;
```

## References
- [Return](carla/return)
- [Unfold](carla/unfold)
- [Function references](carla/fn-ref)

# Return
### Functions can exit explicitly with `return` or implicitly via the final expression of a block without a semicolon.

Inspired by Rust, omitting `;` on the last expression of a function body returns its value automatically. Multiple values matching a tuple return type can be returned with `return a, b;`.

```carla return.crl
int abc = fn() {
    return 0;
}

int xyz = fn() {
    0
}

using Pair = |int64, int64|;

Pair make_pair = fn(int64 a, b) {
    return a, b;
}
```

## References
- [Fn](carla/fn)
- [Defer](carla/defer)

# Defer
### `defer` schedules an expression to execute in reverse (LIFO) order right before the enclosing scope or function returns.

`defer` must be followed by a valid expression ending with `;`. It is evaluated at exit paths (both explicit `return` and implicit block end), making resource cleanup deterministic without extra nesting.

```carla defer.crl
const io := @import("stdio");
..@import("strings");

@_start
int main = fn() {
    defer io.println("cleanup"::to_string());
    io.println("work"::to_string());
    0
}
```

## References
- [Return](carla/return)
- [Fn](carla/fn)

# If
### `if` branches execution based on a `bool` condition and supports optional Go-style header bindings and inline bodies.

Conditions must have type `bool`. Each branch takes either a `{ ... }` block or `: stmt;` for a single inline expression or keyword statement (`return`, `break`, `continue`). Remember that inline `:` bodies treat identifier-led code as an expression, so an inline assignment like `: a += 1;` must be written inside `{ a += 1; }`.

An `if ... { a } else { b }` whose branches both end in an expression without `;` of the same type produces a value. In the current compiler, assigning `let x := if ...` inside a non-`void` function treats branch tails as returns from the enclosing function, so keep value-producing `if` expressions in dedicated helper functions or `void` functions.

```carla if.crl
int max2 = fn(int a, b) {
    if a > b { a } else { b }
}

@_start
int main = fn() {
    let m := max2(3, 7);
    if m == 7 : return 0;
    1
}
```

## References
- [Let](carla/let)
- [Var](carla/var)
- [While](carla/while)

# While
### `while` repeats a body as long as a `bool` condition holds, optionally re-evaluating a `let` or `var` header binding each iteration.

If a `let` or `var` binding is present before the condition (`while let a, b := f(); cond { ... }`), the expression `f()` is evaluated and destructured on **every** iteration before `cond` is checked. `let` scopes the bindings to the loop; `var` places them in the parent scope.

```carla while.crl
@_start
int main = fn() {
    let i := 0;
    while i < 5 {
        i++;
    }
    0
}
```

## References
- [Let](carla/let)
- [Var](carla/var)
- [Break and Continue](carla/break-continue)

# For
### `for` supports integer range iteration, C-style three-clause loops and one-time Go-style header bindings.

Carla offers three forms of `for`:

* **Range loop**: `for 0..5 { ... }` (exclusive upper bound) or `for int i : 0..=3 { ... }` (inclusive upper bound, typed or `let`-inferred loop variable). Bounds must be integers of the same type.

* **C-style loop**: `for int i = 0; i < 3; i++ { ... }`, where any of the three clauses can be empty (`for ; cond; { ... }`).

* **Binding header**: `for var a, b := expr; cond; step { ... }`, which evaluates and destructures `expr` **once** before the first iteration (unlike `while`, which re-evaluates on every iteration).

```carla for.crl
@_start
int main = fn() {
    let total := 0;

    for int i : 0..=3 {
        total += i;
    }

    for int j = 0; j < 3; j++ {
        total += j;
    }

    0
}
```

## References
- [While](carla/while)
- [Break and Continue](carla/break-continue)
- [Var](carla/var)

# Break and Continue
### `break` exits the innermost `while` or `for` loop immediately, while `continue` jumps to its next iteration step.

Both keywords are valid only inside a loop body and must be terminated with `;` (unless they are the last token before `}`). In `for` loops, `continue` jumps to the step clause before re-testing the condition.

```carla break_continue.crl
@_start
int main = fn() {
    let sum := 0;
    for int i : 0..10 {
        if i == 2 : continue;
        if i == 5 : break;
        sum += i;
    }
    0
}
```

## References
- [While](carla/while)
- [For](carla/for)

# Extend
### `extend` attaches functions and methods to any type—combining Data-Oriented tuple layouts with Object-Oriented call syntax.

Inside `extend Type { ... }`, methods whose first parameter is `self` or `mut self` receive a pointer (`Type*`) to the receiver as a hidden first ABI argument (`__carla_abi_extension_<Type>_<method>`).

How you call an extended function controls how `self` is passed:

* **`value.method(...)`**: passes `&value` for a variable, or `p` directly when called on `p.*` or `p[i]` without copying.

* **`expr::method(...)`**: accepts temporary rvalues (such as `"hello"::to_string()`) by storing the temporary in a caller stack slot valid until the end of the statement and passing its address as `self`.

* **`Type.fn(...)`**: calls functions in `extend Type` that do not take `self` (such as constructors).

```carla extend.crl
const io := @import("stdio");
..@import("strings");

using Person = |int32, string|;

extend Person {
    Person make = fn(int32 age, c_strz name) {
        return age, name.to_string();
    }

    void show = fn(self) {
        if var age, name := self.*; false {}
        io.printf("Person: %\n", name);
    }

    void birthday = fn(mut self) {
        let p_age := self as int32*;
        p_age.* += 1 as int32;
    }
}

@_start
int main = fn() {
    let p := Person.make(20 as int32, "Carla");
    p.birthday();
    p.show();
    0
}
```

## References
- [Using](carla/using)
- [Operators and Pointers](carla/operators-and-pointers)

# Variadics
### Variadic parameters accept zero or more trailing arguments on the caller's stack without heap allocation.

The last parameter of a function can be either a typed variadic (`[]T`) or a dynamic variadic (`[]dyn`). If you omit the parameter name, it defaults to `varargs`.

* **`[]T name`**: packs all extra arguments (each strictly of type `T`) into a `|ulong, T*|` tuple (`count`, `ptr`).

* **`[]dyn name`**: packs any non-`void`, non-array arguments (literals `nil` must be cast, e.g. `nil as byte*`) into `|ulong, string*, generic_ptr|` (`count`, array of type names, array of 8-byte slots). Larger values like `string` or tuples are stored as pointers in the 8-byte slot. Using `[]dyn` requires `string` and `c_strz.to_string` in scope.

```carla variadics.crl
const io := @import("stdio");
..@import("strings");

int32 sum_all = fn([]int32 nums) {
    if var count, ptr := nums; false {}
    let acc := 0 as int32;
    for ulong i : (0 as ulong)..count {
        acc += ptr[i];
    }
    acc
}

void log_first_type = fn([]dyn) {
    if var count, types, raw := varargs; false {}
    if count > (0 as ulong) {
        io.printf("first arg type: %\n", types[0]);
    }
}

@_start
int main = fn() {
    let total := sum_all(10 as int32, 20 as int32, 30 as int32);
    log_first_type("hi", total);
    0
}
```

## References
- [Fn](carla/fn)
- [Using](carla/using)

# Function references
### `::name` takes the address of a function as a `fn_ref`, and `fn ptr(...)` invokes it indirectly.

You can take `::func` only for functions whose return type is `void`, a pointer or a 64-bit integer (`unfold` functions have no address and are rejected). Because `fn_ref` is an opaque function pointer, it cannot be dereferenced with `.*` or used in pointer arithmetic; call it with `fn var_name(args...)`.

```carla fn_ref.crl
const io := @import("stdio");
..@import("strings");

void greet = fn(c_strz msg) {
    io.println(msg.to_string());
}

void run_cb = fn(fn_ref cb, c_strz arg) {
    fn cb(arg);
}

@_start
int main = fn() {
    let cb := ::greet;
    run_cb(cb, "Callback ok");
    0
}
```

## References
- [Fn](carla/fn)
- [Unfold](carla/unfold)

# Unfold
### `unfold` forward-declares a function signature so it can be called before its body is defined.

In Carla, regular symbols cannot be redefined in the same scope (`name is already known`). `unfold` registers a forward prototype (`UnfoldFunction`) that is explicitly replaced when the real function definition appears later. An `unfold` declaration must specify a return type and end with `;` instead of a body.

```carla unfold.crl
unfold int add = fn(int a, b);

@_start
int main = fn() {
    add(2, 3) - 5
}

int add = fn(int a, b) -> a + b;
```

## References
- [Fn](carla/fn)
- [Function references](carla/fn-ref)

# Extern and Export
### `extern` declares functions provided by external object files or libraries, while `export` marks symbols for linkage visibility.

`extern` declarations require an explicit return type and end with `;` (external variables are parsed as `todo!()` in codegen and are not supported yet). Prefixing a function definition with `export` emits the `export` directive in the generated IR.

```carla export.crl
export int exported_add = fn(int a, b) -> a + b;

@_start
int main = fn() {
    exported_add(1, 2) - 3
}
```

## References
- [Fn](carla/fn)
- [Unfold](carla/unfold)

# Constexpr
### `constexpr` evaluates a compile-time Runa (Lua) condition and keeps or discards the following block before IR generation.

Conditions use `runa:` inside `constexpr(runa: <lua_expr>)`, reading target variables such as `os` and `arch` defined in `core/constexpr.lua`. If the expression evaluates to false, the compiler consumes and drops the guarded block or statement completely so target-specific code never reaches the backend on mismatched platforms.

```carla constexpr.crl
const io := @import("stdio");
..@import("strings");

@_start
int main = fn() {
    constexpr(runa: os == Linux and arch == x86_64) {
        io.println("Linux x86_64"::to_string());
    }
    0
}
```

## References
- [Syscall](carla/syscall)
- [CLI and Project](carla/cli)

# Syscall
### `syscall!` emits a direct operating-system syscall instruction with a hexadecimal syscall number.

Syntax is `syscall! 0xNN(args...)`, returning an `int`. Because syscall numbers and ABI register mappings depend on the OS and CPU architecture, `syscall!` is normally wrapped inside `constexpr(runa: ...)`.

```carla syscall.crl
int write_stdout = fn(byte* data, uint size) {
    constexpr(runa: os == Linux and arch == x86_64) {
        return syscall! 0x1(1, data, size);
    }
}

@_start
int main = fn() {
    write_stdout("hi\n", 3 as uint);
    0
}
```

## References
- [Constexpr](carla/constexpr)
- [Stdlib](stdlib)

# Reg
### `reg[...]` and `reg_ok[...]` describe hardware registers, SIMD lanes, memory-mapped addresses and I/O ports directly in the language.

Arguments inside `[...]` are read as raw hardware descriptors: `KIND, target[, size][, lane_ty, lane_idx][, ro|wo|rw][, lo..hi|lo..=hi]`.

* **Location kinds**: `sreg` (special/system register), `vreg` (SIMD vector register, up to 2048 bits), `mem` (memory-mapped address, default 8 bits) and `io` (I/O port, default 8 bits). Note: because `reg` is a reserved keyword in the lexer, passing `reg` as the first kind argument inside `reg[reg, ...]` or `reg_ok[reg, ...]` currently triggers a parser mismatch; use `sreg`, `vreg`, `mem` or `io`. Also avoid naming an `@import` alias `io` in the same file as `reg[io, ...]` or `reg_ok[io, ...]`, since Norn substitutes the alias identifier.

* **Modifiers**: `ro`, `wo` or `rw` (default `rw`) enforce read/write checks at compile time; SIMD lane types are `u8`..`u128`, `i8`..`i128`, `f16`, `f32`, `f64`.

* **Slices**: a bit slice (`lo..hi` or `lo..=hi`) is not a plain value on its own—read it with `.*` and write it with `= 0b...` using a binary literal that fits the slice width. A whole SIMD lane without a bit range is a value of that lane's type and supports normal expressions, `+=` and `++`.

* **Probing**: `reg_ok[...]` validates the descriptor at compile time and evaluates to a `bool` (`true` if valid, `false` otherwise).

```carla reg_ok.crl
@_start
int main = fn() {
    let has_mem := reg_ok[mem, 0x2000, 32, ro];
    let has_io := reg_ok[io, 0x25, 8, 0..=3];
    let has_vreg := reg_ok[vreg, ymm0, 256, u32, 5];

    if has_mem && has_io && has_vreg : return 0;
    1
}
```

## References
- [Syntax basics](carla/syntax-basics)
- [Constexpr](carla/constexpr)

# CLI and Project
### The `carla` CLI initializes workspaces, compiles targets configured in `target.eva`, flashes microcontrollers and manages packages.

A project workspace created by `carla init` contains `src/main.crl`, `core/constexpr.lua`, `target.eva`, `Sake` and `target/`. Commands available in the CLI:

* **`carla init`**: creates the default project structure in the current directory.

* **`carla build`**: runs Norn, Runa, the Carla compiler and Morgana workers via `Sake`. Flags: `-C` / `--constexpr <file>`, `-m` / `--main <file>`, `-M` / `--mcu <board>`, `-t` / `--target <arch-os>`, `-o` / `--output-format <native-bin,static-archive,shared-object>` and `-l` / `--libs <shared:name,static:name>`.

* **`carla upload`**: flashes `target/<target>` to an MCU. Flags: `-t` / `--target <arch>`, `-m` / `--mcu <board>`, `-b` / `--baudrate <rate>` (default `115200`) and `-d` / `--device <path>` (default `/dev/ttyUSB0` on Linux).

* **`carla pkg`**: installs or updates packages. Flags: `-i` / `--install <pkg>`, `-u` / `--update <pkg>`, `-p` / `--provider <name>` (default `github`), `-g` / `--global` and `-h` / `--help`.

* **`carla version` and `carla help`**: display compiler version and available commands.

* **`--platform:<ns>`**: global compiler trick that switches default flag lookups from `@target` in `target.eva` to `@<ns>` (for example `carla upload --platform:esp32`).

```sh cli.sh
carla init
carla build
carla build -t x86_64-linux -o native-bin,shared-object -l static:foo
carla upload -t xtensa_lx7 -m esp32 -b 115200 -d /dev/ttyUSB0
carla pkg --install author@lib --global
```

## References
- [Overview](ai_memory/overview.md)
- [Constexpr](carla/constexpr)
