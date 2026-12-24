# Overview

The standard library is small on purpose and is plain Carla: you can open `~/.carla/libs` and read all of it.

| Module | Contents |
| --- | --- |
| `basic` | The essentials, currently `strings` |
| `strings` | `string`, `heap_string`, `trim`, conversions |
| `stdio` | `print`, `println`, `printf`, `sprintf`, buffered output |
| `memory` | `alloc`, `dump` |
| `errors` | The `error` type, `err()` and `what()` |
| `json` | Runtime half of `@json` |
| `floats` | Text of floating point numbers, used by `stdio` and `json` |
| `wide`, `wide_text` | Numbers of more than 64 bits; imported by themselves, when they are used |
| `sys` | `read`, `write` |
| `net/request`, `net/dns` | TCP client and DNS lookup |
| `entry` | The entry point behind `@_start` |

```carla
..@import("strings");

-- in main
let name := "  Carla  "::to_string();
name.trim();
io.println(name);
io.printf("% letters\n", name.len());
```

```output
Carla
5 letters
```

## References
- How imports work|carla/imports

# stdio

`printf` knows the type of each argument, so there is no `%d` or `%s` to get wrong: `%` is enough for all of them.

```carla
-- in main
io.printf("% is % years old, %\n", "Ana", 30, true);
io.printf("%:1 before %:0\n", "second", "first");
io.printf("100%%\n");
```

```output
Ana is 30 years old, 1
first before second
100%
```

`%` takes the next argument, `%:N` takes argument `N` (from 0) and `%%` prints a percent sign.

## Text in memory

`sprintf` gives a `heap_string`, which is yours to free:

```carla
-- in main
let line := io.sprintf("%-%", "stm32", 405);
defer line.deinit();
io.println(line);
```

```output
stm32-405
```

## Buffered output

Each `print` is a system call. A buffer gathers thousands of them in one, which is what you want inside a hot loop:

```carla
-- in main
let out := io.out_buff.init(4096 as ulong, false);
defer out.deinit();
for let i : 0..5 { io.print(out, i); io.print(out, " "); }
io.println(out, "");
```

```output
0 1 2 3 4
```

# strings

`string` is a length and a pointer, so `len()` is free and cutting a piece copies nothing.

`print` and `println` write a `string`. In `printf` only `c_strz` and `heap_string` work for now.

| Function | Gives |
| --- | --- |
| `"text"::to_string()` | A `string` over a `c_strz`, without a copy |
| `.len()` | Length in bytes |
| `.as_cstr()` | The pointer, as `c_strz` |
| `.trim()`, `.trim_left()`, `.trim_right()` | Removes the spaces of the ends, in place |
| `.deinit()` | Frees a `heap_string` |
| `strcmp_z(a, b)` | 0 when two `c_strz` are equal |

```carla
-- in main
let s := "metal  "::to_string();
s.trim_right();
io.println(s);
io.printf("%\n", s.len());
if strcmp_z("a", "a") == 0 : io.println("equal");
```

```output
metal
5
equal
```

# memory

Two functions, one per direction, and you see both in the code. There is no allocator running behind your program.

```carla
..@import("memory");

-- in main
let bytes := alloc(16 as ulong);
defer dump(bytes);
bytes[0] = 65 as byte;
bytes[1] = 66 as byte;
io.println(bytes as c_strz);
```

```output
AB
```

The memory comes zeroed. What is behind `alloc` depends on the target: `mmap` on Linux, `VirtualAlloc` on Windows, the free RAM of an STM32, the heap of ESP-IDF on an ESP32.

# errors

An error is a value that you return beside the result. The caller sees it in the type, and there are no exceptions to unwind.

```carla
..@import("errors");

|int, error| divide = fn(int a, int b) {
    if b == 0 { return 0, "division by zero"::err(); }
    a / b, nullptr
}

-- in main
if let r, e := divide(10, 2); e == nullptr { io.printf("%\n", r); }
if let r, e := divide(1, 0); e != nullptr { io.println(e.what()); }
```

```output
5
division by zero
```
