# Introduction

Runa runs Lua inside your program with a C header of about 100 lines. Carla uses it to decide, at compile time, which code each target gets.

- **Your build rules are a script**, in the project, instead of flags inside the compiler.
- **Nothing to generate.** Native functions are plain C pointers: no bindings, no stubs and no dynamic FFI.
- **Explicit ownership.** A value that crosses the boundary is freed by you or owned by Runa, never both.
- **One small library**, written in Rust, with a C ABI for C, C++, Rust, Zig and Carla.

```lua file:main.lua
local board = { name = "devkit", baud = 115200 }

print("board: " .. board.name)
if board.baud == 115200 then
    print("fast serial")
end
```

```output
board: devkit
fast serial
```

It is a subset of Lua, not a replacement for it. Read [what doesn't work yet](runa/limitations) before you choose it.

## References
- Source code|https://github.com/devlucasfs/runa
- What Carla does with it|runa/constexpr

# In Carla: constexpr {#constexpr}

The condition of a `constexpr` is Lua, so a target can be described with `and`, `or` and names that you invented. The preprocessor of C only knows numbers.

```carla
c_strz platform = fn() {
    constexpr(runa: os == Linux and arch == x86_64) { return "Linux on a PC"; }
    constexpr(runa: os == Darwin) { return "a Mac"; }
    constexpr(runa: os == NO_OS) { return "a chip"; }
    "something else"
}

-- in main
io.println(platform());
```

```output
Linux on a PC
```

When the condition is false the block is removed before the compiler looks at it. It can use a system call or a register that this target doesn't have.

## References
- The names that you can use|carla/constexpr

# Your own definitions {#definitions}

`core/constexpr.lua` belongs to your project. Add a name there and it becomes a switch of your build, with no flag to remember.

```lua file:core/constexpr.lua | append
-- at the end of the file
local debug = 1
local board = "devkit"
local devkit = "devkit"
```

```carla file:src/main.crl
const io := @import("stdio");

@_start
int main = fn() {
    constexpr(runa: debug == 1) { io.println("debug build"); }
    constexpr(runa: board == devkit and os == Linux) { io.println("devkit on Linux"); }
    constexpr(runa: board == "factory") { io.println("factory"); }
    0
}
```

```output
debug build
devkit on Linux
```

The file starts with the targets that Carla knows: operating systems, architectures, ABIs and GPU families. A definition only affects the project that has it.

# The language {#language}

If you know Lua you know this. The parts below are the ones that the tests of this site run on each change.

```lua file:main.lua
local a, b = 6, 7
print(a * b)
print(2 + 3 * 4)
print(7 // 2)
print(10 % 4)
print("answer: " .. a * b)
```

```output
42
14
3
2
answer: 42
```

## Tables

With names or with positions, which start at 1:

```lua file:main.lua
local dev = { name = "Lucas", age = 17 }
dev.age = 18
print(dev.name .. " is " .. dev.age)

local colors = { "purple", "pink" }
print(colors[2])
```

```output
Lucas is 18
pink
```

## Conditions

Each side of `and` and `or` is a comparison. `not` works in front of one.

```lua file:main.lua
local n = 7
if n > 5 and n < 10 then print("in range") end
if n == 0 or n % 2 == 1 then print("odd") end
if not n == 2 then print("not two") end
```

```output
in range
odd
not two
```

## Loops and functions

A loop goes at the end of its file for now: see the [limitations](runa/limitations).

```lua file:main.lua
for i = 1, 6, 2 do print(i) end
```

```output
1
3
5
```

```lua file:main.lua
local n = 0
while n < 2 do
    print("turn " .. n)
    n = n + 1
end
```

```output
turn 0
turn 1
```

```lua file:main.lua
function area(w, h)
    return w * h
end
print(area(6, 7))
```

```output
42
```

# Embed it in C {#embedding}

Three calls: start, load, free. `print` isn't built in, because a runtime that lives inside your program shouldn't decide where your text goes.

```lua file:main.lua | save
print("Hello from Lua!")
```

```c file:host.c | libs:runa
#include <stdio.h>
#include "runa.h"

static void print(Runa *runa) {
    RunaValueFFI val = runa_peek_arg(runa, 0);         // first argument
    char *str = runa_value_to_string(runa, val);
    printf("print from C: %s\n", str);
    runa_optional(RUNA_FREE_STRING_BY_VALUE, runa_str_free, str, val);
    runa_value_free(val);
}

int main(void) {
    Runa *runa = runa_start();
    runa_push_function(runa, "print", (runa_callback)print, 1);   // 1 argument
    runa_loadfile(runa, "main.lua");
    runa_free(runa);
    return 0;
}
```

```output
print from C: Hello from Lua!
```

```shell
cc host.c -I include -L ~/.carla/bin -lruna -Wl,-rpath,$HOME/.carla/bin -o host
```

# Exchange values with C {#values}

Data goes in as a table and comes back as a tagged value, so a configuration script needs no parser of yours.

```c file:host.c | libs:runa
#include <stdio.h>
#include "runa.h"

static void double_it(Runa *runa) {
    RunaValueFFI n = runa_peek_arg(runa, 0);
    runa_push_result(runa, make_integer(as_integer(n) * 2));   // the return value
}

int main(void) {
    Runa *runa = runa_start();
    runa_push_function(runa, "double_it", (runa_callback)double_it, 1);

    runa_push_field(runa, "name", make_string("Lucas"));
    runa_push_field(runa, "age", make_integer(17));
    runa_push_table(runa, "dev", 2);                           // takes the last 2 fields

    RunaValueFFI age = runa_loadstring(runa, "return double_it(21)\n");
    printf("%zu\n", as_integer(age));

    RunaValueFFI name = runa_loadstring(runa, "return dev.name\n");
    printf("%s\n", as_string(name));
    runa_value_free(name);

    runa_free(runa);
    return 0;
}
```

```output
42
Lucas
```

`runa_loadstring` runs over the state that already exists and restores it afterwards: a snippet can read your tables and can't break them.

## Call a Lua function

The callback runs after the scope of the function is created. Push there what the function will see as its local names.

```lua file:main.lua | save
function double_width()
    local w = size.w
    return w * 2
end
```

```c file:host.c | libs:runa
#include <stdio.h>
#include "runa.h"

static void scope(Runa *runa) {
    runa_push_field(runa, "w", make_integer(6));
    runa_push_field(runa, "h", make_integer(7));
    runa_push_table(runa, "size", 2);
}

int main(void) {
    Runa *runa = runa_start();
    runa_loadfile(runa, "main.lua");
    RunaValueFFI r = runa_spawn_function(runa, "double_width", (runa_callback)scope);
    printf("%zu\n", as_integer(r));
    runa_free(runa);
    return 0;
}
```

```output
12
```

# C API {#api}

All of it fits in one table, and every function takes the `Runa *` that `runa_start` gave you.

| Function | Use |
| --- | --- |
| `runa_start()`, `runa_free(runa)` | Create and destroy a runtime |
| `runa_loadfile(runa, path)` | Run a file |
| `runa_loadstring(runa, text)` | Run a text over the current state; gives what it returned |
| `runa_push_function(runa, name, fn, argc)` | Expose a C function |
| `runa_peek_arg(runa, i)` | Argument `i` of the call, from 0 |
| `runa_push_result(runa, value)` | The return value of a C function |
| `runa_push_field(runa, key, value)` | A field for the next table |
| `runa_push_table(runa, name, n)` | A table with the last `n` fields |
| `runa_spawn_function(runa, name, scope)` | Call a Lua function from C |
| `runa_value_to_string(runa, value)`, `runa_str_free(str)` | Text of a value; free it |
| `runa_value_free(value)` | Free a value |

Values are made with `make_string`, `make_integer`, `make_float`, `make_boolean` and `make_nil`, and read with `as_string`, `as_integer`, `as_float` and `as_boolean`. The `tag` field says which one it is.

# Known limitations {#limitations}

Runa is young. These programs are valid Lua and fail in Runa today, so you can plan around them.

- **`else` and `elseif`** stop the program. Use one `if` for each case.
- **`true`, `false` and `nil`** aren't literals yet. Use `1` and `0`.
- **Loops inside functions**, and a `for` inside another, don't run.
- **What comes after a loop** runs too early, after the first turn. Put the loop at the end of the file, and don't use it to add numbers up.
- **Two fields in the same operation**, as in `size.w * size.h`, stop the program. Copy one to a `local` first.
- **A parenthesis can't start an expression**: write `3 * (1 + 2)`, not `(1 + 2) * 3`. A negative number can't start one either.
- **Tables inside tables** can't be printed or read with two dots.
- **Global variables** don't exist: declare with `local`.
- **The standard library of Lua** isn't included. Expose what you need from C.
