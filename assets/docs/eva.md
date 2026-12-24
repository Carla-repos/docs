# Introduction

Eva is a configuration language that can think a little: it reads the environment, reuses a value and picks a default, so your program receives data that is ready to use.

- **Easy on the eyes.** `@namespace`, then `name: value`. Indentation means nothing, and a map needs no commas.
- **23 functions.** A default port or a path from `$HOME` is one line in the file, and not code in every program that reads it.
- **Not a programming language.** No loops, no user functions, no surprises: a file always ends.
- **Small to embed.** One library with a C ABI, and headers for C and C++.

```eva file:config.eva
@project
name: "Morning coffee"
version: "3.20"
stable: true

@server
host: else(env("COFFEE_HOST"), "localhost")
port: 8080
url: format("http://{}:{}", ref(host), ref(port))
```

```output
name: "Morning coffee"
version: "3.20"
stable: true
host: "localhost"
port: 8080
url: "http://localhost:8080"
```

The same idea in JSON needs code in your program for the default host and for the address.

## References
- The one of a Carla project|eva/project-files
- Source code|https://github.com/carla-repos/eva

# Namespaces

`@name` starts a section and lasts until the next one. You always know where a value lives, because sections can't be nested by accident with two spaces less.

```eva file:config.eva
@target
name: "my-program"

@author
name: "Jane Doe"
```

Both have a `name`, and there is no conflict: you ask for `author` and `name`. What comes before the first `@` goes to the namespace `root`.

Comments start with an apostrophe and go to the end of the line:

```eva file:config.eva
' The whole line
@build
jobs: 8        ' or the rest of it
```

```output
jobs: 8
```

# Types {#types}

Five types and `nil`. There are no dates, no hexadecimal and no five ways of writing a string to remember.

| Type | Written |
| --- | --- |
| `string` | `"text"` |
| `number` | `8080`, `-5`, `3.14`, `1e3` |
| `boolean` | `true`, `false` |
| `list` | `[ 1, 2, 3 ]`, with commas |
| `map` | `{ key: value key: value }`, without commas |
| `nil` | `nil`, the absence of a value |

```eva file:config.eva
@types
text: "Hello"
number: -3.5
enabled: false
colors: [ "purple", "pink" ]
contact: {
    phone: "00 999 000000"
    email: "jane@example.com"
}
nothing: nil
```

```output
text: "Hello"
number: -3.5
enabled: false
colors: ["purple", "pink"]
contact: { phone: "00 999 000000", email: "jane@example.com" }
nothing: nil
```

## Computed keys

A key between brackets is an expression:

```eva file:config.eva
@pins
map: {
    [format("led_{}", 1)]: 13
    [format("led_{}", 2)]: 12
}
```

```output
map: { led_1: 13, led_2: 12 }
```

## Footer
Three details of the current parser: leave a space or a new line before `]` and `}`, don't start a string with a space, and end the file with a new line.

# References {#ref}

Write a value once. When the port changes, everything that depends on it changes too, which is what variables in a configuration are for.

```eva file:config.eva
@server
host: "example.com"
port: 8080
url: format("https://{}:{}", ref(host), ref(port))
health: format("{}/health", ref(url))
```

```output
url: "https://example.com:8080"
health: "https://example.com:8080/health"
```

`ref(name)` reads a field of the **same namespace** that was written **before**. Without `ref`, a name isn't a value.

# Text functions {#text}

Clean and combine text in the file, so every program that reads it gets the same result.

| Function | Gives |
| --- | --- |
| `format("{} and {}", a, b)` | The text with each `{}` replaced, in order |
| `upper(text)`, `lower(text)` | The text in one case |
| `trim(text)` | The text without spaces at the ends |
| `startswith(text, prefix)`, `endswith(text, suffix)` | `true` or `false` |
| `contains(text, piece)` | `true` or `false`; also works with a list |

