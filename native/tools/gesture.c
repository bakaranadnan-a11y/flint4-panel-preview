#define _POSIX_C_SOURCE 200809L
#include <errno.h>
#include <fcntl.h>
#include <linux/input.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/ioctl.h>
#include <sys/wait.h>
#include <time.h>
#include <unistd.h>

enum {
    WIDTH = 320,
    HEIGHT = 240,
    EDGE_HEIGHT = 45,
    CORNER_WIDTH = 48,
    MIN_TRAVEL = 88,
    MAX_DRIFT = 65,
    MIN_MS = 65,
    MAX_MS = 1800,
    FIRST_POSITION_MS = 85
};

struct gesture {
    bool pressed;
    int direction;
    bool awaiting_position;
    int x_start;
    int y_start;
    int64_t start;
};

static int edge_direction(int x, int y)
{
    if (x < CORNER_WIDTH || x >= WIDTH - CORNER_WIDTH)
        return 0;
    if (y < EDGE_HEIGHT)
        return 1;
    if (y >= HEIGHT - EDGE_HEIGHT)
        return -1;
    return 0;
}

static bool frame(struct gesture *g, int x, int y, bool pressed, int64_t ms)
{
    bool accepted = false;
    if (pressed && !g->pressed) {
        g->direction = edge_direction(x, y);
        g->awaiting_position = true;
        g->x_start = x;
        g->y_start = y;
        g->start = ms;
    } else {
        int64_t age = ms - g->start;
        if (!pressed || age < 0 || age > FIRST_POSITION_MS) {
            g->awaiting_position = false;
        } else if (g->awaiting_position) {
            int edge = edge_direction(x, y);
            /* A first report can still contain the preceding touch point. */
            if (edge && edge != g->direction) {
                g->direction = edge;
                g->x_start = x;
                g->y_start = y;
                g->awaiting_position = false;
            } else if (g->direction && abs(y - g->y_start) > 15) {
                g->awaiting_position = false;
            }
        }
        if (g->direction) {
            if (abs(x - g->x_start) > MAX_DRIFT || age < 0 || age > MAX_MS) {
                g->direction = 0;
                g->awaiting_position = false;
            }
            if (!pressed) {
                accepted = age >= MIN_MS && g->direction * (y - g->y_start) >= MIN_TRAVEL;
                g->direction = 0;
            }
        }
    }
    g->pressed = pressed;
    return accepted;
}

static int self_test(void)
{
    static const struct {
        int x1, y1, x2, y2, x3, y3, duration;
        bool expect;
    } cases[] = {
        {160, 235, 165, 175, 170, 118, 370, true},  /* Edge swipe */
        {160, 110, 160, 55, 160, 0, 340, false},   /* List scroll */
        {160, 190, 160, 110, 160, 15, 340, false}, /* Above bottom strip */
        {160, 205, 165, 155, 175, 107, 290, true},  /* Starts a little above the edge */
        {180, 234, 101, 227, 40, 231, 320, false}, /* Horizontal page swipe */
        {170, 234, 173, 228, 170, 234, 180, false},/* Tap */
        {160, 80, 160, 155, 160, 234, 400, false}, /* Starts below top strip */
        {160, 12, 160, 120, 160, 235, 400, true},  /* Top-to-bottom gesture */
        {160, 223, 159, 18, 158, 206, 140, true},  /* Stale starting point at opposite edge */
        {160, 26, 160, 89, 160, 27, 410, false},  /* Returns to starting point */
        {150, 5, 143, 117, 137, 236, 1158, true}, /* Measured on the Flint 4 */
        {160, 239, 160, 180, 160, 115, 1900, false},/* Long hold */
        {157, 231, 158, 176, 158, 114, 85, true},  /* Brisk deliberate swipe */
        {157, 231, 158, 176, 158, 114, 45, false}, /* Too fast */
        {160, 156, 159, 221, 155, 112, 145, true}, /* First position arrives late */
        {160, 105, 158, 232, 156, 72, 370, false}, /* Down then up as one gesture */
        {160, 237, 90, 185, 160, 108, 380, false}, /* Horizontal detour */
        {10, 237, 10, 185, 10, 108, 380, false},   /* Bottom corner */
    };
    for (size_t i = 0; i < sizeof(cases) / sizeof(*cases); i++) {
        struct gesture g = {0};
        int duration = cases[i].duration;
        if (frame(&g, cases[i].x1, cases[i].y1, true, 0) ||
            frame(&g, cases[i].x2, cases[i].y2, true, duration / 2) ||
            frame(&g, cases[i].x3, cases[i].y3, false, duration) != cases[i].expect ||
            frame(&g, cases[i].x3, cases[i].y3, false, duration + 1)) {
            fprintf(stderr, "Wischtest %zu fehlgeschlagen\n", i + 1);
            return 1;
        }
    }

    struct gesture held = { .pressed = true };
    if (frame(&held, 160, 239, true, 100) || frame(&held, 160, 109, false, 450))
        return 1;

    puts("Wischtests bestanden");
    return 0;
}

static int64_t now_ms(void)
{
    struct timespec ts;
    if (clock_gettime(CLOCK_MONOTONIC, &ts) < 0)
        return -1;
    return (int64_t)ts.tv_sec * 1000 + ts.tv_nsec / 1000000;
}

