/*
 * lf_core.c - minimal POSIX runtime for Laravel Fortran.
 *
 * Self-contained bind(C) surface for networking and filesystem
 * primitives. No shell is ever spawned: directory creation uses
 * mkdir(2), file removal uses unlink(2).
 */

#include <netinet/in.h>
#include <sys/socket.h>
#include <sys/stat.h>
#include <sys/types.h>
#include <unistd.h>
#include <stdint.h>
#include <string.h>
#include <errno.h>

#ifndef MSG_NOSIGNAL
#define MSG_NOSIGNAL 0
#endif

int lf_listen(int port)
{
    int fd, one = 1;
    struct sockaddr_in addr;

    fd = socket(AF_INET, SOCK_STREAM, 0);
    if (fd < 0)
        return -1;

    setsockopt(fd, SOL_SOCKET, SO_REUSEADDR, &one, sizeof(one));

    memset(&addr, 0, sizeof(addr));
    addr.sin_family = AF_INET;
    addr.sin_addr.s_addr = htonl(INADDR_ANY);
    addr.sin_port = htons((uint16_t)port);

    if (bind(fd, (struct sockaddr *)&addr, sizeof(addr)) < 0) {
        close(fd);
        return -1;
    }
    if (listen(fd, 64) < 0) {
        close(fd);
        return -1;
    }
    return fd;
}

int lf_accept(int listen_fd)
{
    struct sockaddr_in peer;
    socklen_t len = sizeof(peer);

    return accept(listen_fd, (struct sockaddr *)&peer, &len);
}

long lf_recv(int fd, char *buf, long maxlen)
{
    return (long)recv(fd, buf, (size_t)maxlen, 0);
}

long lf_send(int fd, const char *buf, long len)
{
    long total = 0;
    ssize_t n;

    while (total < len) {
        n = send(fd, buf + total, (size_t)(len - total), MSG_NOSIGNAL);
        if (n <= 0)
            return -1;
        total += (long)n;
    }
    return total;
}

void lf_close(int fd)
{
    close(fd);
}

int lf_mkdir_p(const char *path)
{
    char copy[4096];
    size_t i, len;

    if (path == NULL || path[0] == '\0')
        return -1;

    len = strlen(path);
    if (len >= sizeof(copy))
        return -1;
    memcpy(copy, path, len + 1);

    for (i = 1; i <= len; i++) {
        if (copy[i] == '/' || copy[i] == '\0') {
            char saved = copy[i];
            copy[i] = '\0';
            if (mkdir(copy, 0755) != 0 && errno != EEXIST)
                return -1;
            copy[i] = saved;
        }
    }
    return 0;
}

int lf_unlink(const char *path)
{
    if (path == NULL || path[0] == '\0')
        return -1;
    if (unlink(path) != 0 && errno != ENOENT)
        return -1;
    return 0;
}
