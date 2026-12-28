import WinProc.Raylib
import WinProc.Win32
import Std.Data.HashMap
import Lean
import Lean.Data.Json

open Lean Json ToJson FromJson

def DISPLAYED_PROC_COUNT : UInt32 := 20
def WINDOW_DEFAULT_WIDTH : UInt32 := 800
def WINDOW_DEFAULT_HEIGHT : UInt32 := 800

structure Process where
  name        : String
  totalMemory : UInt64
  byPids      : List (String × UInt64)
  boundRect   : Raylib.Rect
  color       : Raylib.RGBA
deriving Repr, ToJson

instance : Repr Process where
  reprPrec p _ := s!"[{p.name}] : {repr p.boundRect}"

def toProcess (name : String) (xs : List (String × UInt64 × UInt32)) : Process :=
  let byPids := xs.map (fun (_, mem, pid) => (toString pid, mem))
  let totalMem := List.sum (byPids.map (fun (_, mem) => mem))
  let bounds := (Raylib.Rect.mk 0 0 0 0)
  let color := Raylib.WHITE

  Process.mk name totalMem byPids bounds color

def addUIElements (ix : Nat) (ps : Process) (totalMemoryUsed : UInt64) (screenSize : Raylib.Vec2) : Process :=
  let height : Float := screenSize.y / DISPLAYED_PROC_COUNT.toFloat
  let y := Float.ofNat ix * height
  let pct := ps.totalMemory.toFloat / totalMemoryUsed.toFloat
  let width := pct * screenSize.x

  let bounds := Raylib.Rect.mk 0 y width height
  let color := Raylib.RED

  Process.mk ps.name ps.totalMemory ps.byPids bounds color

def processProcessData (ps : Processes) (screenSize : Raylib.Vec2) : List Process :=
  let procNameWithBytes := List.zip ps.names ps.workingSetSizeBytes
  let nameBytesPids := procNameWithBytes.zipWith (fun (n, b) p => (n, b, p)) ps.pids

  -- sort the processes by name and accummulate the memory usage
  let totalMemoryUsed := (List.sum ps.workingSetSizeBytes)

  let byProcessName := nameBytesPids.groupByKey (fun (name, _, _) => name)
  let processes := (byProcessName.map toProcess).values
  let processes := (processes.mergeSort (fun (a b) => a.totalMemory <= b.totalMemory)).reverse
  let processes := (processes.splitAt DISPLAYED_PROC_COUNT.toNat).fst
  let processes := processes.mapIdx (fun ix p => addUIElements ix p totalMemoryUsed screenSize)

  processes

def sumMems (ps : List Process) : Float := (List.sum (ps.map (fun p => p.totalMemory.toFloat)))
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

  let noFit := w > bounds.w || h > bounds.h

  match noFit with
  | true => if fontSize > 5 then findBestFontSize text (fontSize * 0.9) bounds else return fontSize
  | false => return fontSize

def drawSpecializedText (p : Process) (bounds : Raylib.Rect) : IO Unit := do
    let color : Raylib.RGBA := (hash p.name).toUInt32
    Raylib.DrawRectangle bounds color

    let (rect, flipped) := if bounds.w > bounds.h then (bounds, false) else (bounds.flip, true)
    let fontSize <- findBestFontSize p.name 200 rect

    match flipped with
    | true => Raylib.DrawTextPro p.name (bounds.x + bounds.w) bounds.y 0 0 90 fontSize 1.0 Raylib.WHITE
    | false => Raylib.DrawTextPro p.name bounds.x bounds.y 0 0 0 fontSize 1.0 Raylib.WHITE

partial def treemapify (processes : List Process) (bounds : Raylib.Rect) (isVertical : Bool) : IO Unit := do
  match processes with
  | [] => pure ()
  | [p] => drawSpecializedText p bounds
  | ps =>
    let (left, right) := ps.splitAt (ps.length / 2)
    let (leftS, rightS) := (sumMems left, sumMems right)
    let leftPct := leftS / (leftS + rightS)

    let (b1, b2) := calcBounds leftPct bounds isVertical
    treemapify left b1 (not isVertical)
    treemapify right b2 (not isVertical)

def main : IO Unit := do
  IO.setRandSeed 39

  Raylib.InitWindow WINDOW_DEFAULT_WIDTH WINDOW_DEFAULT_HEIGHT "winproc"

  Raylib.SetTargetFPS 10

  while (not (<- Raylib.WindowShouldClose)) do
    let screenSize <- Raylib.GetScreenSize
    let ps <- Win32.GetAllProcesses
    let processes := processProcessData ps screenSize

    -- debugging use
    -- let str := (toJson processes).compress
    -- IO.println s!"\n\n{str}"

    let bounds := (Raylib.Rect.mk 0 0 screenSize.x screenSize.y)
    Raylib.Draw Raylib.BLACK (
      fun () =>
        treemapify processes bounds true
    )

  Raylib.CloseWindow
