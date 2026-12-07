/*
 *  av-quit.h     quitting cleanly for cacafire and cacademo (Asciiverse)
 *
 *  Ctrl+C from outside, SIGTERM, SIGHUP and SIGQUIT set a flag that the
 *  main loop checks, so the program leaves through caca_free_display() and
 *  the terminal is put back. av_tty_gone() notices a terminal that has gone
 *  away (its window closed, tmux killed): reading it reports a hang-up.
 *
 *  This file is free software, under the same terms as the program that
 *  includes it.
 */

#ifndef AV_QUIT_H
#define AV_QUIT_H

#include <signal.h>

#if !defined _WIN32
#   include <poll.h>
#   include <unistd.h>
#endif

static volatile sig_atomic_t av_quit_requested = 0;

static void av_quit_handler(int sig)
{
    (void)sig;
    av_quit_requested = 1;
}

/* Call before caca_create_display(): ncurses leaves handlers that are
 * already set alone, so these stay ours. */
static void av_quit_install(void)
{
    signal(SIGINT, av_quit_handler);
    signal(SIGTERM, av_quit_handler);
#if !defined _WIN32
    signal(SIGHUP, av_quit_handler);
    signal(SIGQUIT, av_quit_handler);
    /* Writing to a terminal that has gone away must not kill us before
     * the loop sees it. */
    signal(SIGPIPE, SIG_IGN);
#endif
}

/* 1 when stdin, the terminal, has hung up or been closed. */
static int av_tty_gone(void)
{
#if !defined _WIN32
    struct pollfd pfd;
    pfd.fd = 0;
    pfd.events = POLLIN;
    pfd.revents = 0;
    if(poll(&pfd, 1, 0) > 0 && (pfd.revents & (POLLHUP | POLLERR | POLLNVAL)))
        return 1;
#endif
    return 0;
}

static int av_should_quit(void)
{
    return av_quit_requested || av_tty_gone();
}

#endif
