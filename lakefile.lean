import Lake
open System Lake DSL

package winproc where
  version := v!"0.1.0"

lean_lib WinProc

@[default_target]
lean_exe winproc where
  root := `Main
  moreLinkArgs := #[
    "-lgdi32",
    "C:\\Program Files (x86)\\Windows Kits\\10\\Lib\\10.0.22000.0\\um\\x64\\WinMM.Lib", --hardcoded no good
    "Vendor/Bin/libraylib.a",
    "-Wl"
  ]

target raylib.o (pkg : NPackage __name__) : FilePath := do
  let raylib_c := pkg.dir / "Vendor/Shim/raylib.c"
  let raylib_o := pkg.buildDir / "raylib.o"

  buildFileAfterDep raylib_o (<- inputFile raylib_c True) fun raylib_src => do
    let lean_dir := (<- getLeanIncludeDir).toString
    compileO raylib_o raylib_src #["-I", lean_dir, "-I", "Vendor/Include"]

target windows.o (pkg : NPackage __name__) : FilePath := do
  let windows_c := pkg.dir / "Vendor/Shim/windows.c"
  let windows_o := pkg.buildDir / "windows.o"

  buildFileAfterDep windows_o (<- inputFile windows_c True) fun windows_src => do
    let lean_dir := (<- getLeanIncludeDir).toString
    compileO windows_o windows_src #["-I", lean_dir]

extern_lib raylib (pkg : NPackage __name__) := do
  let name := nameToStaticLib "raylib"
  let raylib_o <- fetch <| pkg.target ``raylib.o
  let windows_o <- fetch <| pkg.target ``windows.o
  buildStaticLib (pkg.buildDir / "lib" / name) #[raylib_o, windows_o]