```eva file:config.eva
@text
greeting: format("{} + {} = {}", 2, 3, 5)
code: upper("abc-123")
user: lower("John Smith")
clean: trim("John Smith   ")
secure: startswith("https://example.com", "https")
image: endswith("photo.png", ".png")
found: contains("hello world", "world")
```

```output
greeting: "2 + 3 = 5"
code: "ABC-123"
user: "john smith"
clean: "John Smith"
secure: true
image: true
found: true
```

# Choosing a value {#choosing}

Defaults belong in the configuration. These functions remove the usual ladder of `if config.port is None` from your code.

| Function | Gives |
| --- | --- |
| `else(value, fallback)` | `fallback` when the value is empty |
| `coalesce(a, b, ...)` | The first one that isn't `nil` |
| `if(value, yes, no)` | One of the two |
| `important(value)` | The value, or **stops the program** when it is `nil` |
| `clamp(number, min, max)` | The number inside the limits |

```eva file:config.eva
@choices
port: else(env("COFFEE_PORT"), 8080)
theme: coalesce(nil, "dark", "light")
debug: false
level: if(ref(debug), "verbose", "quiet")
volume: clamp(150, 0, 100)
```

```output
port: 8080
theme: "dark"
level: "quiet"
volume: 100
```

## What is empty

For `else` and `if`, these count as empty: `nil`, `false`, `0`, `""` and a list or map without items. `coalesce` only skips `nil`, so use it when `0` or `false` is a valid answer:

```eva file:config.eva
@retries
with_else: else(0, 3)
with_coalesce: coalesce(0, 3)
```

```output
with_else: 3
with_coalesce: 0
```

## A value that can't be missing

`important(env("API_TOKEN"))` ends the program with a message when the variable doesn't exist. It is better to fail when the service starts than on the first request.

# Lists and maps {#collections}

Keep the defaults in one map and what changes in another. The file does the merge that every project writes again by hand.

| Function | Gives |
| --- | --- |
| `merge(base, other)` | Both maps; a repeated key comes whole from `other` |
| `deepmerge(base, other)` | The same, but maps inside maps are merged too |
| `keys(map)`, `values(map)` | A list |
| `entries(map)` | A list of `[key, value]` |
| `contains(list, value)` | `true` or `false` |

```eva file:config.eva
@merge
base: { port: 80 tls: { on: true version: 2 } }
user: { tls: { version: 3 } debug: true }
shallow: merge(ref(base), ref(user))
deep: deepmerge(ref(base), ref(user))
```

```output
shallow: { port: 80, tls: { version: 3 }, debug: true }
deep: { port: 80, tls: { on: true, version: 3 }, debug: true }
```

`merge` lost `on: true` because it replaced the whole `tls`. `deepmerge` kept it, and is what you want most of the time.

```eva file:config.eva
@inspect
server: { host: "localhost" port: 8080 }
names: keys(ref(server))
data: values(ref(server))
pairs: entries(ref(server))
fruits: [ "banana", "apple" ]
has_apple: contains(ref(fruits), "apple")
```

```output
names: ["host", "port"]
data: ["localhost", 8080]
pairs: [["host", "localhost"], ["port", 8080]]
has_apple: true
```

# Paths and environment {#paths}

The same file works on your machine, on the server and on the machine of a friend, because the parts that change come from outside.

| Function | Gives |
| --- | --- |
| `env(name)` | An environment variable, or `nil` |
| `absolute(path)` | The full path, from the current folder |
| `basename(path)` | The name of the file |
| `extname(path)` | The extension **without the dot**, or `nil` |

```eva file:config.eva
@files
photo: "/home/user/documents/photo.jpg"
name: basename(ref(photo))
type: extname(ref(photo))
archive: extname("backup.tar.gz")
none: extname("document")
missing: env("THIS_DOES_NOT_EXIST")
```

```output
name: "photo.jpg"
type: "jpg"
archive: "gz"
none: nil
missing: nil
```

