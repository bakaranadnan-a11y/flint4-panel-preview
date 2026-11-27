#!/usr/bin/env python3
"""Build the private ucode LVGL module for Linux ARM64 or for a Mac preview."""

import argparse
import os
from pathlib import Path
import subprocess


parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument('mode', choices=('linux-arm64', 'mac-preview'))
parser.add_argument('output', type=Path)
parser.add_argument('--zig', default='zig', help='Zig 0.15.2 executable')
args = parser.parse_args()

source = Path(__file__).resolve().parent
output = args.output.resolve()
output.parent.mkdir(parents=True, exist_ok=True)
binding = source / 'binding'
lvgl = source / 'lvgl'
environment = os.environ.copy()

if args.mode == 'linux-arm64':
    compiler = [args.zig, 'cc', '-target', 'aarch64-linux-musl', '-mcpu=cortex_a53']
    linker = ['-shared', '-Wl,--gc-sections', '-Wl,-z,now', '-Wl,-z,relro', '-lm']
    environment.setdefault('ZIG_GLOBAL_CACHE_DIR', str(output.parent / '.zig-global'))
    environment.setdefault('ZIG_LOCAL_CACHE_DIR', str(output.parent / '.zig-local'))
else:
    compiler = ['clang']
    linker = ['-bundle', '-undefined', 'dynamic_lookup', '-Wl,-dead_strip']

flags = [
    '-std=gnu11', '-O2', '-DNDEBUG', '-fPIC', '-fdata-sections', '-ffunction-sections',
    '-Werror=implicit-function-declaration', '-DLV_CONF_INCLUDE_SIMPLE',
    '-DLV_LVGL_H_INCLUDE_SIMPLE', '-I', str(binding), '-I', str(lvgl),
    '-I', str(source / 'headers'),
]
files = sorted((lvgl / 'src').rglob('*.c')) + sorted(binding.glob('*.c'))
subprocess.run(compiler + flags + [str(file) for file in files] + linker +
               ['-o', str(output)], check=True, env=environment)
