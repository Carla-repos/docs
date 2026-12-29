# Overview

The standard library is plain Carla: you can open `~/.carla/libs` and read all of it. Almost everything works on Linux, Windows, macOS and Android, without the C library, and the start of each file lists its functions.

| Text and numbers | Contents |
| --- | --- |
| [stdio](stdlib/stdio) | `print`, `println`, `printf`, `sprintf`, buffered output |
| [strings](stdlib/strings) | `string`, `heap_string`, `trim`, conversions |
| [text](stdlib/text) | Search, cut, split and replace, in every kind of text |
| [regex](stdlib/regex) | Regular expressions in linear time |
| [numbers](stdlib/numbers) | The methods of the integers, and the order of the floats |
| [math](stdlib/math) | Floats, equations, geometry, statistics, polynomials, matrices |
| [random](stdlib/time-and-random) | Random numbers |

| Data and memory | Contents |
| --- | --- |
| [containers](stdlib/containers) | Vectors and maps |
| [algo](stdlib/algo) | Sort and search |
| [memory](stdlib/memory), [mem](stdlib/mem) | `alloc`, `dump`; copy, fill, compare |
| [arena, nashj](stdlib/allocators) | Faster memory for many small things |
| [concepts](stdlib/concepts) | `Ordered`, `Summed`, `Hashed`, `Text`, `Writer`... |
| [errors](stdlib/errors) | The `error` type, `err()` and `what()` |
| `json` | Runtime half of [@json](carla/json) |

| System | Contents |
| --- | --- |
| [threads](stdlib/threads) | Threads, locks, channels, workers |
| [parallel, parallel_math](stdlib/parallel) | Sort, search and multiply matrices in all the cores |
| [files](stdlib/files) | Files and folders, with a buffer |
| [clock](stdlib/time-and-random) | Time and sleep |
| [sys](stdlib/sys) | `read`, `write` |
| [net/request, net/dns](stdlib/net) | TCP client and DNS lookup |
| [hal](stdlib/hal), [embedded](stdlib/embedded) | Pins and buses of the boards, and drivers for any of them |

`basic` brings `strings`, and `utils` has `bswap16` and `bswap32`. The others (`floats`, `json_read`, `wide`, `wide_text`, `reflect`, `panic`, `entry`) are parts of the language that come by themselves.

```carla
..@import("strings");

-- in main
let name := "  Carla  "::to_string();
_ = name.trim();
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
let p := Person { 7, "Lucas", 17, Address { "Main St"::to_string(), 12 } };
io.printf("%:#\n", p);

let list := .[int; 3] { 1, 2, 3 };
io.printf("%:# %:#\n", &list, "text");
```

```output
Person {
    id: 7,
    name: "Lucas",
    17,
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
_ = s.trim_right();
io.println(s);
io.printf("%\n", s.len());
if strcmp_z("a", "a") == 0 : io.println("equal");
```

```output
metal
5
equal
```

# text {#text}

`string`, `heap_string` and `c_strz` have the same methods, so you never convert a text only to search in it. Where a method receives another text, it can be of any of the three, or a single byte.

```carla
..@import("text");

-- in main
let line := "  name = Carla ";
io.printf("[%] [%]\n", line.before("=")::trimmed(), line.after("=")::trimmed());

let path := "src/compiler/main.crl";
io.println(path.after("/"));
io.printf("% %\n", path.ends_with(".crl"), path.index_of("main"));

let parts := path.split("/");
let part := ""::view();
while parts.next(&part) { io.printf("[%] ", part); }
io.println("");

let loud := path.replaced("/", " > ");
defer loud.deinit();
io.println(loud);
```

```output
[name] [Carla]
compiler/main.crl
1 13
[src] [compiler] [main.crl] 
src > compiler > main.crl
```

| Kind | Methods |
| --- | --- |
| Look | `is_empty`, `at`, `first`, `last`, `equals`, `equals_ignore_case`, `compare`, `hash`, `index_of`, `last_index_of`, `contains`, `count_of`, `starts_with`, `ends_with`, `is_ascii`, `is_utf8`, `letters`, `is_integer` |
| Cut | `view`, `substring`, `take`, `skip`, `take_last`, `skip_last`, `trimmed`, `trimmed_start`, `trimmed_end`, `before`, `after`, `without_prefix`, `without_suffix`, `split`, `lines`, `words` |
| Make | `copy`, `plus`, `upper`, `lower`, `reversed`, `repeated`, `replaced`, `pad_start`, `pad_end` |
| Read | `to_int`, `to_uint`, `to_bool`, which give `\|value, ok\|` |

