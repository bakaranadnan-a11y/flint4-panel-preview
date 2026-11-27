/* SPDX-License-Identifier: GPL-2.0-only */
#ifndef PANEL_FB_H
#define PANEL_FB_H

#include "lvgl.h"

lv_display_t *panel_fb_open(bool simulated, lv_display_rotation_t rotation);
bool panel_fb_ok(void);
bool panel_fb_dump(const char *path);

#endif
