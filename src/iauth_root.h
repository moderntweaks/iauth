// SPDX-License-Identifier: GPL-3.0-or-later
// Locate this package from the image containing the caller. RootHide has a
// randomized jbroot; system processes do not inherit its shell's path view.
#pragma once

#include <dlfcn.h>
#include <pthread.h>
#include <stddef.h>
#include <stdio.h>
#include <string.h>

static char iauth_root_buf[1024];
static pthread_once_t iauth_root_once = PTHREAD_ONCE_INIT;

static void iauth_find_root(void) {
  Dl_info info;
  memset(&info, 0, sizeof info);
  if (dladdr((const void *)&iauth_find_root, &info) && info.dli_fname) {
    const char *usr = strstr(info.dli_fname, "/usr/");
    if (usr) {
      size_t n = (size_t)(usr - info.dli_fname);
      if (n > 0 && n < sizeof iauth_root_buf) {
        memcpy(iauth_root_buf, info.dli_fname, n);
        iauth_root_buf[n] = 0;
        return;
      }
    }
  }
  snprintf(iauth_root_buf, sizeof iauth_root_buf, "/var/jb");
}

static const char *iauth_root(void) {
  pthread_once(&iauth_root_once, iauth_find_root);
  return iauth_root_buf;
}

static inline void iauth_path(char *out, size_t size, const char *relative) {
  snprintf(out, size, "%s%s", iauth_root(), relative);
}

#ifdef __cplusplus
#include <string>
namespace iauth {
static inline std::string path(const char *relative) {
  return std::string(iauth_root()) + relative;
}
}
#endif
