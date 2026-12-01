# Carla
### Carla is a small, statically typed and compiled language for low-level work: systems code, embedded firmware and anything that has to talk directly to C, to registers or to the operating system, without hiding what the machine is doing.

Carla keeps the language small and explicit. Types are always visible, there are no implicit conversions between them (you cast with `as`), and the things other languages hide behind a runtime are plain language features here: pointers, tuples, system calls and hardware locations (`reg[...]`).

What you get out of the box:

- **Explicit, strict types.** Integers of fixed size (`int8` ... `int64`, `uint8` ... `uint64`), a word-sized `int`/`uint`, `bool`, pointers (`T*`), tuples (`|int32, byte*|`) and aliases (`using`).
- **Functions as values you declare.** `int32 add = fn(int32 a, int32 b) -> a + b;`
- **Extension functions.** `extend T { ... }` gives a type its own functions, called as `value.name()`.
- **Direct system and hardware access.** `syscall!` for raw system calls and `reg[...]` for registers, SIMD lanes, memory-mapped addresses and I/O ports.
- **C interoperability.** Call C with `extern`, be called from C with `export`.
- **Small control flow with Go-style bindings.** `if`, `while` and `for` can destructure a tuple in their header (`if let a, b := f(); b != 0 { }`).
- **Compile-time evaluation** with `constexpr`.

Carla is built around a few tools that you will see mentioned by name: **Norn** (the precompiler, responsible for things such as `@import`), **Runa** (compile-time `constexpr` evaluation), **Eva** (the configuration format used by `target.eva`) and **Morgana** (the backend that produces the final binary, and the one that decides which architectures and operating systems are supported). Each one has its own documentation.

> Carla is in **alpha**. Things change between versions, and some features described in these docs are still being finished. To install it, use the official downloads page: <https://carla-lang.vercel.app/downloads>.

## Example

```carla hello.crl
-- `@_start` is a Norn directive that marks the program entry point
@_start
int main = fn() {
    syscall! 0x01(1, "Hello, Carla!\n", 14); -- write(1, ...) on x86-64-linux
    0
}
```

Create a project and build it:

```text
carla init
carla build
```

## References
- [Compiler features](carla/compiler-features)
- [Language basic syntax](carla/syntax)
- [Keywords](carla/keywords/index)
- [C, ABI and FFI](carla/c-abi-ffi)

# Compiler features
### The `carla` command is the single entry point of the toolchain: it creates projects, builds them, flashes boards and installs packages. Everything is a command with flags, and every flag can have a default value stored in your project.

```text
carla <command> [flags]
```

Run `carla help` to list every command and flag of your installed version, and `carla version` to print the version.

## Commands

| Command | What it does |
|---|---|
| `version` | Shows the installed Carla version. |
| `help` | Lists all commands, their flags and the available tricks. |
| `init` | Makes the current folder a Carla project. |
| `build` | Compiles your project. |
| `upload` | Flashes your program to a microcontroller. |
| `pkg` | Installs and updates packages. |

### init

Creates, in the current folder: `target.eva` (project settings), `Sake` (the build rules of your project), `.gitignore`, `src/main.crl` and `core/constexpr.lua` (the defines file used by `constexpr`).

```text
carla init
```

### build

Compiles the project. The result goes to `target/<arch>-<os>/<output-format>/`. Each *artifact* (a target plus its output formats) is built in parallel, and the compiler shows one line per job with its time.

| Flag | Short | Value | Meaning |
|---|---|---|---|
| `--main` | `-m` | file | Entry file of the program. |
| `--constexpr` | `-C` | file | Lua defines file used by `constexpr`. |
| `--target` | `-t` | `arch` or `arch-os` | Output architecture and operating system. Overrides every artifact of `target.eva`. |
| `--mcu` | `-M` | name | Board name, for microcontroller targets. |
| `--output-format` | `-o` | list | Output formats, comma separated. Overrides `target.eva`. |
| `--libs` | `-l` | list | Libraries as `<kind>:<name>`, comma separated. Overrides `target.eva`. |

Output formats: `native-bin`, `static-archive` and `shared-object`. Library kinds: `shared` and `static`.

