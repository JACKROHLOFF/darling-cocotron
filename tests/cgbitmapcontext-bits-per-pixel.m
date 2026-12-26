// Copyright (C) 2026 Lubos Dolezel
//
// CGBitmapContextGetBitsPerPixel counts the skipped component of a pixel, and agrees with the image made of the context and with the pixel formats
// that "Quartz 2D Programming Guide" lists as supported (RGB: 32 bits per pixel, 8 per component, kCGImageAlphaNoneSkipFirst...).
// Build: clang -framework CoreGraphics cgbitmapcontext-bits-per-pixel.m
#include <CoreGraphics/CoreGraphics.h>
#include <stdio.h>

int main(void) {
    static const struct { const char *name; int gray; CGBitmapInfo info; size_t bits; } formats[] = {
        {"skip first", 0, kCGImageAlphaNoneSkipFirst, 32},
        {"skip first, little", 0, kCGImageAlphaNoneSkipFirst | kCGBitmapByteOrder32Little, 32},
        {"skip last", 0, kCGImageAlphaNoneSkipLast, 32},
        {"premultiplied first", 0, kCGImageAlphaPremultipliedFirst, 32},
        {"premultiplied last", 0, kCGImageAlphaPremultipliedLast, 32},
        {"gray", 1, kCGImageAlphaNone, 8},
    };
    int failures = 0;
    for (size_t i = 0; i < sizeof(formats) / sizeof(formats[0]); i++) {
        CGColorSpaceRef space = formats[i].gray ? CGColorSpaceCreateDeviceGray() : CGColorSpaceCreateDeviceRGB();
        CGContextRef context = CGBitmapContextCreate(NULL, 16, 4, 8, 0, space, formats[i].info);
        CGImageRef image = CGBitmapContextCreateImage(context);
        size_t bits = CGBitmapContextGetBitsPerPixel(context), ofImage = CGImageGetBitsPerPixel(image);
        printf("%s: %zu, the image %zu\n", formats[i].name, bits, ofImage);
        if (bits != formats[i].bits || ofImage != bits)
            failures++;
        CGImageRelease(image);
        CGContextRelease(context);
        CGColorSpaceRelease(space);
    }
    if (failures == 0)
        printf("PASS cgbitmapcontext-bits-per-pixel\n");
    return failures != 0;
}
