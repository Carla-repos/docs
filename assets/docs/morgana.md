# Introduction

Morgana turns a small text language into machine code. It is the reason why Carla builds in a fraction of a second, without gigabytes of LLVM on your disk, and you can use it for your own language.

- **Small.** The whole language is on this page: about 60 instructions, with one shape, `name = instruction operands`.
- **Text in, binary out.** Generate it with `printf`, read it with your eyes, debug it with a text editor.
- **Typed.** The parser refuses a wrong pointer, a tuple of the wrong shape or a float where an integer goes, and tells you the line.
- **Optimized.** It has its own optimizer and register allocator. The benchmarks of the home page are its output.
- **Layout is not your problem.** You give types; sizes, padding, stack slots and calling conventions belong to the backend.

```morgana file:main.morg
# Write to the terminal and leave, with two system calls
export void _start() {
  msg = str h48656c6c6f2c204d6f7267616e61210a
  n = syscall 1, 1, msg, 16
  r = syscall 60, 0
}
```

```output
Hello, Morgana!
```

## References
- Use it in your compiler|morgana/c-api
- Every instruction|morgana/instructions
- Source code|https://github.com/devlucasfs/morgana

# How a program looks {#structure}

There is so little syntax that a code generator for it fits in an afternoon: declarations, functions, labels and one instruction per line.

```morgana file:main.morg
unfold i32 answer()              # declared now, defined below
extern i32 puts(ptr)             # defined somewhere else: here, in libc

i32 answer() {
  slot = alloc i32               # a slot on the stack
  store slot 42                  # write to it
  value = load slot              # read it
  ret value
}

export void _start() {           # `export` keeps the name for the linker
  code = call answer()
  r = syscall 60, code
}
```

```output
[exit 42]
```

- `unfold` declares a function of this file before its body. If nobody uses it, nothing is emitted.
- `extern` declares a function that the linker will find.
- `export` keeps the raw name of a function.
- Comments start with `#`.

A name is only a name: assign it again and you have a new value. What has to survive a jump lives in an `alloc`.

# Types {#types}

The types are the ones of the machine, plus tuples. A frontend maps its own types to these and forgets about alignment.

| Type | Meaning |
| --- | --- |
| `i8` `i16` `i32` `i64`, `u8` `u16` `u32` `u64` | Integers |
| `i128` to `i2048`, `u128` to `u2048` | Wide integers, where the target has them |
| `int`, `uint` | Integer with the size of the target's word |
| `f16` `f32` `f64` | Floating point |
| `ptr` | Pointer, without the type it points to |
| `void` | No value, only as a return type |
| `{ T, T, ... }` | Tuple, which can have others inside |

Values of more than 64 bits and tuples are passed and returned by reference, and the backend does that for you.

```morgana file:main.morg | libs:shared:c
extern i32 printf(ptr, i32, i64)
extern void exit(i32)

{ i32, i64 } pair(i32, i64) {
  @_ : a, b                      # names for the parameters
  t = pack { i32, i64 } a, b     # build a tuple
  ret t
}

export void _start() {
  t = call pair(7, 1000)
  p = ptr_to t
  first = deref i32 p            # member 0
  q = add p, 8                   # an i64 is aligned to 8 bytes
  second = deref i64 q           # member 1
  fmt = str h256420256c640a00
  w = call printf(fmt, first, second)
  call exit(0)
}
```

```output
7 1000
```

## Footer
`second = extract i64 t, 1` reads a member without a pointer. The current x86_64 backend doesn't have it yet; AArch64, Xtensa and LLVM do.

# Functions and parameters {#functions}

A signature has only types. `@_ :` gives the parameters a name, so a function that ignores them doesn't invent any.

```morgana file:main.morg
i64 factorial(i64) {
  @_ : n
  small = sle n, 1
  brez small, recurse            # jump if `small` is zero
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

A function that returns something has to be collected (`x = call f()`), and a `void` one can't be. The parser checks the number and the kind of the arguments.

## Function pointers

`ptr_to` takes the address of a function, also of one that is only declared with `unfold` so far. The signature isn't known in an indirect call, so the return type is written in it:

```morgana file:main.morg
i64 twice(i64) {
  @_ : x
  y = mul x, 2
  ret y
}

