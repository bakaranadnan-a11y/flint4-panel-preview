#define _GNU_SOURCE
#include <errno.h>
#include <poll.h>
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <sys/stat.h>
#include <sys/syscall.h>
#include <sys/types.h>
#include <sys/wait.h>
#include <unistd.h>

static int stop_service(void)
{
    pid_t child = fork();
    if (child < 0)
        return -1;
    if (child == 0) {
        execl("/etc/init.d/gl_screen", "gl_screen", "stop", (char *)NULL);
        _exit(127);
    }
    int status;
    pid_t result;
    do {
        result = waitpid(child, &status, 0);
    } while (result < 0 && errno == EINTR);
    return result == child && WIFEXITED(status) && WEXITSTATUS(status) == 0 ? 0 : -1;
}

int main(int argc, char **argv)
{
    if (argc != 2 || geteuid() != 0)
        return 2;
    char *tail;
    errno = 0;
    long value = strtol(argv[1], &tail, 10);
    if (errno || *tail || value <= 1 || value != (pid_t)value)
        return 2;

    pid_t pid = (pid_t)value;
    int fd = (int)syscall(SYS_pidfd_open, pid, 0);
    if (fd < 0)
        return 1;

    char exe[64];
    struct stat actual, expected;
    snprintf(exe, sizeof(exe), "/proc/%ld/exe", value);
    if (stat(exe, &actual) < 0 || stat("/usr/bin/gl_screen", &expected) < 0 ||
        actual.st_ino != expected.st_ino || actual.st_dev != expected.st_dev)
        return 1;

    /* procd sends SIGTERM and disables respawn before its own timeout.
       After the grace period only this captured display process can be signalled. */
    if (stop_service() < 0)
        return 1;
    struct pollfd process = { .fd = fd, .events = POLLIN };
    int ready;
    do {
        ready = poll(&process, 1, 750);
    } while (ready < 0 && errno == EINTR);
    if (ready > 0)
        return 0;
    if (ready < 0)
        return 1;
    if (syscall(SYS_pidfd_send_signal, fd, SIGKILL, NULL, 0) < 0 && errno != ESRCH)
        return 1;
    return 0;
}
