import 'docs_markdown.dart';

// ─────────────────────────────────────────────────────────────
// Examples of the home page, in the format of assets/docs/*.md: a title, a
// sentence, the code and what it prints. `tool/check_docs.py home` runs all
// of them. What comes after `|` in a fence is only for that script.
// ─────────────────────────────────────────────────────────────

/// The first thing that a visitor sees.
final heroExample = parseExamples(r'''
# Hello
```carla file:main.crl
const io := @import("stdio");

c_strz greet = fn(int hour) {
    switch hour {
        case let h where h < 12: "Good morning"
        case let h where h < 18: "Good afternoon"
        default: "Good night"
    }
}

@_start
int main = fn() {
    io.printf("%, world!\n", greet(21));
    0
}
```
```output
Good night, world!
```
''').single;

final carlaExamples = parseExamples(r'''
# Data with behavior
A tuple holds the data and `extend` gives it methods. No vtable and no hidden field.
```carla file:person.crl
using Person = |int, c_strz|;

extend Person {
    Person make = fn(int age, c_strz name) { age, name }
    void birthday = fn(self) { self->0.* += 1; }
    void show = fn(self) {
        if let age, name := self.*; true { io.printf("% is %\n", name, age); }
    }
}

-- in main
let p := Person.make(14, "Lucas");
p.birthday();
p.show();
```
```output
Lucas is 15
```

# JSON from a type
The compiler reads the notes between backticks and writes the serializer for you.
```carla file:user.crl
..@import("json");

using User = |int `id:"id" json:"user_id"`, c_strz `id:"name"`, int `json:"-"`|;
User find = fn() { 7, "Ana \"bat\" Souza", 999 }

-- in main
let user := find();
let text := @json(user);
defer text.deinit();
io.println(text);
io.printf("% bytes, % fields\n", @sizeof(User), 3);
```
```output
{"user_id":7,"name":"Ana \"bat\" Souza"}
24 bytes, 3 fields
```

# Really big numbers
From 8 to 2048 bits with the same operators, and without a library.
```carla file:big.crl
-- in main
let factorial := 1 as uint512;
for let i : 1..61 { factorial = factorial * .(i as uint512); }
io.printf("60! = %\n", factorial);

float128 third = .(1 as float128) / 3;
io.printf("1/3 = %\n", third);
```
```output
60! = 8320987112741390144276341183223364380754172606361245952449277696409600000000000000
1/3 = 0.3333333333333333333333333333333333
```

# Switch with guards
A case never falls into the next one, and the whole `switch` is a value.
```carla file:http.crl
c_strz describe = fn(int status) {
    switch status {
        case 200: "ok"
        case 301, 302: "redirect"
        case let code where code >= 500: "server error"
        default: "unknown"
    }
}

-- in main
@for code in (200, 302, 503) { io.println(describe($code)); }
```
```output
ok
redirect
server error
```

# One source, many machines
The block of another target never reaches the compiler.
```carla file:platform.crl
c_strz platform = fn() {
    constexpr(runa: os == Linux) { return "a penguin"; }
    constexpr(runa: os == Darwin) { return "an apple"; }
    constexpr(runa: os == NO_OS) { return "bare metal"; }
    "something else"
}

-- in main
io.printf("running on %\n", platform());
```
```output
running on a penguin
```

# Down to the bit
Turns on the LED of an Arduino Uno. Registers are part of the language.
```carla file:blink.crl | target:avr_atmega328p board:arduino
@_start
void main = fn() {
    reg[io, 0x04, 8, 5..6] = 0b1;      -- DDRB, bit 5: the LED pin is an output
    reg[io, 0x05, 8, 5..6] = 0b1;      -- PORTB, bit 5: LED on
    while true { }
}
```
''');

final morganaExamples = parseExamples(r'''
# Hello, kernel
Two system calls, no libc. The text is written as its bytes.
```morgana file:hello.morg
export void _start() {
  msg = str h48656c6c6f2c204d6f7267616e61210a
  n = syscall 1, 1, msg, 16
  r = syscall 60, 0
}
```
```output
Hello, Morgana!
```

# Recursion
`@_ :` names the parameters, `brez` jumps when the value is zero.
```morgana file:factorial.morg
i64 factorial(i64) {
  @_ : n
  small = sle n, 1
  brez small, recurse
  ret 1

  ::recurse::
  m = sub n, 1
  rest = call factorial(m)
  out = mul n, rest
  ret out
}

export void _start() {
  code = call factorial(5)
  r = syscall 60, code
}
```
```output
[exit 120]
```

# A loop, with libc
What changes lives in an `alloc`. There are no phi nodes to place.
```morgana file:sum.morg | libs:shared:c
extern i32 printf(ptr, i64)
extern void exit(i32)

export void _start() {
  fmt = str h73756d203d20256c640a00
  i = alloc i64
  total = alloc i64
  store i 1
  store total 0

  ::loop::
  n = load i
  done = sgt n, 10
  brnz done, end
  t = load total
  t2 = add t, n
  store total t2
  n2 = add n, 1
  store i n2
  br loop

  ::end::
  result = load total
  w = call printf(fmt, result)
  call exit(0)
}
```
```output
sum = 55
```

# Pointers
`alloc` is a slot and `ptr` is an address. Every access says its type.
```morgana file:pointer.morg
void increment(ptr) {
  @_ : p
  v = deref i32 p
  v2 = add v, 1
  storep i32 p, v2
}

export void _start() {
  counter = alloc i32
  store counter 9
  address = ptr_to counter
  call increment(address)
  code = load counter
  r = syscall 60, code
}
```
```output
[exit 10]
```

# Hardware
One bit of one port is one instruction. This one is for the ATmega328P.
```morgana file:blink.morg | target:avr_atmega328p asm
void _start() {
  io_set 0x04, 8, 5, 1, 1        # DDRB: bit 5 is an output
  io_set 0x05, 8, 5, 1, 1        # PORTB: bit 5 on
  before = io_load 0x05, 8       # the whole register
  ::forever::
  br forever
}
```
''');