export void _start() {
  f = ptr_to twice
  code = call_indirect i64 f(21)
  r = syscall 60, code
}
```

```output
[exit 42]
```

# Control flow {#control-flow}

Three jumps and labels are enough for every `if`, `switch` and loop. No phi nodes: a value that changes lives in an `alloc`, and the optimizer puts it in a register.

```morgana file:main.morg | libs:shared:c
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
  brnz done, end                 # leave when n > 10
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

| Instruction | Jumps |
| --- | --- |
| `br label` | Always |
| `brez cond, label` | If `cond` is zero |
| `brnz cond, label` | If `cond` is not zero |

# Memory and pointers {#memory}

There are two ideas to learn: `alloc` is a slot, and `ptr` is an address. `load` and `store` work on the first, `deref` and `storep` on the second.

```morgana file:main.morg
void increment(ptr) {
  @_ : p
  v = deref i32 p                # v = *(int32_t *)p
  v2 = add v, 1
  storep i32 p, v2               # *(int32_t *)p = v2
}

export void _start() {
  counter = alloc i32
  store counter 9
  address = ptr_to counter       # &counter
  call increment(address)
  code = load counter
  r = syscall 60, code
}
```

```output
[exit 10]
```

The type goes in `deref` and `storep` because a `ptr` doesn't know what it points to. It also says how wide the access is.

# Floats and casts {#floats}

Every conversion is an instruction, so the cost of one never hides inside an addition.

```morgana file:main.morg | libs:shared:c
extern i32 printf(ptr, f64)
extern void exit(i32)

export void _start() {
  fmt = str h25670a00
  seven = alloc i64
  store seven 7
  s = load seven
  a = cast f64 s                 # integer -> float
  b = fdiv a, 4611686018427387904
  w = call printf(fmt, b)        # 7 / 2.0
  call exit(0)
}
```

```output
3.5
```

Literals are always integers. Where a float is expected they are its **bits**: `2.0` is `4611686018427387904` in an `f64`. That looks odd by hand, and it is exactly what a compiler has in memory, without a decimal text that rounds on the way.

# Strings {#strings}

A string is written as its bytes in hexadecimal, so there are no escape rules to disagree about.

```shell | run
printf 'Hi\n\0' | xxd -p
```

```output
48690a00
```

```morgana file:main.morg | libs:shared:c
extern i32 puts(ptr)
extern void exit(i32)

export void _start() {
  msg = str h48692c20736865657000
  n = call puts(msg)
  call exit(0)
}
```

```output
Hi, sheep
```

The value is a `ptr`. Morgana adds no `00` at the end: put it there when the text goes to a C function.

# Registers and hardware {#registers}

A driver needs an exact bit of an exact register. Here that is one instruction with a name, a size and a slice, and not a string of assembly.

| Family | Place |
| --- | --- |
| `reg_*` | General register |
| `sreg_*` | Special or status register |
| `vreg_*` | SIMD register, of 64 to 512 bits |
| `io_*` | Address in the I/O space (AVR) |
| `mem_*` | Address in the data space |

Each family has `load` and `store` for the whole, `get` and `set` for a slice (first bit and width):

```morgana file:blink.morg | target:avr_atmega328p asm
void _start() {
  io_set 0x04, 8, 5, 1, 1        # DDRB: bit 5 is an output
  io_set 0x05, 8, 5, 1, 1        # PORTB: bit 5 on
  before = io_load 0x05, 8       # the whole register
  ::forever::
  br forever
}
```

# Atomic operations {#atomics}

Threads that share a number need an operation that can't be cut in the middle. You write one instruction, and each backend uses the best one of its processor.

