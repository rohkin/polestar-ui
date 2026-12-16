'use strict';
// PNG in and out for tools/live.js: 8-bit RGB or RGBA, not interlaced (what the client's screenshots are).
// read -> { w, h, bpp, data } (rows top down, bpp bytes a pixel); write takes the same; crop and half cut and shrink.

const zlib = require('node:zlib');

const SIG = Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]);

function read(buf) {
	if (buf.length < 33 || !buf.subarray(0, 8).equals(SIG)) throw new Error('not a PNG');
	let w = 0, h = 0, bpp = 0, o = 8;
	const idat = [];
	while (o + 12 <= buf.length) {
		const len = buf.readUInt32BE(o), type = buf.toString('latin1', o + 4, o + 8);
		if (o + 12 + len > buf.length) throw new Error('PNG cut short');
		if (type === 'IHDR') {
			w = buf.readUInt32BE(o + 8); h = buf.readUInt32BE(o + 12);
			const depth = buf[o + 16], ctype = buf[o + 17];
			if (depth !== 8 || (ctype !== 2 && ctype !== 6) || buf[o + 20] !== 0) throw new Error(`PNG kind not read: depth ${depth}, colour type ${ctype}, interlace ${buf[o + 20]}`);
			bpp = ctype === 2 ? 3 : 4;
		} else if (type === 'IDAT') idat.push(buf.subarray(o + 8, o + 8 + len));
		else if (type === 'IEND') break;
		o += 12 + len;
	}
	const raw = zlib.inflateSync(Buffer.concat(idat));
	const stride = w * bpp, data = Buffer.allocUnsafe(stride * h);
	if (raw.length < (stride + 1) * h) throw new Error('PNG cut short');
	for (let y = 0; y < h; y++) {
		const f = raw[y * (stride + 1)], src = y * (stride + 1) + 1, dst = y * stride, up = dst - stride;
		for (let x = 0; x < stride; x++) {
			const a = x >= bpp ? data[dst + x - bpp] : 0, b = y ? data[up + x] : 0, c = x >= bpp && y ? data[up + x - bpp] : 0;
			let v = raw[src + x];
			if (f === 1) v += a;
			else if (f === 2) v += b;
			else if (f === 3) v += (a + b) >> 1;
			else if (f === 4) { const p = a + b - c, pa = Math.abs(p - a), pb = Math.abs(p - b), pc = Math.abs(p - c); v += pa <= pb && pa <= pc ? a : pb <= pc ? b : c; }
			data[dst + x] = v & 255;
		}
	}
	return { w, h, bpp, data };
}

function chunk(type, body) {
	const out = Buffer.alloc(12 + body.length);
	out.writeUInt32BE(body.length, 0);
	out.write(type, 4, 'latin1');
	body.copy(out, 8);
	out.writeUInt32BE(zlib.crc32(out.subarray(4, 8 + body.length)) >>> 0, 8 + body.length);
	return out;
}

function write(img) {
	const { w, h, bpp, data } = img, stride = w * bpp;
	const head = Buffer.alloc(13);
	head.writeUInt32BE(w, 0); head.writeUInt32BE(h, 4);
	head[8] = 8; head[9] = bpp === 3 ? 2 : 6;
	const raw = Buffer.alloc((stride + 1) * h);
	for (let y = 0; y < h; y++) data.copy(raw, y * (stride + 1) + 1, y * stride, (y + 1) * stride);
	return Buffer.concat([SIG, chunk('IHDR', head), chunk('IDAT', zlib.deflateSync(raw, { level: 6 })), chunk('IEND', Buffer.alloc(0))]);
}

// The part of img inside x, y, w, h (clamped), as RGB.
function crop(img, x, y, w, h) {
	const x0 = Math.max(0, Math.min(img.w, x)), y0 = Math.max(0, Math.min(img.h, y));
	const x1 = Math.max(x0, Math.min(img.w, x + w)), y1 = Math.max(y0, Math.min(img.h, y + h));
	const out = { w: x1 - x0, h: y1 - y0, bpp: 3, data: Buffer.allocUnsafe((x1 - x0) * (y1 - y0) * 3) };
	let o = 0;
	for (let yy = y0; yy < y1; yy++) {
		for (let xx = x0; xx < x1; xx++) {
			const i = (yy * img.w + xx) * img.bpp;
			out.data[o++] = img.data[i]; out.data[o++] = img.data[i + 1]; out.data[o++] = img.data[i + 2];
		}
	}
	return out;
}

// Half the size, each pixel the mean of four.
function half(img) {
	const w = img.w >> 1, h = img.h >> 1, b = img.bpp;
	const out = { w, h, bpp: 3, data: Buffer.allocUnsafe(w * h * 3) };
	let o = 0;
	for (let y = 0; y < h; y++) {
		for (let x = 0; x < w; x++) {
			const i = (y * 2 * img.w + x * 2) * b, j = i + img.w * b;
			for (let c = 0; c < 3; c++) out.data[o++] = (img.data[i + c] + img.data[i + b + c] + img.data[j + c] + img.data[j + b + c] + 2) >> 2;
		}
	}
	return out;
}

module.exports = { read, write, crop, half };
