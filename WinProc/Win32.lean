opaque FHandle : Type

structure Processes where
  count : UInt32
  pids : List UInt32
  workingSetSizeBytes : List UInt64
  names : List String
  -- handles : List FHandle
deriving Repr

@[export make_processes]
def makeProcesses
  (count : UInt32)
  (pids : List UInt32)
  (workingSetSizeBytes : List UInt64)
  (names : List String)
: Processes :=
  { count := count, pids := pids, workingSetSizeBytes := workingSetSizeBytes, names := names}

@[extern "get_all_processes"]
opaque Win32.GetAllProcesses : IO Processes
