# Overview

The standard library is small on purpose and is plain Carla: you can open `~/.carla/libs` and read all of it.

| Module | Contents |
| --- | --- |
| `basic` | The essentials, currently `strings` |
| `strings` | `string`, `heap_string`, `trim`, conversions |
| `stdio` | `print`, `println`, `printf`, `sprintf`, buffered output |
| `memory` | `alloc`, `dump` |
| `errors` | The `error` type, `err()` and `what()` |
| `json`, `json_read` | Runtime half of `@json`; import only `json` |
| `floats` | Text of floating point numbers, used by `stdio` and `json` |
| `wide`, `wide_text` | Numbers of more than 64 bits; imported by themselves, when they are used |
| `sys` | [`read`, `write`](stdlib/sys) |
| `net/request`, `net/dns` | [TCP client and DNS lookup](stdlib/net) |
| `reflect` | Runtime half of `@setfield` and `@getfield` |
| `utils` | `bswap16`, `bswap32` |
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

| In the text | Prints |
| --- | --- |
| `%` | The next argument |
| `%:N` | Argument `N`, from 0 |
| `%:#` | The next argument, of any type, as Carla writes it |
| `%%` | A percent sign |

## Any value

`%:#` prints tuples and arrays too, so you don't write a function to look at your data. Each member has its line, with its name when it has an `id` note:

```carla
using Address = |string `id:"street"`, uint16 `id:"number"`|;
using Person = |int `id:"id"`, c_strz `id:"name"`, byte, Address `id:"address"`|;

-- in main
let p := .(Person { 7, "Lucas", 14, .(Address { "Main St"::to_string(), 12 }) });
io.printf("%:#\n", p);

let list := .[int; 3] { 1, 2, 3 };
io.printf("%:# %:#\n", &list, "text");
```

```output
Person {
    id: 7,
    name: "Lucas",
    14,
    address: Address {
        street: "Main St",
        number: 12
    }
}
{ 1, 2, 3 } "text"
```

An array goes as `&list`. A pointer to a tuple or an array prints what it points to, and any other pointer is its address, or `nil`. A program that doesn't use `%:#` doesn't carry the code that prints them.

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

`print`, `println` and `printf` take the buffer as their first argument. The second argument of `init` is whether it writes at the end of each call; without that, `.flush()` writes what is waiting, and `.deinit()` writes it and frees the memory.

## Read a line

`read_until(buffer, size, end)` reads the standard input until a byte, and gives how many it read:

```carla
-- in main
let line := .[byte; 128] {::};
let count := io.read_until(&line as byte*, 128 as ulong, "\n"[0] as byte);
io.printf("% bytes\n", count);
```

```output
0 bytes
```

# strings

`string` is a length and a pointer, so `len()` is free and cutting a piece copies nothing.

| Function | Gives |
| --- | --- |
| `"text"::to_string()` | A `string` over a `c_strz`, without a copy |
| `string.init(size, ptr)`, `string.init_heap(size, ptr)` | A `string` over memory that you have; a `heap_string`, which frees it with `deinit` |
| `.len()` | Length in bytes |
| `.as_cstr()` | The pointer, as `c_strz` |
| `.trim()`, `.trim_left()`, `.trim_right()` | Removes the spaces of the ends, in place |
| `.deinit()` | Frees a `heap_string` |
| `strcmp_z(a, b)` | 0 when two `c_strz` are equal |
| `c.is_space()` | Whether a `char` is a space |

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

`e.what()` is the text of the error, a `string`. In a function that returns a value or an error, `@uncert(T)` is the short form of `|T, error|`:

```carla
..@import("errors");

@uncert(int) halve = fn(int x) {
    if x % 2 != 0 { return 0, "odd number"::err(); }
    x / 2, nullptr
}

-- in main
if let v, e := halve(8); e == nullptr { io.printf("%\n", v); }
if let _, e := halve(7); e != nullptr { io.println(e.what()); }
```

```output
4
odd number
```

# sys {#sys}

The two calls that everything else is made of, with the same names on every system. Use them when you already have the descriptor and don't want a buffer.

```carla
..@import("sys");

-- in main
write(1, "to the terminal\n", 16);
let buffer := .[byte; 64] {::};
let count := read(0, &buffer as byte*, 64);      -- 0 is the standard input
io.printf("% bytes\n", count);
```

```output
to the terminal
0 bytes
```

`read(fd, buffer, size)` gives the number of bytes, 0 at the end and a negative number for an error. On a microcontroller, `write` goes to the serial port.

# net {#net}

A TCP client and a DNS lookup in about 200 lines that you can read. It is enough to talk to a server in your network without bringing a library.

```carla
const net := @import("net/request");

-- in main
let client := net.http_client.init();
defer client.deinit();

let local := 0x0100007F as uint32;                 -- 127.0.0.1, in the order of the network
if let code, _ := client.connect(local, 1 as uint16); code < 0 { io.println("no server there"); }
```

```output
no server there
```

| Function | Use |
| --- | --- |
| `http_client.init()` | Opens the socket |
| `.connect(host, port)` | The host is an address, or a name to look up (`c_strz` or `string`). Gives `\|int, error\|`, and the number is negative when nobody answers |
| `.send(text)` | Sends a `string`. Gives `\|int, error\|`. |
| `buffer.read_http(&client)` | Reads into a `.[byte; N]`. Gives `\|int, error\|`, with the number of bytes |
| `.deinit()` | Closes the socket |
| `resolve_ipv4(name)` of `net/dns` | The address of a name, or 0 |

## Footer
It is only for Linux on x86_64, and has no TLS. For a server, see [carla-http](https://github.com/devlucasfs/carla-http).
