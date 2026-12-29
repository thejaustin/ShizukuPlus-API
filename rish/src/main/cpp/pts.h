#ifndef PTS_H
#define PTS_H

#include <functional>

#define ATTY_IN    (1 << 0)
#define ATTY_OUT   (1 << 1)
#define ATTY_ERR   (1 << 2)
#define ATTY_ALL   (ATTY_IN | ATTY_OUT | ATTY_ERR)

int make_tty_raw(int fd, termios &old_termios);

int restore_fd(int fd, const termios &old_termios);

// function runs when the transfer ends. With reader_gone, the transfer also ends as soon as the reader of
// `out` is closed, and reader_gone runs instead of function.
void transfer_async(int in, int out, const std::function<void()> &function = nullptr, bool close_in = true, bool close_out = true,
                    const std::function<void()> &reader_gone = nullptr);

int open_ptmx();

#endif //PTS_H