```morgana file:main.morg
export void _start() {
  n = alloc i64
  store n 40
  p = ptr_to n
  before = atomic add i64 p, 5          # gives what was there: 40
  old = atomic cas i64 p, 45, 7         # there was 45, so now there is 7
  atomic store release i64 p, 9
  now = atomic load acquire i64 p       # 9
  a = add before, old                   # 85
  code = add a, now                     # 94
  r = syscall 60, code
}
```

```output
[exit 94]
```

| Instruction | Meaning |
| --- | --- |
| `x = atomic load T p` | Read |
| `atomic store T p, v` | Write |
| `x = atomic swap T p, v` | Write, and give what was there |
| `x = atomic add T p, v` | Also `sub`, `and`, `or`, `xor`. Gives what was there |
| `x = atomic cas T p, a, b` | Write `b` if there was `a`. It did it when `x` is equal to `a` |
| `atomic fence` | Order the memory around it |
| `atomic pause` | Inside a loop that waits |

`T` is an integer or a `ptr`. The optimizer moves nothing across an atomic operation, and joins or removes none.

## Orders

The order goes after the operation, as in `x = atomic add monotonic i64 p, 1`. They are the ones of C++ and LLVM:

| Order | Promises |
| --- | --- |
| `monotonic` | Only this value is atomic. Not for `fence` |
| `acquire` | What comes after stays after. Not for `store` |
| `release` | What comes before stays before. Not for `load` |
| `acq_rel` | The two. Not for `load` nor `store` |
| `seq_cst` | The two, in one order for all the threads. The default |

A `cas` that doesn't write has only the part of the load.

## What comes out

| Backend | Bits | Instructions |
| --- | --- | --- |
| `x86_64` | 8 to 64 | `lock xadd`, `xchg`, `lock cmpxchg`. When nobody reads the result, `lock add` and the others |
| `aarch64` | 8 to 64 | `ldadd`, `swp`, `cas` and the others of ARMv8.1, or a loop of `ldxr` / `stxr` on the older ones. The program asks when it starts; macOS always has them |
| `xtensa_lx7` | 32 | A loop of `s32c1i` |
| `avr_atmega328p` | 8 to 64, `cas` to 32 | The interrupts off. One bit of the registers 0x20 to 0x3F: `sbi` or `cbi` |
| `llvm` | 8 to 64, or 32 on cores of 32 bits | What LLVM chooses |

A weaker order costs less where the processor lets it: on x86_64 a `store` becomes a plain `mov`, on ARM64 the instruction loses its `a` or its `l`, and on Xtensa a `memw` goes away.

## Threads

On Linux, starting a thread changes the stack in the middle of a system call, so a `syscall` isn't enough. There are two instructions for it:

| Instruction | Meaning |
| --- | --- |
| `id = thread start f, arg, stack_top, flags, id_address` | `clone`, and the new thread calls `f(arg)` |
| `thread end stack, size` | Give the stack back and leave |

On the other systems, declare their function with `extern`.

## Footer
On AVR, turning the interrupts off doesn't stop the hardware: a register that changes by itself, such as a timer, is only safe with `sbi` and `cbi`.

## References
- In Carla|carla/atomics

# Volatile access {#volatile}

The optimizer removes a read that it already did. For a register of the hardware, or memory that an interrupt changes, that is a bug, so you say it in the instruction.

```morgana file:main.morg
export void _start() {
  port = alloc u8
  p = ptr_to port
  volatile storep u8 p, 1               # both writes are done
  volatile storep u8 p, 3
  a = volatile deref u8 p               # and both reads
  b = volatile deref u8 p
  sum = add a, b
  code = cast i64 sum
  r = syscall 60, code
}
```

```output
[exit 6]
```

Each one is done as many times as it's written, and in that order. A value bigger than a register of the machine takes more than one access.

## Footer
It says nothing about other cores: that is [atomic](morgana/atomics).

# Instructions of the machine {#asm}

When no instruction of Morgana does it, `asm` writes yours. The text goes in hex, as in `str`, and each operand says which register it wants.

