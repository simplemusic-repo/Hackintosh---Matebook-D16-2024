// OpenGL-Test fuer macOS: erzeugt wie Minecraft einen OpenGL-3.2-Core-Kontext und zeigt Treiber/Version.
#include <OpenGL/OpenGL.h>
#include <OpenGL/gl.h>
#include <stdio.h>

static int try_ctx(int accelerated) {
    CGLPixelFormatAttribute attrs[8]; int i = 0;
    attrs[i++] = kCGLPFAOpenGLProfile;
    attrs[i++] = (CGLPixelFormatAttribute)kCGLOGLPVersion_3_2_Core;
    if (accelerated) attrs[i++] = kCGLPFAAccelerated;
    attrs[i++] = kCGLPFAColorSize;
    attrs[i++] = (CGLPixelFormatAttribute)24;
    attrs[i++] = (CGLPixelFormatAttribute)0;
    CGLPixelFormatObj pix = NULL; GLint n = 0;
    printf("[%s] CGLChoosePixelFormat ...\n", accelerated ? "beschleunigt" : "beliebig");
    fflush(stdout);
    CGLError e = CGLChoosePixelFormat(attrs, &pix, &n);
    printf("    -> %s (Formate: %d)\n", CGLErrorString(e), (int)n);
    if (e != kCGLNoError || !pix) return 1;
    CGLContextObj ctx = NULL;
    printf("    CGLCreateContext ...\n"); fflush(stdout);
    e = CGLCreateContext(pix, NULL, &ctx);
    printf("    -> %s\n", CGLErrorString(e));
    CGLDestroyPixelFormat(pix);
    if (e != kCGLNoError || !ctx) return 2;
    CGLSetCurrentContext(ctx);
    printf("    GL_VENDOR   : %s\n", (const char *)glGetString(GL_VENDOR));
    printf("    GL_RENDERER : %s\n", (const char *)glGetString(GL_RENDERER));
    printf("    GL_VERSION  : %s\n", (const char *)glGetString(GL_VERSION));
    printf("    GLSL        : %s\n", (const char *)glGetString(GL_SHADING_LANGUAGE_VERSION));
    CGLSetCurrentContext(NULL);
    CGLDestroyContext(ctx);
    return 0;
}

int main(void) {
    int a = try_ctx(1);
    printf("Ergebnis beschleunigt: %d (0 = OK)\n\n", a);
    int b = try_ctx(0);
    printf("Ergebnis beliebig    : %d (0 = OK)\n", b);
    return 0;
}