The ones that **cut** give a `string` that looks at the same bytes: they cost nothing and live as long as the text. The ones that **make** give a `heap_string`, which is yours to `deinit`.

## Build a text

`text_buf` grows as you write in it:

```carla
..@import("text");

-- in main
let out := text_buf.init();
defer out.deinit();
let i := 1;
while i <= 3 {
    out.push("item ");
    out.push(i);
    out.push(", ");
    i++;
}
io.println(out.view()::without_suffix(", "));
```

```output
item 1, item 2, item 3
```

# regex {#regex}

Regular expressions that no pattern and no text can make slow: the time grows with the size of the text, and nothing else.

```carla
..@import("regex");

-- in main
let date := regex.init("(\\d+)-(\\d+)");
defer date.deinit();

if let found, ok := date.find("due 12-25, or 12-31"); ok {
    io.printf("% has day %\n", found, date.group(2));
}
io.printf("%\n", date.count_of("due 12-25, or 12-31"));

let turned := date.replaced("due 12-25", "$2/$1");
defer turned.deinit();
io.println(turned);
```

```output
12-25 has day 25
2
due 25/12
```

| Method | Gives |
| --- | --- |
| `regex.init(pattern)`, `.ok()` | The expression, and whether the pattern is right |
| `.matches(text)`, `.matches_all(text)` | Whether it is somewhere in the text, or is the whole of it |
| `.find(text)` | `\|string, bool\|` with the first one |
| `.group(n)`, `.has_group(n)` | The piece of the last match in the parentheses `n` |
| `.find_all(text)` | A walk by all of them: `while it.next(&found) { ... }` |
| `.count_of(text)` | How many there are |
| `.replaced(text, with)` | A `heap_string`, where `$1` is the first group |

| In the pattern | Means |
| --- | --- |
| `a.c`, `[a-z_]`, `[^...]` | Any character, one of these, none of these |
| `a\|b`, `(a)`, `(?:a)` | One or the other, a group, a group that isn't kept |
| `\d` `\w` `\s`, `\D` `\W` `\S` | Digit, word, space, and the opposites |
| `a*` `a+` `a?` `a{2,5}` | How many. With a `?` after it, as few as possible |
| `^` `$` `\b` `\B` | Start, end, edge of a word or not |
| `(?i)`, `(?m)` | At the start: ignore the case, `^` and `$` in each line |

## Footer
The text is UTF-8, so `.` takes a whole letter. There are no references to a group inside the pattern. Don't use the same `regex` in two threads.

# numbers {#numbers}

The integers of every size have the same methods, signed or not. The floats have `equals`, `compare`, `zero` and `plus` here, and the rest in [math](stdlib/math).

```carla
..@import("numbers");

-- in main
let n := 48;
io.printf("% % %\n", n.gcd(36), n.pow(2), n.clamp(0, 10));
io.printf("% % %\n", n.count_ones(), n.is_even(), n.sqrt());

let small := 250 as uint8;
if let _, ok := small.add_checked(10 as uint8); !ok { io.println("doesn't fit"); }
io.printf("%\n", small.add_capped(10 as uint8));

let bits := small.to_binary();                   -- all the digits of the type
defer bits.deinit();
io.println(bits);
```

```output
12 2304 10
2 1 6
doesn't fit
255
11111010
```

| Kind | Methods |
| --- | --- |
| Order | `min`, `max`, `clamp`, `compare`, `equals`, `abs_diff`, `lowest`, `highest` |
| Arithmetic | `plus`, `zero`, `pow`, `gcd`, `lcm`, `sqrt`, `log2`, `log10`, `div_ceil`, `is_even`, `is_odd` |
| Bits | `count_ones`, `leading_zeros`, `trailing_zeros`, `rotate_left`, `rotate_right`, `swap_bytes`, `reverse_bits`, `bit`, `set_bit`, `clear_bit`, `flip_bit`, `size_bits` |
| Overflow | `add_checked`, `sub_checked`, `mul_checked` give `\|value, ok\|`; `add_capped`, `sub_capped` stop at the limit |
| Text | `to_hex`, `to_binary`, `to_base`, `digits` |
| With a sign | `abs`, `sign`, `is_negative`, `unsigned_abs` |
| Without a sign | `is_power_of_two`, `next_power_of_two` |
| `char`, `byte`, `uint8` | `is_digit`, `is_letter`, `upper` and others |

