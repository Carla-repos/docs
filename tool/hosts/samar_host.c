// samar_host Sake runner [name value]...
extern void *__samar_load(char *file);
extern void __samar_push_arg(void *state, char *name, char *value);
extern void __samar_call_runner(void *state, char *runner);
int main(int c, char **v) {
    if (c < 3) return 2;
    void *s = __samar_load(v[1]);
    for (int i = 3; i + 1 < c; i += 2) __samar_push_arg(s, v[i], v[i + 1]);
    __samar_call_runner(s, v[2]);
    return 0;
}