```text
carla build
carla build -t xtensa_lx7 -M esp32 -o native-bin
carla build --output-format native-bin,shared-object --libs shared:m,static:mylib
```

Without `--main` and `--constexpr` (on the command line or in `target.eva`) the build stops, so most projects keep them in `target.eva`.

The `target.eva` of a project lists its artifacts in the `artifacts` field of the `target` namespace. Each artifact is either a plain target string (`"auto"` picks the machine you are running on) or a map with the fields `target`, `outputs` (a list of output formats) and `libs` (a list of `<kind>:<name>` strings). Without `outputs` an artifact builds `native-bin`. The Eva syntax itself is described in the Eva documentation.

### upload

Flashes a build from `target/<target>/` to a board.

| Flag | Short | Value | Meaning |
|---|---|---|---|
| `--target` | `-t` | name | Architecture whose build folder is flashed (required). |
| `--mcu` | `-m` | name | Board name (required). |
| `--device` | `-d` | path | Serial device. Default: `/dev/ttyUSB0` on Linux, `COM3` on Windows, `/dev/tty.usbserial` on macOS. |
| `--baudrate` | `-b` | number | Baud rate. Default: `115200`. |

```text
carla upload -t xtensa_lx7 -m esp32
```

### pkg

Manages packages, written as `author@lib`. It needs `curl` and `git`, and the package repository must have a `target.eva` at its root.

| Flag | Short | Value | Meaning |
|---|---|---|---|
| `--install` | `-i` | package | Installs a package. |
| `--update` | `-u` | package | Updates an installed package. |
| `--provider` | `-p` | name | `github` (default), `codeberg` or `bitbucket`. |
| `--global` | `-g` | | Installs in the libs path shared by all your projects (recommended). Without it the package goes to `local-packages/` in the project. |
| `--help` | `-h` | | Shows this help. |

Use `--install` or `--update`, never both in the same command.

```text
carla pkg --install author@lib --global
carla pkg -u author@lib -g -p codeberg
```

## Flag defaults from target.eva

Any flag can have a default value in `target.eva`. When you do not pass a flag, the compiler looks for a field with the flag's own name in the `@target` namespace (`--main` reads `main`). Flags with a dash in the name are split: `--output-format` reads the field `format` inside `@output`. Flags you pass explicitly always win.

## Tricks

Tricks are flags that do not belong to a single command and change the compiler globally.

### --platform:\<ns\>

Switches the namespace used for defaults from `@target` to `@<ns>`, so one project can keep different defaults per platform.

```text
carla upload --platform:esp32
```

## References
- [Overview](carla/overview)
- [C, ABI and FFI](carla/c-abi-ffi)

# Language basic syntax
### Carla has a small syntax, but a few of its rules are different from C and Go (comments, the dot before a parenthesis, the space after a minus). Knowing them upfront saves most of the first compiler errors.

## Statements and blocks

Source files use the `.crl` extension. A statement ends with `;`. A block is written with `{ }`, and the last expression of a block, when it has **no** `;`, is the value of that block (for a function body, its return value).

A `{ }` or `( )` found at the *start* of a statement opens a nested scope. Names declared inside it are gone when it ends.

In a function that returns `void`, end every expression statement with `;`: an expression left without `;` at the end of a block is taken as the value to return.

Conditions do not use parentheses: `if a > b { }`, `while n != 0 { }`.

## Comments

A comment starts with `--` and goes to the end of the line. There are no block comments.

A `--` is only a comment when it comes at the start of the file or right after a `;`, `{`, `}` or `,`. Anywhere else (for example right after an expression) `--` is the decrement operator.

```carla comments.crl
-- A comment at the start of a file.
int five = fn() {
    int x = 5; -- valid right after a `;`
    x
}
```

## Parentheses at the start of an expression

Because a `(` at the start of a statement opens a scope, an expression that **starts** with a parenthesis must be prefixed with a dot. The same applies to the value of a declaration, to the body of a single-line function (`->`) and to `defer`. Everywhere else (call arguments, `return`, the right side of `=`, conditions) parentheses work normally.

```carla dot_paren.crl
int calc = fn(int a, int b) -> .(a + b) * 2;
```

## Minus needs a space