# math {#math}

The mathematics of the floats in plain Carla, without the C library: the same digits in every system.

```carla
..@import("math");

-- in main
let x := 2.0;
io.printf("% %\n", x.sqrt(), x.pow(10.0));
io.printf("% %\n", square(81.0, 4), thales(2.0, 3.0, 8.0));

if let a, b, count := bhaskara(1.0, -5.0, 6.0); count == 2 { io.printf("% %\n", a, b); }
io.printf("% %\n", hypotenuse(3.0, 4.0), combinations(5, 2));
```

```output
1.4142135623730951 1024.0
3.0 12.0
2.0 3.0
5.0 10
```

| Kind | What there is |
| --- | --- |
| Methods of a float | `abs`, `sign`, `floor`, `ceil`, `round`, `trunc`, `fract`, `min`, `max`, `clamp`, `lerp`, `is_nan`, `is_infinite`, `sqrt`, `cbrt`, `root(n)`, `hypot`, `exp`, `exp2`, `ln`, `log2`, `log10`, `pow`, `powi`, `sin`, `cos`, `tan`, `asin`, `acos`, `atan`, `atan2`, `sinh`, `cosh`, `tanh`, `to_degrees`, `to_radians` |
| Of a text | `to_float`, which gives `\|value, ok\|` |
| Roots | `square(x, n)`, the root of any degree |
| Equations | `linear`, `bhaskara`, `bhaskara_complex`, `cubic`, `zero_of` |
| Geometry | `thales`, `hypotenuse`, `leg`, `heron`, `law_of_cosines`, `law_of_sines`, `angle_between`, `distance`, `slope` |
| Counting | `factorial`, `arrangements`, `combinations`, `fibonacci`, `is_prime`, `ap_term`, `ap_sum`, `gp_term`, `gp_sum` |
| Statistics | `sum`, `mean`, `variance`, `deviation`, of a `float64*` and a count |
| Functions | `derivative_at`, `integral_of` |

`thales(a, b, c)` is the `d` of `a / b = c / d`, the rule of three.

## Polynomials

`poly` receives the numbers with the highest power first. The division gives the quotient, the remainder, and whether it was possible:

```carla
..@import("math");

-- in main
let a := .[float64; 3] { 1.0, 1.0, -6.0 };          -- x² + x - 6
let b := .[float64; 2] { 1.0, -2.0 };               -- x - 2
let p := poly.init(&a as float64*, 3 as ulong);
let q := poly.init(&b as float64*, 2 as ulong);

if let whole, rest, ok := div_pol(p, q); ok {
    io.printf("% %\n", whole.value(10.0), rest.value(10.0));     -- x + 3, and nothing left
    whole.deinit();
    rest.deinit();
}
io.printf("%\n", p.value(2.0));
p.deinit();
q.deinit();
```

```output
13.0 0.0
0.0
```

It has `add`, `sub`, `mul`, `div`, `value`, `derivative`, `integral`, `scaled`, `power` and `roots`.

## Matrices

```carla
..@import("math");

-- in main
let items := .[float64; 4] { 2.0, 1.0, 1.0, 3.0 };
let m := matrix.init(&items as float64*, 2 as ulong, 2 as ulong);
defer m.deinit();
io.printf("%\n", m.det());

let twice := m.mul(m);
defer twice.deinit();
io.printf("% %\n", twice.at(0 as ulong, 0 as ulong), twice.at(1 as ulong, 1 as ulong));
```

```output
5.0
5.0 10.0
```

It has `identity`, `add`, `sub`, `mul`, `scaled`, `transposed`, `det`, `inverse` and `solve`. For big ones, [par_mul](stdlib/parallel) uses all the cores.

## Footer
The errors are of the last digit or two. The angles are in radians, and past a million turns `sin` and the others lose digits.

# containers {#containers}

Vectors and maps of any type. Each one is a macro that makes the type with its methods, so write it outside the functions.