```morgana file:main.morg
export void _start() {
  x = alloc i64
  p = ptr_to x
  # add {0}, {1}
  asm h616464207b307d2c207b317d, inout reg i64 40 p, in reg i64 2
  code = load x
  r = syscall 60, code
}
```

```output
[exit 42]
```

| Operand | Meaning |
| --- | --- |
| `in R type value` | Is in `R` when the text starts |
| `out R type address` | What the text leaves in `R` is stored there |
| `inout R type value address` | The two |
| `give R type` | The result, in `y = asm ...`. Only one |
| `clobber R` | Another register that the text changes |

`R` is a register, or `reg` or `vreg` for any one that is free. In the text, `{0}` is the first operand and `;` ends a line. x86_64 takes Intel's syntax.

Nothing is moved, joined or removed across an `asm`, and the flags and the memory are always taken as changed. A register that a call would keep is saved around it.

## Footer
An operand has up to 64 bits, and 32 in `xtensa_lx7`. Only x86_64, ARM64 and `llvm` have `vreg`.

## References
- Inline assembly in Carla|carla/asm

# Every instruction {#instructions}

One table to keep open while you write your code generator.

| Instruction | Meaning |
| --- | --- |
| `x = alloc T` | A slot on the stack |
| `store x v`, `y = load x` | Write and read a slot |
| `p = ptr_to x` | Address of a slot or of a function |
| `y = deref T p`, `storep T p, v` | Read and write through a pointer |
| `y = volatile deref T p`, `volatile storep T p, v` | The same, [never removed](morgana/volatile) |
| `x = atomic add T p, v`... | [Atomic operations](morgana/atomics) |
| `id = thread start ...`, `thread end ...` | [Threads of Linux](morgana/atomics) |
| `y = move x` | Another name for a value |
| `y = cast T x` | Conversion |
| `t = pack {T, ...} a, ...`, `y = extract T t, i` | Build a tuple; read a member (not on x86_64 yet) |
| `p = str h...` | Address of constant bytes |
| `y = call f(...)`, `call f(...)` | Call, with and without a result |
| `y = call_indirect T p(...)` | Call through a pointer |
| `y = syscall n, a, ...` | System call, with up to 6 arguments |
| `asm h..., in R T a, ...` | [Instructions of the machine](morgana/asm) |
| `ret v` | Leave the function |
| `br`, `brez`, `brnz` | Jumps |
| `add` `sub` `mul` | Arithmetic |
| `sdiv` `udiv` `srem` `urem` | Division and remainder, signed and unsigned |
| `and` `or` `xor` `shl` `shr` `sar` | Bits; `sar` keeps the sign |
| `eq` `ne` | Equality |
| `slt` `sle` `sgt` `sge` | Signed comparisons |
| `ult` `ule` `ugt` `uge` | Unsigned comparisons |
| `fadd` `fsub` `fmul` `fdiv` `frem` | Floating point |
| `feq` `fne` `flt` `fle` `fgt` `fge` | Comparisons of floats |

At least one operand has to be a name. A comparison gives a `u8` with 0 or 1.

# Use it from your compiler {#c-api}

It is a library with one function: write a file, call it, and you have a binary. Nothing of LLVM's C++ API to follow from version to version.

```morgana file:main.morg | save
export void _start() {
  r = syscall 60, 7
}
```

```c file:compiler.c | libs:morgana
void __morgana_build(
    const char *file,      // the .morg
    const char *target,    // folder of the output, which has to exist
    const char *extensor,  // the backend: "x86_64-linux", "avr_atmega328p", "llvm"...
    const char *sake,      // build file that calls the assembler and the linker
    const char *extra,     // board, or --larch of the llvm backend
    const char *format,    // "native-bin", "shared-object" or "static-archive"
    const char *libs       // "shared:c,static:foo", or ""
);

int main(void) {
    __morgana_build("main.morg", "out", "x86_64-linux", "Sake", "", "native-bin", "");
    return 0;
}
```

The `Sake` file can be the one of a new Carla project, a single line:

```sake file:Sake | save
amends "{env:HOME}/.carla/Basic"
```