`-` followed directly by a digit is read as a negative number. So `n-1` is `n` followed by the literal `-1`, which is a syntax error. Write binary minus with spaces.

```carla minus.crl
int dec = fn(int n) -> n - 1; -- `n-1` would not work
```

## Literals

| Literal | Examples | Notes |
|---|---|---|
| Integer | `42`, `-7`, `0x2A`, `0o52` | Default type is `int`. A literal adapts to the integer type on the other side of an operator, an assignment or a variadic argument, and the compiler rejects values that do not fit. |
| Binary | `0b0101`, `0b1111_0000` | Used to set bit slices of `reg[...]` locations. The number of digits is part of the literal. |
| Boolean | `true`, `false` | Type `bool`. |
| String | `"Hello\n"` | One line only. Escapes: `\n`, `\r`, `\t`, `\0`, `\\`, `\"`, `\xHH`. Type `c_strz` (a `byte*`). Every literal is static data, and equal literals share one copy. |
| Null pointer | `nil` | Fits in any pointer. |

Floating point literals are recognized by the scanner, but the compiler does not support a float type yet.

## Types

| Type | Meaning |
|---|---|
| `void` | No value. |
| `int`, `uint` | Signed and unsigned integer of the target's native word size. |
| `int8`/`byte`/`ibyte`, `uint8`/`ubyte`/`char` | 8-bit signed / unsigned. |
| `int16`/`short`/`ishort`, `uint16`/`ushort` | 16-bit. |
| `int32`/`word`/`iword`, `uint32`/`uword` | 32-bit. |
| `int64`/`long`/`ilong`, `uint64`/`ulong` | 64-bit. |
| `bool` | Result of comparisons and the only type accepted by conditions. |
| `T*` | Pointer to `T` (`byte**` is a pointer to a pointer). |
| `T[4]` | Array type with a fixed dimension. |
| `\|A, B\|` | Tuple of the listed types. `\|_\|` is the empty tuple. |
| `generic_ptr` | Pointer with no pointee. |
| `fn_ref` | Address of a function (`::name`). |
| `c_strz` | Alias of `byte*`: a zero-terminated string. |

`string` is not a built-in type: it comes from the standard library.

Types are compared **by name** in declarations, assignments and returns, so two names of the same size (`byte` and `int8`) are different types there; use `as` to convert. When you need a size that is known by the compiler (`sizeof`, pointer arithmetic, tuples that you destructure), prefer the fixed-size types (`int32`, `uint64`, ...) over `int`.

## Declarations

A declaration starts with a type. The value on the right must already have exactly that type, so literals that are not `int` need `as`. Use `let` to infer the type instead (see [Let](carla/keywords/let)).

```carla declarations.crl
int count = 10;
byte flag = 1 as byte;
uint64 big = 0 as uint64;
int later; -- declared without a value
```

Assigning to an existing variable is more relaxed: `flag = 2;` works because the literal adapts to `byte`.

## Operators

From the tightest to the loosest binding:

| Level | Operators |
|---|---|
| Postfix | `p.*` (read through a pointer), `p[i]`, `value.f()`, `value::f()` |
| Prefix | `-x`, `!x`, `&x` |
| Cast | `x as T` |
| Multiplicative | `*` `/` `%` |
| Additive | `+` `-` |
| Shift | `<<` `>>` |
| Bitwise | `&`, then `^`, then `\|` |
| Comparison | `==` `!=` `<` `<=` `>` `>=` (cannot be chained: use `a < b && b < c`) |
| Logical | `&&`, then `\|\|` |

Rules that matter:

- Both sides of an arithmetic or comparison operator must have the same integer type. There are no implicit conversions: use `as`.
- Conditions and the operands of `&&` / `||` must be `bool`. Write `x != 0`, not `x`.
- `as` converts integer to integer, pointer to pointer, and pointer to or from a 64-bit integer.
- `ptr + n` and `ptr - n` move by whole elements. The offset must be a 64-bit integer and the pointer must be typed (cast a `generic_ptr` first).
- `p.*` reads the value a pointer points to, `p[i]` is the same as `(p + i).*`, and `&x` takes the address of a variable.
- Compound assignment (`+=`, `-=`, `*=`, `/=`, `%=`, `&=`, `|=`, `^=`, `<<=`, `>>=`) and `++` / `--` work on variables, `p.*`, `p[i]` and `reg[...]` locations.

