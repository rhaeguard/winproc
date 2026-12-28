import WinProc.Raylib
import WinProc.Win32
import Std.Data.HashMap

def DISPLAYED_PROC_COUNT : UInt32 := 20
def WINDOW_DEFAULT_WIDTH : UInt32 := 800
def WINDOW_DEFAULT_HEIGHT : UInt32 := 800

structure Process where
  name        : String
  totalMemory : UInt64
  byPids      : List (String × UInt64)
  color       : Raylib.RGBA
deriving Repr

def toProcess (name : String) (xs : List (String × UInt64 × UInt32)) : Process :=
  let byPids := xs.map (fun (_, mem, pid) => (toString pid, mem))
  let totalMem := List.sum (byPids.map (fun (_, mem) => mem))
  let color := Raylib.WHITE

  Process.mk name totalMem byPids color

def processProcessData (ps : Processes) : List Process :=
  let processes := (ps.names.zip ps.workingSetSizeBytes)
    |>.zipWith (fun (n, b) p => (n, b, p)) ps.pids
    |>.groupByKey (fun (name, _, _) => name)
    |>.map toProcess
    |>.values
    |>.mergeSort (fun (a b) => a.totalMemory <= b.totalMemory)
    |>.reverse
    |>.splitAt (DISPLAYED_PROC_COUNT.toNat)
    |>.fst

  processes

def calcBounds (pct : Float) (bounds : Raylib.Rect) (isVertical : Bool) : (Raylib.Rect × Raylib.Rect) :=
  match isVertical with
  | true =>
    let leftWidth := pct * bounds.w
    let lB := (Raylib.Rect.mk bounds.x bounds.y leftWidth bounds.h)
    let rB := (Raylib.Rect.mk (bounds.x + leftWidth) bounds.y (bounds.w - leftWidth) bounds.h)
    (lB, rB)
  | false =>
    let topHeight := pct * bounds.h
    let topB := (Raylib.Rect.mk bounds.x bounds.y bounds.w topHeight)
    let botB := (Raylib.Rect.mk bounds.x (bounds.y + topHeight) bounds.w (bounds.h - topHeight))
    (topB, botB)

def Raylib.Rect.flip (r : Raylib.Rect) : Raylib.Rect := (Raylib.Rect.mk r.x r.y r.h r.w)

partial def findBestFontSize (text : String) (fontSize : Float) (bounds : Raylib.Rect) : IO Float := do
  let v <- Raylib.MeasureText text fontSize 1.0
  let (w, h) := (v.x, v.y)

  let isTooBig := (w > bounds.w || h > bounds.h) && fontSize > 5

  match isTooBig with
  | true => findBestFontSize text (fontSize * 0.9) bounds
  | false => return fontSize

def drawTreeBox (p : T) (fname : T -> String) (bounds : Raylib.Rect) : IO Unit := do
    let color : Raylib.RGBA := (hash (fname p)).toUInt32
    Raylib.DrawRectangle bounds color

    let (rect, flipped) := if bounds.w > bounds.h then (bounds, false) else (bounds.flip, true)

    let (x, y, rotateDeg) := match flipped with
      | true => ((bounds.x + bounds.w), bounds.y, 90.0)
      | false => (bounds.x, bounds.y, 0)

    let fontSize <- findBestFontSize (fname p) 200 rect
    Raylib.DrawTextPro (fname p) x y 0 0 rotateDeg fontSize 1.0 Raylib.WHITE

def sumMems (ps : List T) (fmap : T -> Float) : Float := (List.sum (ps.map (fun p => fmap p)))
partial def treemapify (xs : List T) (fmap : T -> Float) (fname : T -> String) (bounds : Raylib.Rect) (isVertical : Bool) : IO Unit := do
  match xs with
  | [] => pure ()
  | [p] => drawTreeBox p fname bounds
  | ps =>
    let (left, right) := ps.splitAt (ps.length / 2)
    let (leftS, rightS) := (sumMems left fmap, sumMems right fmap)
    let leftPct := leftS / (leftS + rightS)

    let (b1, b2) := calcBounds leftPct bounds isVertical
    treemapify left fmap fname b1 (not isVertical)
    treemapify right fmap fname b2 (not isVertical)

def main : IO Unit := do
  Raylib.InitWindow WINDOW_DEFAULT_WIDTH WINDOW_DEFAULT_HEIGHT "winproc"

  Raylib.SetTargetFPS 10

  while (not (<- Raylib.WindowShouldClose)) do
    let screenSize <- Raylib.GetScreenSize
    let ps <- Win32.GetAllProcesses
    let processes := processProcessData ps

    let bounds := (Raylib.Rect.mk 0 0 screenSize.x screenSize.y)
    Raylib.Draw Raylib.BLACK (
      fun () =>
        treemapify processes (fun p => p.totalMemory.toFloat) (fun p => p.name) bounds true
    )

  Raylib.CloseWindow