```carla
..@import("containers");
..@import("text");

VEC(Ints, int)
MAP(Ages, string, int)

-- in main
let v := Ints.init();
defer v.deinit();
v.push(5);
v.push(7);
v.insert(0 as ulong, 3);
io.printf("% items, the last is %\n", v.size(), v.pop());

let ages := Ages.init();
defer ages.deinit();
ages.set("ana"::view(), 30);
ages.set("lucas"::view(), 17);
if let age, ok := ages.get("ana"::view()); ok { io.printf("ana is %\n", age); }
io.printf("%\n", ages.has("bia"::view()));

let i := 0 as ulong;
let total := 0;
while ages.next(&i) { total += ages.value(i); i++; }
io.printf("%\n", total);
```

```output
3 items, the last is 7
ana is 30
0
47
```

| Type | Methods |
| --- | --- |
| `VEC(Name, T)` | `init`, `deinit`, `size`, `is_empty`, `items`, `clear`, `reserve`, `push`, `push_all`, `pop`, `at`, `set`, `insert`, `remove`, `swap_remove` |
| `MAP(Name, K, V)` | `init`, `deinit`, `size`, `clear`, `has`, `get`, `set`, `slot`, `remove`, `next`, `key`, `value` |

`get` gives `\|value, ok\|`. `swap_remove` puts the last item in the hole, so it doesn't move the others.

## Footer
The key of a map needs `hash` and `equals`. The numbers and the texts have them, from `numbers` and `text`; for a type of yours, [extend it](carla/extend). The texts inside a map aren't copied: they have to live as long as it.

# algo {#algo}

Sort and search in any list: a pointer to the first item, and how many there are.

```carla
..@import("algo");

-- in main
let list := .[int; 6] { 5, 2, 9, 2, 7, 1 };
let first := &list as int*;
let count := 6 as ulong;

sort(first, count);
io.printf("% % %\n", list[0], list[1], list[5]);
if let place, ok := search(first, count, 7); ok { io.printf("7 is in %\n", place); }
io.printf("% % %\n", sum_of(first, count), max_of(first, count), count_items(first, count, 2));
```

```output
1 2 9
7 is in 4
26 9 2
```

| The type needs | Functions |
| --- | --- |
| `Ordered`: `compare` and `equals` | `sort`, `sort_items`, `is_sorted`, `search`, `search_items`, `min_of`, `max_of` |
| `Equal`: `equals` | `place_of`, `has_item`, `count_items` |
| `Summed`: `zero` and `plus` | `sum_of` |
| Nothing | `reverse_items` |

The numbers have all of them, and the texts, with [text](stdlib/text), all but `Summed`. `search` needs a sorted list. `sort_items` keeps the order of the items that are equal, and `sort` doesn't, but uses no other memory. `place_of` gives the count when the item isn't there.

## A type of yours

Give it the [concept](stdlib/concepts), and the same functions work:

```carla
..@import("algo");

using Person = |int, c_strz|;
extend Ordered for Person {
    bool equals = fn(self, Person other) { let o := &other; self->0.* == o->0.* }
    int compare = fn(self, Person other) { let o := &other; self->0.* - o->0.* }
}
extend Person { c_strz name = fn(self) { self->1.* } }
Person person = fn(int age, c_strz name) { return age, name; }

-- in main
let people := alloc(3 * @sizeof(Person)) as Person*;
people[0] = person(31, "Ana"); people[1] = person(17, "Lucas"); people[2] = person(25, "Bia");

sort_items(people, 3 as ulong);
io.printf("% % %\n", people[0].name(), people[1].name(), people[2].name());
```

```output
Lucas Bia Ana
```

## References
- The same with all the cores|stdlib/parallel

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

# mem {#mem}

Copy, fill, compare and search blocks of bytes, 64 at a time where the processor can.

```carla
..@import("mem");

-- in main
let a := .[int; 4] { 1, 2, 3, 4 };
let b := .[int; 4] { 0, 0, 0, 0 };
memcpy(&b, &a, 32 as ulong);
io.printf("% %\n", b[3], memeq(&a, &b, 32 as ulong));

let name := .[byte; 16] {::};
let size := memcpy(&name, "Carla");          -- a text knows its size
io.printf("% %\n", &name as c_strz, size);
```

```output
4 1
Carla 5
```