```carla pointers.crl
void bump = fn(int32* counter) {
    counter.* += 1;
}
```

## Calls

```carla calls.crl
int sum = fn(int a, int b) -> a + b;
int r = sum(1, 2);
```

- `f(a, b)` calls a function.
- `value.f()` calls an [extension function](carla/keywords/extend), passing the address of `value` as `self`. `value` must be a variable, `p.*` or `p[i]`.
- `value::f()` does the same but also accepts a temporary value (a literal or a call result) as the receiver.
- `fn callback(args)` calls a `fn_ref` variable. See [Fn](carla/keywords/fn).

## Reserved words

`as`, `break`, `const`, `constexpr`, `continue`, `defer`, `else`, `export`, `extend`, `extern`, `fn`, `for`, `if`, `let`, `mut`, `reg`, `reg_ok`, `return`, `syscall!`, `unfold`, `using` (also spelled `ns_using`), `var`, `while`. `const` is reserved but not usable yet.

## References
- [Keywords](carla/keywords/index)
- [Let](carla/keywords/let)
- [Extend](carla/keywords/extend)
- [Overview](carla/overview)

# C, ABI and FFI
### Carla talks to C directly: you call C functions with `extern`, and C calls yours with `export`. There is no wrapper layer between them, so what you write in the declaration is exactly what the other side sees.

## Calling C from Carla

Declare the C function with `extern` and call it like any other function. Parameter and return types must match the C declaration, so use the fixed-size types when the C side does: `int32` for `int`, `int64` for `long`, `byte*` or `c_strz` for `char*`, `generic_ptr` for `void*`.

```carla ffi_extern.crl
extern int32 puts = fn(c_strz text);
extern int32 abs = fn(int32 value);

int32 main = fn() {
    puts("Hello from C");
    abs(-5 as int32)
}
```

String literals are `c_strz`: static, zero-terminated data, ready to be passed to C. Link the library that holds the functions with `--libs` or in `target.eva` (`carla build -l shared:c`).

## Calling Carla from C

`export` makes a function visible to the linker under its own name:

```carla ffi_export.crl
export int32 add = fn(int32 a, int32 b) -> a + b;
```

```c
/* main.c */
extern int add(int a, int b);

int main(void) {
    return add(2, 3);
}
```

Build the Carla side as a `static-archive` or a `shared-object` (`carla build -o static-archive`) and link it with your C program.

## Names of extension functions

Functions declared in an `extend` block (which only accepts function declarations, so `export` is not written inside it) get a symbol of the form `__carla_abi_extension_<type>_<name>`, so two types can have functions with the same name. The `<type>` part is written like this: a pointer adds `_P` for each level (`byte*` becomes `byte_P`), an array adds `_A<size>` and a tuple becomes `T_<elements>_E` (`|int32, int32|` becomes `T_int32_int32_E`). The receiver (`self`) is always passed as the first argument, as a **pointer** to the value.

```carla ffi_extend.crl
extend c_strz {
    ulong length = fn(self) {
        let p := self.*;
        ulong n = 0 as ulong;
        while p[n] != 0 {
            n++;
        }
        n
    }
}
```

From C, that function is `__carla_abi_extension_c_strz_length`, and since `self` is a `c_strz*` it takes a pointer to a `char*`:

```c
extern unsigned long __carla_abi_extension_c_strz_length(char **self);
```

## Data layout

- Integers have the size in their name (`int16` is 2 bytes, `uint64` is 8 bytes). `int` and `uint` have the native size of the target.
- Pointers are 8 bytes.
- A tuple is laid out like a C struct: each element is aligned to its own size, in the order they are written, and the total size is rounded up to the largest alignment.
- `[]T` variadic parameters are passed as a tuple `|ulong, T*|`: the count and a pointer to the values.

## References
- [Extern](carla/keywords/extern)
- [Export](carla/keywords/export)
- [Extend](carla/keywords/extend)
- [Compiler features](carla/compiler-features)
