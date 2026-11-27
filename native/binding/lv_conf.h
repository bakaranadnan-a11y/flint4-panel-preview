/* SPDX-License-Identifier: MIT */
#ifndef LV_CONF_H
#define LV_CONF_H

#define LV_COLOR_DEPTH 16
#define LV_USE_STDLIB_MALLOC LV_STDLIB_CLIB
#define LV_USE_LODEPNG 1
#define LV_USE_FS_MEMFS 1
#define LV_FS_MEMFS_LETTER 'M'
#define LV_USE_QRCODE 1
#define LV_USE_SNAPSHOT 1
#define LV_DRAW_BUF_STRIDE_ALIGN 1

#ifdef __linux__
#define LV_USE_EVDEV 1
#endif

#endif