```shell | run
mkdir -p out
cc compiler.c -L ~/.carla/bin -lmorgana -Wl,-rpath,$HOME/.carla/bin -o compiler
./compiler
./out/bin || echo $?
```

```output
7
```

The assembly stays in `out/asm.s`, which is the best way to see what the backend did with your code.

# Backends {#backends}

A backend is called an extensor. Each one is a folder with its code generator, so a new architecture doesn't touch the others. They share the optimizer, which works on the text language before any of them.

| Extensor | Output |
| --- | --- |
| `x86_64-linux`, `x86_64-windows` | PC |
| `aarch64-linux`, `aarch64-windows`, `aarch64-android` | ARM64 |
| `aarch64-darwin` | Apple Silicon, Mach-O. Cross-compiles from Linux |
| `avr_atmega328p` | ATmega328P |
| `xtensa_lx7` | ESP32, inside an ESP-IDF project |
| `llvm` | LLVM IR, compiled by `opt` and `llc` |

## When to use the llvm one

It is optional, and is there for the machines that Morgana doesn't know: RISC-V, the Cortex-M family and others.

```shell | run
carla build -t llvm                          # for this machine
carla build -t llvm --larch:riscv64-linux    # cross compiling, static, without a libc
```

## Footer
Not done yet: on Apple Silicon the variadic arguments of a C function go on the stack, so an `extern` such as `printf` doesn't get them. The functions of Carla are not affected.

# Microcontrollers {#microcontrollers}

A core and a chip are different things, and Morgana lets you choose either: a known chip gives you a firmware to flash, and a core works with any vendor.

## Chips

| `--larch` | Core | Result |
| --- | --- | --- |
| `stm32f103` | Cortex-M3, 64 KiB flash, 20 KiB RAM | `firmware.elf`, `.bin`, `.hex` |
| `stm32f205` | Cortex-M3, 128 KiB, 64 KiB | `firmware.elf`, `.bin`, `.hex` |
| `stm32f405` | Cortex-M4F, 1 MiB, 128 KiB | `firmware.elf`, `.bin`, `.hex` |
| `esp32c3` | RV32IMC | `flash.bin`, made with ESP-IDF |

```shell | run
carla build -t llvm --larch:stm32f405
```

```shell
st-flash write target/llvm-stm32f405/native-bin/firmware.bin 0x08000000
```

You don't need the board to try it. QEMU runs the same file:

```shell | run forever
qemu-system-arm -M netduinoplus2 -nographic \
    -kernel target/llvm-stm32f405/native-bin/firmware.elf
```

```output
Hello, World 100% made in Carla!
```

## Cores

| `--larch` | For | Extensions |
| --- | --- | --- |
| `armv6m` | Cortex-M0, M0+, M1 | |
| `armv7m` | Cortex-M3 | |
| `armv7em` | Cortex-M4, M7 | `+fp`, `+fpdp` |
| `armv8m.base` | Cortex-M23 | |
| `armv8m.main` | Cortex-M33, M35P, M52, M55 | `+dsp`, `+fp`, `+fpdp` |
| `riscv32imc`, `riscv32imac`... | RV32 | The letters after `i`: `m`, `a`, `f`, `d`, `c` |

A core gives a `static-archive` with your code. The startup, the linker script and the HAL are the ones of your vendor: call `int __carla_start()` from the reset and provide three functions.

```c file:board.c
#include <stdint.h>

void  __carla_board_write(const uint8_t *text, uint32_t size);  // where write() goes
void *__carla_board_alloc(uint64_t size);                       // zeroed memory, or null
void  __carla_board_free(void *memory);
```

```shell
carla build -t llvm --larch:armv7em+fp -o static-archive
arm-none-eabi-gcc -mcpu=cortex-m4 -mfpu=fpv4-sp-d16 -mfloat-abi=hard startup.c \
    target/llvm-armv7em+fp/static-archive/archive.a -T your_chip.ld -nostartfiles -o firmware.elf
```