final runaExamples = parseExamples(r'''
# In a constexpr
The condition is Lua, with the names of your project.
```carla file:main.crl
c_strz platform = fn() {
    constexpr(runa: os == Linux and arch == x86_64) { return "Linux on a PC"; }
    constexpr(runa: os == Darwin) { return "a Mac"; }
    "something else"
}

-- in main
io.println(platform());
```
```output
Linux on a PC
```

# A configuration script
Tables, conditions and text, in the syntax that everybody knows.
```lua file:board.lua
local board = { name = "devkit", baud = 115200, pins = 48 }

print("board: " .. board.name)
if board.baud == 115200 and board.pins > 40 then
    print("fast serial, plenty of pins")
end
```
```output
board: devkit
fast serial, plenty of pins
```

# Host it in C
Your function is a plain C pointer. There is nothing to generate.
```c file:host.c | libs:runa
#include <stdio.h>
#include "runa.h"

static void double_it(Runa *runa) {
    RunaValueFFI n = runa_peek_arg(runa, 0);
    runa_push_result(runa, make_integer(as_integer(n) * 2));
}

int main(void) {
    Runa *runa = runa_start();
    runa_push_function(runa, "double_it", (runa_callback)double_it, 1);

    RunaValueFFI r = runa_loadstring(runa, "return double_it(21)\n");
    printf("Lua says %zu\n", as_integer(r));

    runa_free(runa);
    return 0;
}
```
```output
Lua says 42
```

# Data from C
A table goes in, a value comes out. Every value has one clear owner.
```c file:data.c | libs:runa
#include <stdio.h>
#include "runa.h"

int main(void) {
    Runa *runa = runa_start();
    runa_push_field(runa, "name", make_string("Carla"));
    runa_push_field(runa, "bits", make_integer(2048));
    runa_push_table(runa, "lang", 2);

    RunaValueFFI name = runa_loadstring(runa, "return lang.name\n");
    printf("%s\n", as_string(name));
    runa_value_free(name);

    runa_free(runa);
    return 0;
}
```
```output
Carla
```
''');

final evaExamples = parseExamples(r'''
# A server
The default host and the address are decided in the file, not in your code.
```eva file:config.eva
@server
host: else(env("COFFEE_HOST"), "localhost")
port: clamp(80800, 1, 65535)
url: format("http://{}:{}", ref(host), ref(port))
```
```output
host: "localhost"
port: 65535
url: "http://localhost:65535"
```

# Merge the defaults
`deepmerge` keeps what the user didn't change, also inside other maps.
```eva file:config.eva
@settings
base: {
    port: 80
    tls: { on: true version: 2 }
}
user: { tls: { version: 3 } debug: true }
final: deepmerge(ref(base), ref(user))
```
```output
final: { port: 80, tls: { on: true, version: 3 }, debug: true }
```

# target.eva
Every Carla project has one: what to build, and for which machines.
```eva file:target.eva
@target
main: "src/main.crl"
constexpr: "core/constexpr.lua"
artifacts: [
    "x86_64-linux",
    "aarch64-darwin",
    "avr_atmega328p"
]

@precompiler
name: "norn"
```

# Clean text
Paths and text are ready before your program sees them.
```eva file:upload.eva
@upload
file: "/home/ana/Documents/photo.jpg"
name: basename(ref(file))
type: upper(extname(ref(file)))
image: contains([ "JPG", "PNG" ], ref(type))
label: format("{} is a {}", ref(name), ref(type))
```
```output
name: "photo.jpg"
type: "JPG"
image: true
label: "photo.jpg is a JPG"
```

# Read it from C
The functions are resolved already: C sees only the results.
```eva file:config.eva | save
@server
host: "localhost"
tags: [ "web", "beta" ]
```
```c file:main.c | libs:eva
#include <stddef.h>
#include <stdio.h>
#include "eva.h"

int main(void) {
    EvaParser *config = eva_make("config.eva");
    if (config->status != 0) return 1;

    EvaValue host = eva_get(config, "server", "host");
    if (host.tag == eva_string) printf("host %s\n", host.data.string);

    EvaValue tags = eva_get(config, "server", "tags");
    printf("%d tags\n", eva_listlen(tags));
    return 0;
}
```
```output
host localhost
2 tags
```
''');

final sakeExamples = parseExamples(r'''
# A runner
What is between backticks runs in the shell.
```sake file:Sake | run:x86_64::linux::greet who=World
architecture x86_64

x86_64::linux {
    dependencies {}

    runner greet {
        log "Hello, {who}!"
        `echo "from the shell: {who}"`
    }
}
```
```output
LOG: Hello, World!
from the shell: World
```

# A missing tool
The rule runs when a dependency isn't there. `{@}` is its name.
```sake file:Sake | run:x86_64::linux::binary fails
rule package {
    die "{@} is not installed."
}

architecture x86_64

x86_64::linux {
    dependencies {
        ld => package
        "a-tool-that-is-missing" => package
    }

    runner binary {
        `ld {object} -o {elf}`
    }
}
```
```output
a-tool-that-is-missing is not installed.
```

# Only what changes
Bring the defaults and override one step.
```sake file:Sake
amends "{env:HOME}/.carla/Basic"

override avr_atmega328p::arduino {
    runner native_bin {
        `avr-gcc -nostartfiles -mmcu=atmega328p -Os -o {elf} {file}`
        `avr-objcopy -O ihex -R .eeprom {elf} {hex}`
    }
}
```
''');