`debug(value)` prints a value while the file is read and gives the same value back, so you can put it in the middle of any expression.

# Read it from C {#c}

Open the file, ask for a field and check its `tag`. The functions are resolved already: C only sees the results.

```eva file:config.eva | save
@project
name: "EVA"

@dev
name: "Lucas Silveira"
messages: [
    format("Hello, I am {}!", ref(name)),
    "Hello, world"
]
```

```c file:main.c | libs:eva
#include <stddef.h>
#include <stdio.h>
#include "eva.h"

int main(void) {
    EvaParser *config = eva_make("config.eva");
    if (config->status != 0) return 1;          // not found, or a syntax error

    EvaValue name = eva_get(config, "project", "name");
    if (name.tag == eva_string) printf("project %s\n", name.data.string);

    EvaValue messages = eva_get(config, "dev", "messages");
    for (int i = 0; i < eva_listlen(messages); i++)
        printf("- %s\n", eva_listget(messages, i).data.string);

    return 0;
}
```

```output
project EVA
- Hello, I am Lucas Silveira!
- Hello, world
```

| Function | Use |
| --- | --- |
| `eva_make(path)` | Reads a file; `status` is 0 when it worked |
| `eva_get(config, ns, field)` | A value, or one with the tag `eva_nil` |
| `eva_listlen(list)`, `eva_listget(list, i)` | Size and items of a list |
| `eva_maplen(map)`, `eva_mapget(map, key)` | Size and fields of a map |
| `eva_mapkeys(map)`, `eva_mapexist(map, key)` | Its keys; whether one exists |

The tags are `eva_string`, `eva_number`, `eva_bool`, `eva_map`, `eva_list` and `eva_nil`.

# Read it from C++ and others {#cpp}

In C++ the type that you ask for is checked, and a missing field is a `false` and not an exception.

```eva file:config.eva | save
@server
host: "localhost"
port: 8080
tags: [ "web", "beta" ]
```

```cpp file:main.cpp | libs:eva
#include <stddef.h>
#include <iostream>
#include <stdlib.h>
#include <string>
#include "eva.hpp"

int main() {
    eva config("config.eva");

    auto [has_host, host] = config.get<std::string>("server", "host");
    auto [has_port, port] = config.get<int>("server", "port");
    if (has_host && has_port) std::cout << host << ":" << port << std::endl;

    auto [has_tags, tags] = config.get<eva::list>("server", "tags");
    if (has_tags) std::cout << tags.size() << " tags" << std::endl;

    auto [has_user, user] = config.get<std::string>("server", "user");
    if (!has_user) std::cout << "no user" << std::endl;
}
```

```output
localhost:8080
2 tags
no user
```

A field with another type throws `std::runtime_error`, with the name of the field.

| Language | Support |
| --- | --- |
| C, C++ | Official |
| TypeScript (Bun), `eva-dcl` on npm | Official |
| Java, Python | Community |

## References
- TypeScript|https://github.com/Carla-Corp/eva-ts
- Java|https://github.com/guigui-will/Eva-java
- Python|https://github.com/guigui-will/Eva-py

# target.eva {#project-files}

Every Carla project has one. It says what to build and for which machines, in a file that someone who never saw Carla can read.

```eva file:target.eva
@target
main: "src/main.crl"
constexpr: "core/constexpr.lua"
artifacts: [ "auto" ]

@precompiler
name: "norn"
```

```output
main: "src/main.crl"
artifacts: ["auto"]
```

`"auto"` builds for the current machine. List several targets to cross-compile the same code:

```eva file:target.eva
@target
main: "src/main.crl"
constexpr: "core/constexpr.lua"
artifacts: [
    "x86_64-linux",
    "aarch64-darwin",
    "avr_atmega328p"
]
```

With `--platform:esp32`, Carla reads `@esp32` instead of `@target`, so each platform can have its own defaults in the same file.
