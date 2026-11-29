# Carla 
### It combines low-level control with deliberate, explicit syntax and a lightweight abstraction model. Carla is designed to be deeply integrable into external systems while remaining adaptable across architectures and execution environments, without losing its identity.

The language sits at a systems programming level of abstraction: close enough to the metal for manual memory management and architecture-specific code, yet structured enough to support higher-level organization when desired.

### How a Hello World looks like?

```carla printf.crl
const io := @import("std");

@_start 
int main = () {
    io.printf("Hello, world\n");
    0
}
```

Why a `printf`? I can aswer that! `printf` was used because in carla, an literal string is a `c_strz` (string finished with zero, same as C), but a `println` expects a `string`. 

```carla println.crl
const io := @import("std");

@_start 
int main = () {
    io.println("Hello, world"::to_string());
    0
}
```
