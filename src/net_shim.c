/*
 * net_shim.c - thin POSIX socket shim for Laravel Fortran.
 *
 * Hides sockaddr_in layout, htons endianness and struct padding
 * differences between Bionic (Termux/Android) and glibc behind five
 * plain C functions that are trivial to call from Fortran via bind(C).
 */

#include <netinet/in.h>
#include <sys/socket.h>
#include <unistd.h>
#include <stdint.h>
#include <string.h>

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
    if (listen(fd, 16) < 0) {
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
        n = send(fd, buf + total, (size_t)(len - total), 0);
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