static bool touchscreen(int fd)
{
    char name[96] = {0};
    struct input_absinfo axis_x, axis_y;
    return ioctl(fd, EVIOCGNAME(sizeof(name) - 1), name) >= 0 &&
           strcmp(name, "Hynitron CST353X Touchscreen") == 0 &&
           ioctl(fd, EVIOCGABS(ABS_X), &axis_x) == 0 &&
           ioctl(fd, EVIOCGABS(ABS_Y), &axis_y) == 0 &&
           axis_x.minimum == 0 && axis_x.maximum == HEIGHT - 1 &&
           axis_y.minimum == 0 && axis_y.maximum == WIDTH - 1;
}

static bool read_position(int fd, int *x, int *y, bool *pressed)
{
    struct input_absinfo axis_x, axis_y;
    unsigned char keys[KEY_MAX / 8 + 1] = {0};
    if (ioctl(fd, EVIOCGABS(ABS_X), &axis_x) < 0 ||
        ioctl(fd, EVIOCGABS(ABS_Y), &axis_y) < 0 ||
        ioctl(fd, EVIOCGKEY(sizeof(keys)), keys) < 0)
        return false;

    /* With the panel upright, raw X is vertical and raw Y is horizontal. */
    *x = axis_y.value;
    *y = axis_x.value;
    *pressed = (keys[BTN_TOUCH / 8] & (1U << (BTN_TOUCH % 8))) != 0;
    return true;
}

static void toggle(void)
{
    pid_t child = fork();
    if (child < 0) {
        perror("Displaywechsel starten");
        return;
    }
    if (child == 0) {
        execl("/usr/sbin/flint4-display", "flint4-display", "toggle", (char *)NULL);
        _exit(127);
    }
    int status;
    pid_t result;
    do {
        result = waitpid(child, &status, 0);
    } while (result < 0 && errno == EINTR);
    if (result != child || !WIFEXITED(status) || WEXITSTATUS(status) != 0)
        fputs("Displaywechsel fehlgeschlagen\n", stderr);
}

static int observe(int fd, bool dry_run)
{
    struct gesture g = {0};
    int x, y;
    bool pressed;
    if (!read_position(fd, &x, &y, &pressed)) {
        perror("Touchscreenposition lesen");
        return 1;
    }
    g.pressed = pressed;
    bool dropped = false;
    int64_t accept_after = now_ms();

    for (;;) {
        struct input_event events[32];
        ssize_t bytes = read(fd, events, sizeof(events));
        if (bytes < 0 && errno == EINTR)
            continue;
        if (bytes <= 0 || bytes % sizeof(*events) != 0) {
            fputs("Touchscreen-Ereignisse fehlen\n", stderr);
            return 1;
        }
        for (size_t i = 0; i < (size_t)bytes / sizeof(*events); i++) {
            const struct input_event *ev = &events[i];
            if (ev->type == EV_SYN && ev->code == SYN_DROPPED) {
                dropped = true;
                g.direction = 0;
                g.awaiting_position = false;
            } else if (ev->type == EV_SYN && ev->code == SYN_REPORT) {
                if (dropped) {
                    if (!read_position(fd, &x, &y, &pressed))
                        return 1;
                    g.pressed = pressed;
                    dropped = false;
                    continue;
                }
                int64_t stamp = (int64_t)ev->time.tv_sec * 1000 + ev->time.tv_usec / 1000;
                if (stamp < accept_after) {
                    g.pressed = pressed;
                    g.direction = 0;
                    g.awaiting_position = false;
                    continue;
                }
                if (frame(&g, x, y, pressed, stamp)) {
                    printf("Wischgeste erkannt (%s)\n",
                           y < g.y_start ? "unten nach oben" : "oben nach unten");
                    if (dry_run)
                        return 0;
                    toggle();
                    /* Ignore queued touches from the handoff, but
                       accept a fresh gesture as soon as the display is ready. */
                    accept_after = now_ms();
                }
            } else if (!dropped && ev->type == EV_ABS) {
                if (ev->code == ABS_X) y = ev->value;
                if (ev->code == ABS_Y) x = ev->value;
            } else if (!dropped && ev->type == EV_KEY && ev->code == BTN_TOUCH) {
                pressed = ev->value > 0;
            }
        }
    }
}

int main(int argc, char **argv)
{
    if (argc == 2 && strcmp(argv[1], "--self-test") == 0)
        return self_test();

    bool check = argc == 3 && strcmp(argv[2], "--check") == 0;
    bool dry_run = argc == 3 && strcmp(argv[2], "--dry-run") == 0;
    if ((argc != 2 && !check && !dry_run) || strncmp(argv[1], "/dev/input/event", 16) != 0) {
        fputs("Aufruf: flint4-panel-gesture /dev/input/eventN [--check|--dry-run]\n", stderr);
        return 2;
    }

    int fd = open(argv[1], O_RDONLY | O_CLOEXEC | O_NOFOLLOW);
    if (fd < 0) {
        perror("Touchscreen öffnen");
        return 1;
    }
    int clock = CLOCK_MONOTONIC;
    if (!touchscreen(fd) || ioctl(fd, EVIOCSCLOCKID, &clock) < 0) {
        fputs("Touchscreen passt nicht zur Wischsteuerung\n", stderr);
        return 1;
    }
    setvbuf(stdout, NULL, _IOLBF, 0);
    puts("Wischsteuerung bereit");
    return check ? 0 : observe(fd, dry_run);
}
