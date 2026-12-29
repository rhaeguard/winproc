structure Raylib.Vec2 where
  x : Float
  y : Float
deriving Repr

@[export make_vec2]
def makeVec2 (x : Float) (y : Float) : Raylib.Vec2 := { x := x, y := y}

structure Raylib.Rect where
  x : Float
  y : Float
  w : Float
  h : Float
deriving Repr

@[export make_rect]
def makeRect (x : Float) (y : Float) (w : Float) (h : Float) : Raylib.Rect := { x := x, y := y, w := w, h := h}

abbrev Raylib.RGBA := UInt32

def Raylib.RGBA.make (r : UInt32) (g : UInt32) (b : UInt32) (a : UInt32) : Raylib.RGBA :=
  let v := r <<< 24 ||| g <<< 16 ||| b <<< 8 ||| a
  v

def Raylib.RGBA.alpha (v : Raylib.RGBA) (a : UInt8) : Raylib.RGBA :=
  let mask := (~~~0 : UInt32) <<< 8
  let v := (v &&& mask) ||| a.toUInt32
  v

-- colors
def Raylib.BLACK : Raylib.RGBA := Raylib.RGBA.make 0 0 0 255
def Raylib.WHITE : Raylib.RGBA := Raylib.RGBA.make 255 255 255 255
def Raylib.RED : Raylib.RGBA := Raylib.RGBA.make 255 0 0 255
def Raylib.GREEN : Raylib.RGBA := Raylib.RGBA.make 0 255 0 255
def Raylib.BLUE : Raylib.RGBA := Raylib.RGBA.make 0 0 255 255

-- raylib bindings
@[extern "raylib_InitWindow"]
opaque Raylib.InitWindow (width : UInt32) (height : UInt32) (title : String) : IO Unit
@[extern "raylib_WindowShouldClose"]
opaque Raylib.WindowShouldClose : IO Bool
@[extern "raylib_BeginDrawing"]
opaque Raylib.BeginDrawing : IO Unit
@[extern "raylib_EndDrawing"]
opaque Raylib.EndDrawing : IO Unit
@[extern "raylib_ClearBackground"]
opaque Raylib.ClearBackground (c : Raylib.RGBA) : IO Unit
@[extern "raylib_CloseWindow"]
opaque Raylib.CloseWindow : IO Unit
@[extern "raylib_SetTargetFPS"]
opaque Raylib.SetTargetFPS (fps : Int64) : IO Unit
@[extern "raylib_DrawRectangleGeneric"]
opaque Raylib.__DrawRectangleGeneric (x : Float) (y : Float) (w : Float) (h : Float) (color : Raylib.RGBA) : IO Unit
@[extern "raylib_GetMousePosition"]
opaque Raylib.GetMousePosition : IO Raylib.Vec2
@[extern "raylib_GetMouseWheelMove"]
opaque Raylib.GetMouseWheelMove: IO Float
@[extern "raylib_IsKeyReleased"]
opaque Raylib.IsKeyReleased (keyCode : UInt16): IO Bool
@[extern "raylib_IsMouseButtonReleased"]
opaque Raylib.IsMouseButtonReleased (keyCode : UInt16): IO Bool
@[extern "raylib_GetScreenSize"]
opaque Raylib.GetScreenSize : IO Raylib.Vec2
@[extern "raylib_DrawTextEx"]
opaque Raylib.DrawTextEx (text : String) (px : Float) (py : Float) (fontSize : Float) (spacing : Float) (color : Raylib.RGBA) : IO Unit
@[extern "raylib_DrawTextPro"]
opaque Raylib.DrawTextPro (text : String) (px : Float) (py : Float) (ox : Float) (oy : Float) (rotation : Float) (fontSize : Float) (spacing : Float) (color : Raylib.RGBA) : IO Unit
@[extern "raylib_MeasureText"]
opaque Raylib.MeasureText (text : String) (fontSize : Float) (spacing : Float): IO Raylib.Vec2
@[extern "raylib_GetFrameTime"]
opaque Raylib.GetDeltaTime: IO Float

-- util functions
def Raylib.Draw (clearColor : Raylib.RGBA) (f : Unit -> IO Unit) := do
  Raylib.BeginDrawing
  Raylib.ClearBackground clearColor
  f ()
  Raylib.EndDrawing

def Raylib.DrawRectangle ( r : Raylib.Rect) ( color : Raylib.RGBA ) : IO Unit := (Raylib.__DrawRectangleGeneric r.x r.y r.w r.h color)
def Raylib.DrawText (text : String) (pos : Raylib.Vec2) (fontSize : Float) (color : Raylib.RGBA) :=
  Raylib.DrawTextEx text pos.x pos.y fontSize 1.0 color