| Function | Does |
| --- | --- |
| `memcpy`, `memmove` | Copy; `memmove` when the two places overlap |
| `memset`, `memzero` | Fill; the value is an `int`, a `byte`, a `char` or a `uint8` |
| `memcmp`, `memeq` | Compare: which goes first, or only if they are equal |
| `memchr`, `mem_find` | Look for a byte, or for a piece |
| `strlen` | The size of any text |
| `copy_items`, `move_items`, `fill_items`, `swap` | The same, counting items in place of bytes |

# Allocators {#allocators}

`alloc` asks the system for memory each time. A program that makes thousands of small things is much faster with one of these, and has less to free.

```carla
..@import("arena");

-- in main
let a := arena.init();                    -- things that end together
defer a.deinit();
let p := a.take(100 as ulong) as int*;
p[0] = 7;
io.printf("%\n", p[0]);
a.reset();                                -- all of them are gone, the memory stays

let nodes := pool.init(48 as ulong);      -- things of one size, that come and go
defer nodes.deinit();
let n := nodes.take();
nodes.give(n);
```

```output
7
```

| Type | For | Methods |
| --- | --- | --- |
| `arena` | Many things that end at the same time | `init`, `take`, `reset`, `deinit` |
| `pool` | Many things of one size | `init(size)`, `take`, `give`, `deinit` |
| `nashj` | Sizes of every kind in one region with a limit | Below |

## nashj

*Nashj* (weaving) gives handles in place of addresses. That lets it move the blocks to close the gaps between them, and tell you when a handle was already freed. It has no header before each block.

```carla
..@import("nashj");

-- in main
let n := nashj.start(4096 as ulong);      -- how many bytes it can hold
let a := n.alloc(1000 as ulong);
let b := n.alloc(1000 as ulong);
let text := b.*.raw();
text[0] = 65 as byte;

n.dump(a);
io.printf("%\n", a.*.is_freed());
_ = n.coalesce();                         -- closes the gap: `b` moves
let now := b.*.raw();                     -- so ask for the address again
io.printf("%\n", now[0]);
n.destroy();
```

```output
1
65
```

`room` is what is still free at the end of the region, `capacity` its size, and `reset` frees everything at once.

## Footer
None of them can be used from two threads at the same time without a `mutex`.

# concepts {#concepts}

The questions that the libraries ask about a type, ready for your functions. A type of yours answers yes as soon as it has the methods.

```carla
..@import("concepts");
..@import("numbers");

T biggest = fn<T: Ordered>(T a, b) { if a.compare(b) > 0 { return a; } b }

T total = fn<T: Summed>(T* list, int count) {
    let sum := T.zero();
    let i := 0;
    while i < count { sum = sum.plus(list[i]); i++; }
    sum
}

-- in main
io.printf("% %\n", biggest(3, 8), biggest(2.5, 1.5));
let list := .[float64; 3] { 1.5, 2.0, 4.0 };
io.printf("%\n", total(&list as float64*, 3));
```

```output
8 2.5
7.5
```

| Concept | Asks for |
| --- | --- |
| `Equal` | `equals` |
| `Ordered` | `equals` and `compare`, which gives less than 0, 0 or more than 0 |
| `Hashed` | `equals` and `hash` |
| `Summed` | `zero` and `plus` |
| `Any`, `Bytes` | Nothing; `data` and `size`. They are in [mem](stdlib/mem) |
| `Bounded` | `lowest`, `highest` |
| `Number`, `Signed`, `Integer`, `Unsigned` | The methods of [numbers](stdlib/numbers) |
| `Text`, `Printable` | `data` and `size`; `to_string` |
| `Reader`, `Writer` | `read`; `write` |

`numbers` gives them to the integers, and `Equal`, `Ordered` and `Summed` to the floats, which have the others in `math`. `text` gives them to the texts. For a type of yours, `extend Ordered for Point { }` checks that nothing is missing: see [concepts](carla/concepts).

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


# threads {#threads}

Do more than one thing at a time, on Linux, Windows, macOS, Android and the ESP32, with the same code.

