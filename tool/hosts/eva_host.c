// Prints fields of an Eva file as JSON: eva_host file.eva namespace field [namespace field]...
#include <stddef.h>
#include "eva.h"

static void show(EvaValue v) {
    switch (v.tag) {
        case eva_string: printf("\"%s\"", v.data.string); break;
        case eva_number: printf("%.15g", v.data.number); break;
        case eva_bool:   printf("%s", (v.data.boolean & 1) ? "true" : "false"); break;
        case eva_nil:    printf("nil"); break;
        case eva_list:
            printf("[");
            for (int i = 0; i < eva_listlen(v); i++) { if (i) printf(", "); show(eva_listget(v, i)); }
            printf("]");
            break;
        case eva_map: {
            EvaValue keys = eva_mapkeys(v);
            printf("{ ");
            for (int i = 0; i < eva_listlen(keys); i++) {
                char *k = eva_listget(keys, i).data.string;
                if (i) printf(", ");
                printf("%s: ", k);
                show(eva_mapget(v, k));
            }
            printf(" }");
            break;
        }
    }
}

int main(int argc, char **argv) {
    setvbuf(stdout, NULL, _IONBF, 0);
    EvaParser *p = eva_make(argv[1]);
    if (p->status != 0) { printf("status %d\n", (int)p->status); return 1; }
    for (int i = 2; i + 1 < argc; i += 2) {
        printf("%s: ", argv[i + 1]);
        show(eva_get(p, argv[i], argv[i + 1]));
        printf("\n");
    }
    return 0;
}
