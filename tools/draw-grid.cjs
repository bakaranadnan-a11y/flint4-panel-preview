const fs = require('node:fs');
const { PNG } = require('pngjs');

const width = 320;
const height = 240;
const bg = [21, 23, 26];
const dot = [138, 144, 153];
const step = 18;
const image = new PNG({ width, height });

for (let y = 0; y < height; y++) {
    for (let x = 0; x < width; x++) {
        const pixel = (y * width + x) * 4;
        const radialDistance = Math.hypot((x + 8) % step - 9, (y + 8) % step - 9);
        const weight = Math.max(0, 1 - y / (height * 0.94)) *
            (radialDistance === 0 ? 0.27 : radialDistance === 1 ? 0.10 : 0);
        for (let channel = 0; channel < 3; channel++) {
            image.data[pixel + channel] = Math.round(bg[channel] * (1 - weight) + dot[channel] * weight);
        }
        image.data[pixel + 3] = 255;
    }
}
fs.writeFileSync(process.argv[2], PNG.sync.write(image, { colorType: 2 }));