```carla
..@import("threads");

using Job = |int*, int|;                      -- the items, and the sum

void part = fn(Job* j, int from, int to) {
    let v := j->0.*;
    let sum := 0;
    let i := from;
    while i < to { sum += v[i]; i++; }
    _ = atomic! add(j->1, sum);                -- all of them change this one
}
Job job_of = fn(int* items) { return items, 0; }

void hello = fn(c_strz who) { io.printf("from %\n", who); }

-- in main
let items := alloc(80000 as ulong) as int*;
let i := 0;
while i < 10000 { items[i] = i; i++; }

let job := job_of(items);
let all := &job;
parallel(10000, ::part, all);                 -- pieces of 0..10000, in all the cores
io.printf("%\n", all->1.*);

let t := thread.start(::hello, "a thread");   -- or one thread, with any pointer
t.join();
```

```output
49995000
from a thread
```

| Type | For |
| --- | --- |
| `thread` | `start(::f, pointer)`, `ok`, `join` to wait for its end, `detach` to forget it |
| `parallel(count, ::f, pointer)` | Calls `f(pointer, from, to)` in every core until all of `0..count` is done |
| `parallel_of(count, ::f<T>, @vtable(T), pointer)` | The same, for an `f` with a [concept](carla/generics) |
| `workers` | Threads that stay and take jobs: `init(n)`, `run(::f, pointer)`, `wait`, `deinit` |
| `mutex` | One at a time: `lock`, `try_lock`, `unlock` |
| `rwlock` | Many read or one writes: `read`, `done_reading`, `write`, `done_writing` |
| `semaphore` | At most `n` inside: `init(n)`, `take`, `try_take`, `give` |
| `signal` | Sleep until something changes: `wait(&mutex)`, `wait_ms`, `one`, `all` |
| `countdown` | Wait for many things: `add(n)`, `done`, `wait` |
| `once` | `run(::f)` calls it only the first time |
| `CHANNEL(Name, T)` | A line of items between threads: `init(room)`, `send`, `receive`, `try_receive`, `size`, `close`, `deinit` |
| `cores()`, `thread_id()`, `thread_yield()` | How many cores, which thread this is, let another one work |

## Share without a race

What two threads use, when one of them changes it, goes in an [atomic!](carla/atomics) or behind a `mutex`:

```carla
..@import("threads");

using Account = |mutex, int, int|;
Account new_account = fn() { return mutex.init(), 0, 0; }

void deposits = fn(Account* a) {
    let door := a->0;
    let i := 0;
    while i < 1000 {
        door.*.lock();
        a->1.* += 10;                          -- the two change together
        a->2.* += 1;
        door.*.unlock();
        i++;
    }
}

-- in main
let account := new_account();
let p := &account;
let a := thread.start(::deposits, p);
let b := thread.start(::deposits, p);
a.join();
b.join();
io.printf("% in % deposits\n", p->1.*, p->2.*);
```

```output
20000 in 2000 deposits
```

## Send values

A channel is often easier than a lock: one side makes, the other uses. `receive` waits, and its `ok` is false when the channel is closed and empty.

```carla
..@import("threads");

CHANNEL(Numbers, int)

void makes = fn(Numbers* c) {
    let i := 1;
    while i <= 100 { _ = c.*.send(i); i++; }
    c.*.close();
}

-- in main
let line := Numbers.init(8 as uint);           -- room for 8: then who sends waits
let t := thread.start(::makes, &line);
let sum := 0;
let going := true;
while going {
    if let n, ok := line.receive(); ok { sum += n; } else { going = false; }
}
t.join();
line.deinit();
io.printf("%\n", sum);
```

```output
5050
```

## Footer
Don't copy or move a lock while a thread uses it: give its address. What a thread receives has to live until the thread ends. When `main` returns, all of them end. The Arduino Uno and the STM32 have no threads, only `atomic!`.

## References
- Atomics and the order of the memory|carla/atomics
- Sort and search with all the cores|stdlib/parallel

# parallel {#parallel}

What [algo](stdlib/algo) does, in all the cores. The answers are the same as with one thread, also in the sums of floats, which don't change with the number of cores.

```carla
..@import("parallel");
..@import("random");

-- in main
let count := 200000 as ulong;
let list := alloc(count * 8) as int*;
let dice := random.init(7 as uint64);
let i := 0 as ulong;
while i < count { list[i] = dice.between(0, 1000000); i++; }

par_sort(list, count);
io.printf("%\n", is_sorted(list, count));
```

```output
1
```

