#include <lean/lean.h>
#include <stdbool.h>
#include <stdint.h>
#include "stdio.h"
#include "../Include/raylib.h"

extern lean_object* make_vec2(double x, double y);

Font osFont;
bool isFontLoaded = false;

Color get_color(uint32_t c) {
    uint8_t r = (c >> 24) & 0xFFu;
    uint8_t g = (c >> 16) & 0xFFu;
    uint8_t b = (c >> 8) & 0xFFu;
    uint8_t a = c & 0xFFu;
    Color color = {.r=r, .g=g, .b=b, .a=a};
    return color;
}

lean_obj_res raylib_InitWindow(uint32_t width, uint32_t height, b_lean_obj_arg title) {
    char const *title_cstr = lean_string_cstr(title);
    SetConfigFlags(FLAG_WINDOW_RESIZABLE);
    InitWindow(width, height, title_cstr);
    return lean_io_result_mk_ok(lean_box(0));
}

lean_obj_res raylib_SetTargetFPS(int64_t fps) {
    SetTargetFPS(fps);
    return lean_io_result_mk_ok(lean_box(0));
}

lean_obj_res raylib_WindowShouldClose() {
    bool res = WindowShouldClose();
    return lean_io_result_mk_ok(lean_box(res));
}

lean_obj_res raylib_BeginDrawing() {
    BeginDrawing();
    return lean_io_result_mk_ok(lean_box(0));
}

lean_obj_res raylib_EndDrawing() {
    EndDrawing();
    return lean_io_result_mk_ok(lean_box(0));
}
lean_obj_res raylib_ClearBackground(uint32_t color) {
    Color c = get_color(color);
    ClearBackground(c);
    return lean_io_result_mk_ok(lean_box(0));
}

lean_obj_res raylib_CloseWindow() {
    CloseWindow();
    return lean_io_result_mk_ok(lean_box(0));
}

lean_obj_res raylib_DrawRectangleGeneric(
    double x,
    double y,
    double w,
    double h,
    uint32_t color
) {
    DrawRectangleRec((Rectangle) {.x = x, .y = y, .width = w, .height = h}, get_color(color));
    return lean_io_result_mk_ok(lean_box(0));
}

lean_obj_res raylib_DrawTextEx(
    b_lean_obj_arg text,
    double px,
    double py,
    double fontSize,
    double spacing,
    uint32_t color
) {
    if (!isFontLoaded) {
        osFont = LoadFontEx("C:/Windows/Fonts/Consola.ttf", 32, NULL, 0);
        isFontLoaded = true;
    }
    char const *textV = lean_string_cstr(text);
    DrawTextEx(osFont, 
        textV, 
        (Vector2) {.x = px, .y = py}, 
        fontSize, 
        spacing, 
        get_color(color)
    );
    return lean_io_result_mk_ok(lean_box(0));
}

lean_obj_res raylib_GetMousePosition() {
    Vector2 v2 = GetMousePosition();
    lean_object* o = make_vec2(v2.x, v2.y);
    return lean_io_result_mk_ok(o);
}

lean_obj_res raylib_GetScreenSize() {
    lean_object* o = make_vec2(GetScreenWidth(), GetScreenHeight());
    return lean_io_result_mk_ok(o);
}