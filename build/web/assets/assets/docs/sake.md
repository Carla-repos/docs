# Overview

A `Sake` file tells Carla which tools turn its output into a binary. If you can write the command in a terminal, you can write it here: there is no plugin to learn.

The language is called Samar, and it takes one idea from Perl: what is between backticks runs in the shell.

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

A new Carla project needs a single line, which brings the rules for every target:

```sake file:Sake
amends "{env:HOME}/.carla/Basic"
```

## References
- Source code|https://github.com/devlucasfs/samar

# Rules and dependencies {#rules}

A missing tool should say its name and how to install it. A rule is what runs when that happens, instead of an obscure error of the linker.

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
        log "never gets here"
    }
}
```

```output
a-tool-that-is-missing is not installed.
```

`{@}` is the name of what is missing, so one rule covers many tools. `die` writes the message and ends with the status 14; `log` writes and continues.

# Runners

A runner is a recipe that a compiler calls by name. The compiler says what to build and the project says how, so you can change one without the other.

```sake file:Sake
architecture x86_64

x86_64::linux {
    dependencies {}

    runner binary {
        `as {file} -o {object}`
        `ld {object} -o {elf}`
    }
}
```

The names between braces are arguments from the program that calls the runner. In C:

```c file:build.c
void *__samar_load(char *file);
void  __samar_push_arg(void *state, char *name, char *value);
void  __samar_call_runner(void *state, char *runner);

void build(void) {
    void *sake = __samar_load("./Sake");
    __samar_push_arg(sake, "file", "main.s");
    __samar_push_arg(sake, "object", "main.o");
    __samar_push_arg(sake, "elf", "main");
    __samar_call_runner(sake, "x86_64::linux::binary");
}
```

An argument is used by one call and then removed.

# Conditions {#when}

One file for all your machines: `when` turns a dependency or a step on only where it makes sense.

```sake file:Sake | run:x86_64::linux::binary mode=debug
architecture x86_64

x86_64::linux {
    dependencies {
        when $os -eq "x86_64-linux" { ld => package }
    }

    runner binary {
        when $mode -eq "debug" and $os -ne "x86_64-windows" {
            log "debug build"
        }
        when $mode -eq "release" {
            log "release build"
        }
        log "done"
    }
}

rule package { die "{@} is not installed." }
```

```output
LOG: debug build
LOG: done
```

`$os` is the machine of the build, as `x86_64-linux`. Any other `$name` is an argument. The operators are `-eq` and `-ne`, joined by `and` and `or`.

# Override a step {#override}

Keep the defaults and change only what your project needs. You don't copy a 700-line build file to add one flag.

```sake file:Sake | run:x86_64::linux::binary
architecture x86_64

x86_64::linux {
    dependencies {}
    runner binary { log "default build" }
}

override x86_64::linux {
    runner binary { log "custom build" }
}
```

```output
LOG: custom build
```

In a Carla project it goes after `amends`. This one builds for the ATmega328P with its own flags:

```sake file:Sake | save:avr
amends "{env:HOME}/.carla/Basic"

override avr_atmega328p::arduino {
    runner native_bin {
        `avr-gcc -nostartfiles -mmcu=atmega328p -Os -o {elf} {file}`
        `avr-objcopy -O ihex -R .eeprom {elf} {hex}`
    }
}
```
