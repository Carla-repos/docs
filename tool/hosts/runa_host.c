// Runs a Lua file with Runa. `print` is not part of Runa: the host provides it.
#include "runa.h"
#include <stdio.h>

static void print(Runa *runa) {
    RunaValueFFI val = runa_peek_arg(runa, 0);
    char *str = runa_value_to_string(runa, val);
    printf("%s\n", str);
    runa_optional(RUNA_FREE_STRING_BY_VALUE, runa_str_free, str, val);
    runa_value_free(val);
}

int main(int argc, char **argv) {
    if (argc < 2) return 2;
    setvbuf(stdout, NULL, _IONBF, 0);
    Runa *runa = runa_start();
    runa_push_function(runa, "print", (runa_callback)print, 1);
    runa_loadfile(runa, argv[1]);
    runa_free(runa);
    return 0;
}
