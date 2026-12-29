#include <lean/lean.h>
#include <stdbool.h>
#include <stdint.h>
#include "stdio.h"
#include "../Include/raylib.h"

extern lean_object* make_vec2(double x, double y);

Font osFont;
bool isFontLoaded = false;

void loadDefaultFont() {
    if (isFontLoaded) { return; }
    osFont = LoadFontEx("C:/Windows/Fonts/Consola.ttf", 200, NULL, 0);
    isFontLoaded = true;
}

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
    SetConfigFlags(FLAG_WINDOW_RESIZABLE | FLAG_WINDOW_HIGHDPI);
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
    loadDefaultFont();
    char const *textV = lean_string_cstr(text);
    DrawTextEx(osFont, 
        textV, 
        (Vector2) {.x = px, .y = py}, 
        fontSize, 
        spacing, 
        get_color(color)
    );
    // DrawTextPro(Font font, const char *text, Vector2 position, Vector2 origin, float rotation, float fontSize, float spacing, Color tint)
    return lean_io_result_mk_ok(lean_box(0));
}

lean_obj_res raylib_DrawTextPro(
    b_lean_obj_arg text,
    double px,
    double py,
    double ox,
    double oy,
    double rotation, // in degrees
    double fontSize,
    double spacing,
    uint32_t color
) {
    loadDefaultFont();
    char const *textV = lean_string_cstr(text);
    DrawTextPro(osFont, 
        textV, 
        (Vector2) {.x = px, .y = py},
        (Vector2) {.x = ox, .y = oy},
        rotation, 
        fontSize, 
        spacing, 
        get_color(color)
    );
    return lean_io_result_mk_ok(lean_box(0));
}

lean_obj_res raylib_MeasureText(
    b_lean_obj_arg text,
    double fontSize,
    double spacing
) {
    loadDefaultFont();
    char const *textV = lean_string_cstr(text);
    Vector2 v = MeasureTextEx(osFont, textV, fontSize, spacing);
    return lean_io_result_mk_ok(make_vec2(v.x,v.y));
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

lean_obj_res raylib_GetMouseWheelMove() {
    float mv = GetMouseWheelMove();
    return lean_io_result_mk_ok(lean_box_float(mv));
}

lean_obj_res raylib_IsKeyReleased(uint16_t keyCode) {
    bool result = IsKeyReleased(keyCode);
    return lean_io_result_mk_ok(lean_box(result));
}

lean_obj_res raylib_IsMouseButtonReleased(uint16_t keyCode) {
    bool result = IsMouseButtonReleased(keyCode);
    return lean_io_result_mk_ok(lean_box(result));
}

lean_obj_res raylib_GetFrameTime() {
    float dt = GetFrameTime();
    return lean_io_result_mk_ok(lean_box_float(dt));
}