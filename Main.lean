import WinProc.Raylib
import WinProc.Win32
import Std.Data.HashMap
import Std.Async

def DISPLAYED_PROC_COUNT_DEFAULT : UInt32 := 40
def WINDOW_DEFAULT_WIDTH : UInt32 := 800
def WINDOW_DEFAULT_HEIGHT : UInt32 := 800

structure Process where
  name        : String
  totalMemory : UInt64
  byPids      : List (String × UInt64)
deriving Repr

structure WinProcState where
  displayedProcCount  : UInt32
  showSidebar         : Bool
  showSidebarAnimProg : Float -- [0, 1]
  fetchProcStatsTimer : Float -- [0, X]
  showPidDetails      : Bool
deriving Repr

def toProcess (name : String) (xs : List (String × UInt64 × UInt32)) : Process :=
  let byPids := xs.map (fun (_, mem, pid) => (toString pid, mem))
  let totalMem := List.sum (byPids.map (fun (_, mem) => mem))
  Process.mk name totalMem byPids

def processProcessData (ps : Processes) (options : WinProcState) : List Process :=
  let processes := (ps.names.zip ps.workingSetSizeBytes)
    |>.zipWith (fun (n, b) p => (n, b, p)) ps.pids
    |>.groupByKey (fun (name, _, _) => name)
    |>.map toProcess
    |>.values
    |>.mergeSort (fun (a b) => a.totalMemory <= b.totalMemory)
    |>.reverse
    |>.splitAt options.displayedProcCount.toNat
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

def sumMems (ps : List T) (fmap : T -> Float) : Float := (List.sum (ps.map (fun p => fmap p)))
partial def treemapify (xs : List T) (fmap : T -> Float) (drawBox : T -> Raylib.Rect -> IO Unit) (bounds : Raylib.Rect) (isVertical : Bool) : IO Unit := do
  match xs with
  | [] => pure ()
  | [p] => drawBox p bounds
  | ps =>
    let (left, right) := ps.splitAt (ps.length / 2)
    let (leftS, rightS) := (sumMems left fmap, sumMems right fmap)
    let leftPct := leftS / (leftS + rightS)

    let (b1, b2) := calcBounds leftPct bounds isVertical
    treemapify left fmap drawBox b1 (not isVertical)
    treemapify right fmap drawBox b2 (not isVertical)

def drawTextInBestFontSize (text : String) (color : Raylib.RGBA) (bounds : Raylib.Rect) : IO Unit := do
    let (rect, flipped) := if bounds.w > bounds.h then (bounds, false) else (bounds.flip, true)

    let (x, y, rotateDeg) := match flipped with
      | true => ((bounds.x + bounds.w), bounds.y, 90.0)
      | false => (bounds.x, bounds.y, 0)

    let fontSize <- findBestFontSize text 200 rect
    Raylib.DrawTextPro text x y 0 0 rotateDeg fontSize 1.0 color

def drawSubProcesses (pair : String × UInt64) (bounds : Raylib.Rect) : IO Unit := do
    let color : Raylib.RGBA := (hash pair.fst).toUInt32
    Raylib.DrawRectangle bounds (color.alpha 100)
    drawTextInBestFontSize pair.fst (Raylib.WHITE.alpha 70) bounds

def drawTopLevelProcess (options : WinProcState) (p : Process) (bounds : Raylib.Rect) : IO Unit := do
    let color : Raylib.RGBA := (hash p.name).toUInt32
    Raylib.DrawRectangle bounds color
    if options.showPidDetails then
      treemapify p.byPids (fun x => x.snd.toFloat) drawSubProcesses bounds true
    drawTextInBestFontSize p.name Raylib.WHITE bounds

def Int32.clamp (v : Int32) (lo hi : Int32) : UInt32 := (min hi (max lo v)).toUInt32
def Float.clamp (v : Float) (lo hi : Float) : Float := (min hi (max lo v))

def easeInOutQuint (t : Float) : Float := if t > 0.5 then 16 * t * t * t * t * t else 1 - (Pow.pow (-2 * t + 2) 5) / 2
def easeQuad (t : Float) : Float := t * t
def easeCustom (t : Float) : Float := 3 * t * t + t * t* t
def lerp (a b t : Float) : Float := a + t * ( b -a )

def draw (processes : List Process) (bounds : Raylib.Rect) (options : WinProcState) : IO Unit := do
  let treemapBounds := match options.showSidebar with
  | true =>
    let t := (easeQuad (options.showSidebarAnimProg)).clamp 0.0 1.0
    let prog := 1 - (lerp 0.0 0.4 t)

    Raylib.Rect.mk bounds.x bounds.y (bounds.w * prog) bounds.h
  | false => bounds
  treemapify processes (fun p => p.totalMemory.toFloat) (drawTopLevelProcess options) treemapBounds true

def main : IO Unit := do
  Raylib.InitWindow WINDOW_DEFAULT_WIDTH WINDOW_DEFAULT_HEIGHT "winproc"

  let mut options := WinProcState.mk DISPLAYED_PROC_COUNT_DEFAULT false 0.0 2.0 false
  let mut ps <- Win32.GetAllProcesses

  -- when clicking on a box, a side menu should open showing details

  while (not (<- Raylib.WindowShouldClose)) do
    let dt <- Raylib.GetDeltaTime
    let wheelMove <- Raylib.GetMouseWheelMove
    let procCount := (options.displayedProcCount.toInt32 + wheelMove.toInt32).clamp 3 400
    let leftClicked <- Raylib.IsMouseButtonReleased 0
    let leftClicked := false -- disabling the feature for now

    let isKeyPPressed <- Raylib.IsKeyReleased 80

    let showPidDetails := match isKeyPPressed with
    | true => not options.showPidDetails
    | false => options.showPidDetails

    let (showSidebar, showSidebarAnimProg) := match leftClicked, options.showSidebar with
    | true, true => (false, 0.0)
    | true, false => (true, 0.0)
    | false, true => (true, (options.showSidebarAnimProg + dt * 2).clamp 0.0 1.0)
    | false, false => (false, 0.0)

    options := WinProcState.mk procCount showSidebar showSidebarAnimProg (options.fetchProcStatsTimer - dt) showPidDetails

    let screenSize <- Raylib.GetScreenSize
    if options.fetchProcStatsTimer <= 0 then
      ps <- Win32.GetAllProcesses
      options := WinProcState.mk options.displayedProcCount options.showSidebar options.showSidebarAnimProg 2.0 showPidDetails

    let processes := processProcessData ps options

    let bounds := (Raylib.Rect.mk 0 0 screenSize.x screenSize.y)
    Raylib.Draw Raylib.BLACK (fun () => draw processes bounds options)

  Raylib.CloseWindow
