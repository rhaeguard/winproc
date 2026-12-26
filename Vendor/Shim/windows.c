#include <windows.h>
#include <stdint.h>
#include <stdlib.h>
#include <handleapi.h>
#include "psapi.h"
#include "stdio.h"
#include "stdint.h"
#include "stdbool.h"
#include <tchar.h>
#include <wingdi.h>
#include <winnt.h>
#include <lean/lean.h>

typedef struct Processes {
    uint32_t count;
    uint32_t* pids;
    HANDLE* handles;
    uint64_t* workingSetSizeBytes;
    char (*names)[MAX_PATH];
} Processes;

// To ensure correct resolution of symbols, add Psapi.lib to TARGETLIBS
// and compile with -DPSAPI_VERSION=1
void SetProcessInfo(Processes* px, uint32_t pos) {
    HANDLE hProcess = px->handles[pos];
    if (hProcess == NULL) {
        return;
    }
    // Get the process name.
    HMODULE hMod;
    DWORD cbNeeded;
    bool success = EnumProcessModules(hProcess, &hMod, sizeof(hMod), &cbNeeded);
    TCHAR szProcessName[MAX_PATH] = TEXT("<unknown>");
    
    if (success) {
        GetModuleBaseName(
            hProcess, 
            hMod, 
            szProcessName,                 
            sizeof(szProcessName) / sizeof(TCHAR)
        );
    }

    memcpy(px->names[pos], szProcessName, MAX_PATH);

    // get the process memory usage
    PROCESS_MEMORY_COUNTERS pmc;
    success = GetProcessMemoryInfo(hProcess, &pmc, sizeof(pmc));

    if (success) {
        px->workingSetSizeBytes[pos] = pmc.WorkingSetSize;
    } else {
        px->workingSetSizeBytes[pos] = 0;
    }
}

Processes GetAllProcesses() {
    DWORD pids[1024], pidsBytesTotalSize;
    Processes pxs;
    if (!EnumProcesses( pids, sizeof(pids), &pidsBytesTotalSize)) {
        pxs = (Processes) {.count = 0, .handles = NULL, .pids = NULL, .workingSetSizeBytes = NULL, .names = NULL};
    } else {
        uint32_t pidsCount = pidsBytesTotalSize / sizeof(DWORD);

        // Get a handle to the process.
        HANDLE* handles = (HANDLE*) calloc(pidsCount, sizeof(HANDLE));
        uint64_t* workingSetSizeBytes = (uint64_t*) calloc(pidsCount, sizeof(uint64_t));
        char (*names)[MAX_PATH] = calloc(pidsCount, sizeof(*pxs.names));

        pxs = (Processes) {
            .count = pidsCount, 
            .handles = handles, 
            .pids = (uint32_t*) pids, 
            .workingSetSizeBytes = workingSetSizeBytes, 
            .names = names
        };
        
        for (uint32_t i = 0; i < pidsCount; i++) {
            if (pids[i] == 0) {
                pxs.handles[i] = NULL;
                continue;
            }
            HANDLE hProcess = OpenProcess(
                PROCESS_QUERY_INFORMATION|PROCESS_VM_READ,
                FALSE, 
                pids[i]
            );
            pxs.handles[i] = hProcess;

            SetProcessInfo(&pxs, i);
        }
    }
    return pxs;
}

void CleanUp(Processes* ps) {
    free(ps->handles);
    free(ps->workingSetSizeBytes);
    free(ps->names);
}

extern lean_obj_res make_processes(
    uint32_t count, 
    lean_object* pids,
    lean_object* workingSetBytes,
    lean_object* names
);

lean_object* make_cons_list_uint32(uint32_t count, uint32_t* xs) {
    lean_object* list = lean_box(0);

    for (uint32_t i = count; i > 0; i--) {
        lean_object* cons = lean_alloc_ctor(1, 2, 0);
        
        lean_ctor_set(cons, 0, lean_box_uint32(xs[i - 1]));
        lean_ctor_set(cons, 1, list);
        
        list = cons;
    }

    return list;
}

lean_object* make_cons_list_uint64(uint32_t count, uint64_t* xs) {
    lean_object* list = lean_box(0);

    for (uint32_t i = count; i > 0; i--) {
        lean_object* cons = lean_alloc_ctor(1, 2, 0);
        
        lean_ctor_set(cons, 0, lean_box_uint64(xs[i - 1]));
        lean_ctor_set(cons, 1, list);
        
        list = cons;
    }

    return list;
}

lean_object* make_cons_list_string(uint32_t count, char (*xs)[MAX_PATH]) {
    lean_object* list = lean_box(0);

    for (uint32_t i = count; i > 0; i--) {
        lean_object* cons = lean_alloc_ctor(1, 2, 0);

        lean_object* obj = lean_mk_string(xs[i - 1]);
        lean_ctor_set(cons, 0, obj);
        lean_ctor_set(cons, 1, list);
        list = cons;
    }

    return list;
}

LEAN_EXPORT lean_obj_res get_all_processes() {
    Processes ps = GetAllProcesses();

    lean_object* pids = make_cons_list_uint32(ps.count, ps.pids);
    lean_object* workingSetBytes = make_cons_list_uint64(ps.count, ps.workingSetSizeBytes);
    lean_object* names = make_cons_list_string(ps.count, ps.names);

    lean_object* obj = make_processes(ps.count, pids, workingSetBytes, names);
    
    CleanUp(&ps);
    return lean_io_result_mk_ok(obj);
}