// SPDX-License-Identifier: GPL-3.0-or-later
#pragma once

#include <fcntl.h>
#include <stdio.h>
#include <sys/stat.h>
#include <unistd.h>

// These services run as root. Never follow a link placed at a diagnostic path.
static inline FILE* iauth_open_log(const char* path) {
  int fd = open(path, O_WRONLY | O_CREAT | O_APPEND | O_NOFOLLOW, 0600);
  if (fd < 0) return NULL;
  struct stat st;
  if (fstat(fd, &st) != 0 || !S_ISREG(st.st_mode) || fchmod(fd, 0600) != 0) {
    close(fd);
    return NULL;
  }
  FILE* fp = fdopen(fd, "a");
  if (!fp) close(fd);
  return fp;
}
