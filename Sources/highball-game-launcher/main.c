#include <dlfcn.h>
#include <spawn.h>
#include <stdbool.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

extern char **environ;
typedef int (*disclaim_fn)(posix_spawnattr_t *, bool);

int main(int argc, char **argv) {
    if (argc < 3) { fputs("Missing game loader or executable\n", stderr); return 64; }
    disclaim_fn disclaim = (disclaim_fn)dlsym(RTLD_DEFAULT, "responsibility_spawnattrs_setdisclaim");
    if (!disclaim) { fputs("macOS game responsibility API is unavailable\n", stderr); return 69; }
    posix_spawnattr_t attr;
    int error = posix_spawnattr_init(&attr);
    if (error) return error;
    error = posix_spawnattr_setflags(&attr, POSIX_SPAWN_SETEXEC);
    if (!error) error = disclaim(&attr, true);
    if (!error && setenv("WINELOADER", argv[1], 1)) error = 71;
    if (!error) error = posix_spawn(NULL, argv[1], NULL, &attr, argv + 1, environ);
    posix_spawnattr_destroy(&attr);
    fprintf(stderr, "Cannot start named game loader: %s\n", strerror(error));
    return error ? error : 71;
}
