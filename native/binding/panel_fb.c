/* SPDX-License-Identifier: GPL-2.0-only */
#define _POSIX_C_SOURCE 200809L
#include "panel_fb.h"

#include <errno.h>
#include <fcntl.h>
#include <stdio.h>
#include <string.h>
#include <unistd.h>

#ifdef __linux__
#include <linux/fb.h>
#include <sys/file.h>
#include <sys/ioctl.h>
#include <sys/stat.h>
#endif

enum { FB_WIDTH = 240, FB_HEIGHT = 320, DRAW_ROWS = 24 };

static struct {
	int fd;
	int error;
	bool simulated;
	bool presented;
	_Alignas(16) uint16_t draw[FB_HEIGHT * DRAW_ROWS];
	_Alignas(16) uint16_t rotated[FB_HEIGHT * DRAW_ROWS];
	uint16_t frame[FB_WIDTH * FB_HEIGHT];
} output = { .fd = -1 };

static int framebuffer_open(void)
{
#ifdef __linux__
	struct fb_fix_screeninfo fixed;
	struct fb_var_screeninfo variable;
	struct stat device;
	int fd = open("/dev/fb0", O_WRONLY | O_CLOEXEC | O_NOFOLLOW);

	if (fd < 0)
		return -1;

	if (fstat(fd, &device) < 0 || flock(fd, LOCK_EX | LOCK_NB) < 0 ||
	    ioctl(fd, FBIOGET_FSCREENINFO, &fixed) < 0 ||
	    ioctl(fd, FBIOGET_VSCREENINFO, &variable) < 0) {
		int error = errno;
		close(fd);
		errno = error;
		return -1;
	}

	/* fbtft reports nonstd=1 for RGB565. Validate the actual bit layout below. */
	if (!S_ISCHR(device.st_mode) || fixed.type != FB_TYPE_PACKED_PIXELS ||
	    fixed.visual != FB_VISUAL_TRUECOLOR ||
	    fixed.line_length != FB_WIDTH * sizeof(uint16_t) ||
	    fixed.smem_len < sizeof(output.frame) ||
	    variable.xres != FB_WIDTH || variable.yres != FB_HEIGHT ||
	    variable.xoffset || variable.yoffset || variable.grayscale || variable.nonstd > 1 ||
	    variable.bits_per_pixel != 16 || variable.red.offset != 11 || variable.red.length != 5 ||
	    variable.green.offset != 5 || variable.green.length != 6 ||
	    variable.blue.offset != 0 || variable.blue.length != 5 || variable.transp.length ||
	    variable.red.msb_right || variable.green.msb_right || variable.blue.msb_right) {
		close(fd);
		fprintf(stderr, "fb0: erwartet werden 240x320 RGB565, 480 Byte pro Zeile und Offset 0.\n");
		errno = ENOTSUP;
		return -1;
	}

	return fd;
#else
	errno = ENOTSUP;
	return -1;
#endif
}

static int present_frame(void)
{
	const uint8_t *bytes = (const uint8_t *)output.frame;
	size_t written = 0;

	while (written < sizeof(output.frame)) {
		ssize_t count = pwrite(output.fd, bytes + written, sizeof(output.frame) - written,
				       (off_t)written);

		if (count < 0 && errno == EINTR)
			continue;
		if (count <= 0)
			return count < 0 ? errno : EIO;
		written += (size_t)count;
	}

	return 0;
}

static void flush(lv_display_t *display, const lv_area_t *area, uint8_t *pixels)
{
	lv_area_t destination = *area;
	int32_t width = lv_area_get_width(area);
	int32_t height = lv_area_get_height(area);
	uint32_t source_stride = lv_draw_buf_width_to_stride(width, LV_COLOR_FORMAT_RGB565);
	uint32_t dest_stride = lv_draw_buf_width_to_stride(height, LV_COLOR_FORMAT_RGB565);

	lv_display_rotate_area(display, &destination);
	if (width <= 0 || height <= 0 || destination.x1 < 0 || destination.y1 < 0 ||
	    destination.x2 >= FB_WIDTH || destination.y2 >= FB_HEIGHT ||
	    (size_t)dest_stride * (size_t)width > sizeof(output.rotated) ||
	    (size_t)source_stride * (size_t)height > sizeof(output.draw)) {
		if (!output.error) {
			output.error = ERANGE;
			fprintf(stderr, "fb0: Ausgabe ausserhalb des Bildpuffers.\n");
		}
	}

	if (!output.error) {
		lv_draw_sw_rotate(pixels, output.rotated, width, height, source_stride, dest_stride,
				  lv_display_get_rotation(display), LV_COLOR_FORMAT_RGB565);
		for (int32_t row = 0; row < width; ++row) {
			uint16_t *dest = output.frame + (destination.y1 + row) * FB_WIDTH + destination.x1;
			const uint8_t *src = (const uint8_t *)output.rotated + row * dest_stride;
			memcpy(dest, src, (size_t)height * sizeof(*dest));
		}
		if (lv_display_flush_is_last(display)) {
			output.error = output.simulated ? 0 : present_frame();
			output.presented = !output.error;
			if (output.error)
				fprintf(stderr, "fb0: Bildausgabe fehlgeschlagen: %s\n", strerror(output.error));
		}
	}

	lv_display_flush_ready(display);
}

static void display_delete(lv_event_t *event)
{
	(void)event;
	if (output.fd >= 0) {
		close(output.fd);
		output.fd = -1;
	}
}

lv_display_t *panel_fb_open(bool simulated, lv_display_rotation_t rotation)
{
	if (!simulated) {
		output.fd = framebuffer_open();
		if (output.fd < 0) {
			perror("/dev/fb0");
			return NULL;
		}
	}

	lv_display_t *display = lv_display_create(FB_WIDTH, FB_HEIGHT);
	if (!display) {
		display_delete(NULL);
		return NULL;
	}

	output.simulated = simulated;
	lv_display_set_color_format(display, LV_COLOR_FORMAT_RGB565);
	lv_display_set_rotation(display, rotation);
	lv_display_set_buffers(display, output.draw, NULL, sizeof(output.draw), LV_DISPLAY_RENDER_MODE_PARTIAL);
	lv_display_set_flush_cb(display, flush);
	lv_display_add_event_cb(display, display_delete, LV_EVENT_DELETE, NULL);
	return display;
}

bool panel_fb_ok(void)
{
	return output.presented && !output.error;
}

bool panel_fb_dump(const char *path)
{
	if (!output.simulated || !panel_fb_ok())
		return false;

	FILE *file = fopen(path, "wb");
	if (!file)
		return false;

	bool complete = fwrite(output.frame, 1, sizeof(output.frame), file) == sizeof(output.frame);
	return fclose(file) == 0 && complete;
}
