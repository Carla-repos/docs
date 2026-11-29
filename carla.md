# Carla 
### It combines low-level control with deliberate, explicit syntax and a lightweight abstraction model. Carla is designed to be deeply integrable into external systems while remaining adaptable across architectures and execution environments, without losing its identity.

The language sits at a systems programming level of abstraction: close enough to the metal for manual memory management and architecture-specific code, yet structured enough to support higher-level organization when desired.

### How a Hello World looks like?

```carla printf.crl
const io := @import("stdio");

@_start 
int main = () {
    io.printf("Hello, world\n");
    0
}
```

Why a `printf`? I can aswer that! `printf` was used because in carla, an literal string is a `c_strz` (string finished with zero, same as C), but a `println` expects a `string`.

## References
- [stdlib](stdlib)
- [printf](stdlib/io)

# Commments
### You can to use comments to leave notes, write messages, etc 

In Carla, comments are made with `--`. But pay attention! `--` is **THE UNIQUE** thing with double meaning in Carla.

In Carla, you can to use `--` as a comment, and also as a decrement operator.

```carla comments-inc-dec.crl
int i = 12;
i--; -- the value of I is 12
```

YES, `--` is a comment if the last token is `;`, `}`, `{` etc.

# Basic types
### Basic types are types built in into the language.

Carla has 2 ways to name a integer type, they are:

**named**: `int`, `short`, `word`, `long` and `byte`

**sized integers**: `int8`, `uint8`, `int16`, `uint16` ...

You can see some examples here:

```carla integers.crl
int a = 0;
short b = 0 as short;
word c = 0 as word;
-- etc

int8 d = 0 as int8;
int16 e = 0 as int16;
```

But, of course, there are more types. Like: `c_strz`, `generic_ptr`, `bool`, `char`...

Carla is a strongly typed language, so you can to create your own types too using the `using` keyword.

## Examples

```carla using.crl
using type_name = int16;
```

## References
- [using](carla/using)

# Fn
### Functions are a very important thing in system programming languages. Your program will to start in a `main` function. (fn)

To create a function, first, you need to make an definition, using `type id =`. 

In a normal definition, type is the type of the value. But, if your value is a function, that isnt. A type in this case means the return type of your function.

Some functions does not even need a block. You can to use `->` to explicitly say to the compiler the next expression result should be returned. We call this "arrow functions", same as JavaScript or Dart, but with a different operator. 

```carla FNs.crl
-- Block function
int a = fn(int x) {
    let b := x + 5;
    b * 20
}

-- Single expression function
@_start
int main = fn() -> a(10);
```

## References
- [JavaScript arrow functions](https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Functions/Arrow_functions)

# Return
### Inspired by Rust's approach to reducing explicit return statements, reduced returns were adopted to minimize repetitive control-flow syntax, reduce boilerplate, and make function exits more concise and predictable.

You can return with the keyword or without. 

```carla return.crl
int abc = fn() { 
    return 0; 
}

int xyz = fn() { 
    0 
}
```

# Let 
### Let is used to infer a type. The right of a definition side cannot "reach" the left side, in Carla. So, sometimes, Carla can be a little redundant. Cuz that (and also big types), `let` was made.

In the `Basic types` example (attached in this example), probably you noticed the redundance in declarations. You can use the `let` keyword to fix that. For example:

```carla let.crl
let name := "John Doe"; -- c_strz
let age := 21 as byte; -- By default, 0 is `int`, so, we made it as a byte.  
```

You can also use `let` to destructure tuples in certain statements, such as `if` and `while`. Same as Go.

`let` use the the local scope to define things. 

## Examples

```carla if_let.crl
if let a, b := abc(); b != 0 {} 
```

```carla while_let.crl
while let a, b := abc(); a < 10 : a += b;
```

## References
- [Basic types](carla/basic-types)
- [While](carla/while)
- [For](carla/for)
- [If](carla/if)

# Var
### Var is used to destructure tuples same as `let`, but defining things in parent scope.

You cannot use `var` in the same way that you use `let`. It is impossible to use `var` outside of an if, while or for.

`var` is made to define things in the parent scope. 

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
    reverse_print("Testing if that shit works"::to_string()) as int
}
```

## References
- [stdlib](stdlib)
- [Let](carla/let)
- [While](carla/while)
- [For](carla/for)
- [If](carla/if)