| Function | With one thread | Measured gain |
| --- | --- | --- |
| `par_sort` | `sort` | 4x with 4 million numbers |
| `par_sort_items` | `sort_items` | 4x with 2 million pairs |
| `par_min_of`, `par_max_of` | `min_of`, `max_of` | 3.5x with 32 MB |
| `par_sum_of` | `sum_of` | 4.5x with 32 MB |
| `par_count_items`, `par_place_of` | `count_items`, `place_of` | 3x with 32 MB |
| `par_mul(a, b)` of `parallel_math` | `a.mul(b)` | 5x with matrices of 800 x 800 |

Measured on a Ryzen 5 4600G, with 6 cores and 12 threads. The ones that only read the list once end up as fast as the memory, and more cores don't change that. The concepts that each one asks for are the same as in [algo](stdlib/algo).

Starting the threads takes about a quarter of a millisecond, so small lists go to the version with one thread by themselves: less than 40 thousand items in the sorts, and 12 MB in the others.

## Footer
The sorts use memory for another list like the one that they receive. For anything else, there is `parallel` in [threads](stdlib/threads).

# files {#files}

Read, write and move files and folders, with the same calls on every system.

```carla
..@import("files");
..@import("text");

-- in main
if !write_file("notes.txt", "one\ntwo\nthree\n") { io.println("can't write"); }

if let all, ok := read_file("notes.txt"); ok {
    io.printf("% bytes\n", all.size());
    all.deinit();
}

let f := file.open("notes.txt", .read);
if f.ok() {
    let r := reader.init(f);
    let line := ""::view();
    while r.read_line(&line) { io.println(line); }
    r.deinit();
    f.close();
}
io.printf("% %\n", remove_file("notes.txt"), file_exists("notes.txt"));
```

```output
14 bytes
one
two
three
1 0
```

| Kind | What there is |
| --- | --- |
| Whole files | `read_file(name)` gives `\|heap_string, bool\|`; `write_file(name, text)` |
| Names | `file_exists`, `remove_file`, `rename_file(from, to)`, `make_folder`, `remove_folder` |
| `file` | `open(name, mode)`, `ok`, `read`, `write`, `seek`, `seek_end`, `position`, `size`, `read_rest`, `close` |
| Modes | An [enum](carla/enum), `file_mode`: `.read`, `.write` (from zero), `.append`, `.update`. The names `FILE_READ`, `FILE_WRITE`... still work |
| `reader` | `init(file)`, `read_line`, `read_byte`, `read`, `deinit` |
| `writer` | `init(file)`, `write`, `write_line`, `write_byte`, `flush`, `deinit` |

`reader` and `writer` keep a piece of the file in memory, so many small reads don't become many system calls. `file.stdin()` and `file.stdout()` work with them too.

# Time and random {#time-and-random}

Measure, wait and roll dice.

```carla
..@import("clock");
..@import("random");

-- in main
let start := clock.now();
sleep_ms(20);
io.printf("%\n", start.elapsed_ms() >= 20);

let dice := random.init(42 as uint64);          -- the same seed, the same numbers
let roll := dice.between(1, 6);
io.printf("%\n", roll >= 1 && roll <= 6);
```

```output
1
1
```

| `clock` | Gives |
| --- | --- |
| `clock.now()` | A start, with `elapsed_ns`, `elapsed_us`, `elapsed_ms` and `lap` |
| `sleep_ms(ms)`, `sleep_ns(ns)` | Wait without using the processor |
| `unix_seconds()`, `unix_ns()` | The time since 1970 |

| `random` | Gives |
| --- | --- |
| `random.init(seed)` | The dice |
| `.next()`, `.below(n)`, `.between(a, b)`, `.coin()` | 64 bits, 0 to `n` - 1, `a` to `b`, true or false |
| `shuffle(&dice, list, count)` | Mixes a list |

## Footer
`random` is fast and repeats itself on purpose: don't use it for passwords or keys.

# hal {#hal}

One way to use the pins and buses of the Arduino Uno, the ESP32 and the STM32F103 ("blue pill"). The same program builds for the three.

```carla file:src/main.crl | target:avr_atmega328p board:arduino
..@import("hal");

@_start
int main = fn() {
    hal_start();                               -- first of all: the clock and the time
    let led := gpio.init(LED);
    led.output();
    let serial := uart.init(115200 as uint32);

    while true {
        led.toggle();
        serial.print("time ");
        serial.println(millis());
        delay_ms(500 as uint32);
    }
    0
}
```

