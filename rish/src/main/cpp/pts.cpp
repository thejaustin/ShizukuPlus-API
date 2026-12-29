#include <jni.h>
#include <unistd.h>
#include <termios.h>
#include <fcntl.h>
#include <cstdlib>
#include <android/log.h>
#include <pthread.h>
#include <sys/sendfile.h>
#include <poll.h>
#include <functional>
#include "logging.h"

int make_tty_raw(int fd, termios &old_termios) {
    struct termios termios{};

    if (tcgetattr(fd, &termios) < 0) {
        PLOGE("tcgetattr");
        return -1;
    }

    old_termios = termios;

    cfmakeraw(&termios);

    if (tcsetattr(fd, TCSANOW, &termios) < 0) {
        PLOGE("tcsetattr");
        return -1;
    }
    return 0;
}

int restore_fd(int fd, const termios &old_termios) {
    if (tcsetattr(fd, TCSANOW, &old_termios) < 0) {
        PLOGE("tcsetattr");
        return -1;
    }
    return 0;
}

static int write_full(int fd, const void *buf, size_t count) {
    while (count > 0) {
        ssize_t size = write(fd, buf, count < SSIZE_MAX ? count : SSIZE_MAX);
        if (size <= 0) {
            if (errno == EINTR)
                continue;
            else
                return -1;
        }
        buf = (const void *) ((uintptr_t) buf + size);
        count -= size;
    }
    return 0;
}

struct transfer_thread_data {
    int in;
    int out;
    bool close_in;
    bool close_out;
    std::function<void()> function;
    std::function<void()> reader_gone;
};

// Waits until there is something to read. Returns false once nobody can read `out` any more: a pipe
// reports POLLERR as soon as its last reader is closed, even if nothing is ever written to it.
static bool wait_for_input(int in, int out) {
    pollfd fds[2]{{in, POLLIN, 0}, {out, 0, 0}};
    if (TEMP_FAILURE_RETRY(poll(fds, 2, -1)) == -1) {
        PLOGE("poll");
        return true; // let read() decide
    }
    return (fds[1].revents & POLLERR) == 0;
}

void transfer(int in, int out, bool close_in, bool close_out,
              const std::function<void()> &function, const std::function<void()> &reader_gone) {
    char buf[8192];
    int len;
    bool gone = false;
    while (true) {
        if (reader_gone && !wait_for_input(in, out)) {
            gone = true;
            break;
        }
        if ((len = TEMP_FAILURE_RETRY(read(in, buf, 8192))) <= 0) break;
        if (write_full(out, buf, len) == -1) {
            //PLOGE("write");
            gone = true;
            break;
        }
    }
    //PLOGE("read");

    if (close_in) close(in);
    if (close_out) close(out);
    if (gone && reader_gone) reader_gone();
    else if (function) function();
}

static void *transfer_thread(void *_data) {
    auto data = (transfer_thread_data *) _data;
    transfer(data->in, data->out, data->close_in, data->close_out, data->function, data->reader_gone);
    delete data;
    return nullptr;
}

void transfer_async(int in, int out, const std::function<void()> &function, bool close_in, bool close_out,
                    const std::function<void()> &reader_gone) {
    pthread_t pthread;
    auto *data = new transfer_thread_data{in, out, close_in, close_out, function, reader_gone};
    pthread_create(&pthread, nullptr, transfer_thread, data);
}

int open_ptmx() {
    int fd = open("/dev/ptmx", O_RDWR);
    if (fd == -1) {
        return -1;
    }

    if (grantpt(fd) == -1) {
        PLOGE("grantpt");
        close(fd);
        return -1;
    }

    if (unlockpt(fd) == -1) {
        PLOGE("unlockpt");
        close(fd);
        return -1;
    }

    return fd;
}
