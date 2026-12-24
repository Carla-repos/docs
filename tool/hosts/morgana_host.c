// morgana_host file.morg target_dir extensor sake [extra] [format] [libs]
extern void __morgana_build(char *file, char *target, char *extensor, char *sake, char *extra, char *format, char *libs);
int main(int c, char **v) {
    if (c < 5) return 2;
    __morgana_build(v[1], v[2], v[3], v[4], c > 5 ? v[5] : "", c > 6 ? v[6] : "native-bin", c > 7 ? v[7] : "");
    return 0;
}