| Type | Methods |
| --- | --- |
| `gpio` | `init(pin)`, `output`, `input`, `input_pullup`, `high`, `low`, `write`, `toggle`, `read`, `pulse(us)`, `start_pwm`, `pwm(0..255)`, `start_analog`, `analog` |
| `uart` | `init(baud)`, `print`, `println`, `put`, `write`, `flush`, `ready`, `get`, `read_line` |
| `spi` | `init(select, hz)`, `begin`, `end`, `swap`, `write`, `exchange` |
| `i2c` | `init(sda, scl, khz)`, `found`, `write`, `read`, `set`, `get`, with addresses of 7 bits |
| `ticker` | `init(ms)`, `due`: something every so many ms, without stopping the rest |
| `button` | `init(pin)`, `pressed`: to the ground, without the bounces |
| Time | `millis`, `micros`, `delay_ms`, `delay_us` |

`LED`, `SDA` and `SCL` are the ones of each board, and `ANALOG_MAX` is the biggest value of `analog`. A pin that you know when you write the program is faster by its name, as in `pins.d13.high()`: `d0` to `d13` and `a0` to `a5` on the Uno, `io2` on the ESP32, `pc13` on the STM32. It is one instruction.

```shell
carla build -t avr_atmega328p -M arduino
carla build -t xtensa_lx7 -M esp32
carla build -t llvm --larch:stm32f103
```

## Footer
Tested on a real Uno and a real ESP32. The STM32 was tested in an emulator.

## References
- Write a driver for any board|stdlib/embedded
- Registers by hand|carla/registers

# embedded {#embedded}

Write a driver once and use it with any HAL: the one of Carla, one of yours, or two in the same chip. The driver says which methods it needs, and nothing else.

```carla
..@import("embedded");

void blink = fn<P: Output, C: Clock>(P* led, C* clock) {
    led.*.high();
    clock.*.delay_us(10);
    led.*.low();
}

-- a HAL of yours is a type with the methods. Here, one that only writes on the screen
const out := @import("stdio");
using FakePin = |int|;
extend FakePin {
    void high = fn(self) { out.printf("pin % on\n", self->0.*); }
    void low = fn(self) { out.printf("pin % off\n", self->0.*); }
}
using FakeClock = |uint32|;
extend FakeClock {
    uint32 micros = fn(self) { self->0.* }
    void delay_us = fn(self, int us) { self->0.* += us as uint32; }
}
FakePin make_pin = fn(int n) { return n,; }
FakeClock make_clock = fn() { return 0 as uint32,; }

-- in main
let led := make_pin(13);
let clock := make_clock();
blink(&led, &clock);
io.printf("% us\n", clock.micros());
```

```output
pin 13 on
pin 13 off
10 us
```

| Concept | Methods |
| --- | --- |
| `Output`, `Input`, `Pin` | `high()`, `low()`; `read() -> bool`; both |
| `Wire` | The ones of `Pin`, where `high` only lets the wire go |
| `Pwm`, `Analog` | `pwm(uint8)`; `analog() -> int` |
| `Clock` | `micros() -> uint32`, `delay_us(int)` |
| `Serial` | `put(uint8)`, `ready() -> bool`, `get() -> uint8` |
| `SpiBus` | `begin()`, `end()`, `write(byte*, int)`, `exchange(byte*, int)` |
| `I2cBus` | `write(uint8, byte*, int) -> bool`, `read(uint8, byte*, int) -> bool` |

The types of [hal](stdlib/hal) have all of them, and `chip_clock` is its clock. The driver is compiled once, and gets the methods of each pin and bus in a [hidden table](carla/generics): two buses don't take twice the flash.

These work with any HAL:

| Function | Use |
| --- | --- |
| `say`, `say_line`, `hear_line` | Text in any `Serial` |
| `wait_ms` | Wait, with any `Clock` |
| `i2c_found`, `i2c_set`, `i2c_get` | The devices of an `I2cBus` and their registers |
| `wire_write`, `wire_read` | An I2C made of two `Wire`s and a `Clock` |
| `pin_swap` | A byte of SPI with any three pins |
| `debounce`, `every` | A button without bounces; something every so many us |
