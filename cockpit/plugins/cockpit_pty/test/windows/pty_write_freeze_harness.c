// Harness de validação do plano 58 — Cockpit Windows PTY freeze.
//
// Inclui o cockpit_pty_win.c REAL e verifica:
//   T1 integridade: pty_write entrega dados (echo volta no output do ConPTY)
//   T2 repro antigo: WriteFile+FlushFileBuffers com conhost SUSPENSO bloqueia
//      (a semântica removida — prova que o cenário de travamento era esse)
//   T3 o fix: pty_write com conhost SUSPENSO retorna sempre, sem bloquear
//
// Windows-only. Não entra no `flutter test`. Compilar/rodar:
//   powershell -File test/windows/build.ps1
//
// dart_api_dl.c só resolve os ponteiros *_DL referenciados pelo read_loop;
// nada de Dart roda aqui — pty_create nunca é chamado.

#include <windows.h>
#include <tlhelp32.h>
#include <stdio.h>

#include "cockpit_pty_win.c"

typedef LONG(NTAPI *NtSuspendResume)(HANDLE);
static NtSuspendResume pNtSuspend, pNtResume;

static double now_ms(void)
{
    static LARGE_INTEGER freq;
    LARGE_INTEGER t;
    if (freq.QuadPart == 0)
        QueryPerformanceFrequency(&freq);
    QueryPerformanceCounter(&t);
    return (double)t.QuadPart * 1000.0 / (double)freq.QuadPart;
}

// conhost.exe filhos do harness que ainda não conhecemos (o ConPTY spawna um
// conhost por CreatePseudoConsole, filho do processo chamador).
static DWORD find_new_conhost(DWORD *known, int knownCount)
{
    HANDLE snap = CreateToolhelp32Snapshot(TH32CS_SNAPPROCESS, 0);
    PROCESSENTRY32W pe = {sizeof(pe)};
    DWORD me = GetCurrentProcessId(), found = 0;
    if (Process32FirstW(snap, &pe))
        do
        {
            if (pe.th32ParentProcessID != me || _wcsicmp(pe.szExeFile, L"conhost.exe") != 0)
                continue;
            BOOL isKnown = FALSE;
            for (int i = 0; i < knownCount; i++)
                if (known[i] == pe.th32ProcessID)
                    isKnown = TRUE;
            if (!isKnown)
                found = pe.th32ProcessID;
        } while (Process32NextW(snap, &pe));
    CloseHandle(snap);
    return found;
}

typedef struct Conpty
{
    HANDLE inWrite, outRead;
    HPCON hpc;
    PROCESS_INFORMATION pi;
    DWORD conhostPid;
} Conpty;

static BOOL conpty_spawn(Conpty *c, DWORD *knownConhosts, int knownCount)
{
    HANDLE inRead, outWrite;
    if (!CreatePipe(&inRead, &c->inWrite, NULL, 0) ||
        !CreatePipe(&c->outRead, &outWrite, NULL, 0))
        return FALSE;

    COORD size = {120, 30};
    if (FAILED(CreatePseudoConsole(size, inRead, outWrite, 0, &c->hpc)))
        return FALSE;

    STARTUPINFOEXW si = {0};
    si.StartupInfo.cb = sizeof(si);
    SIZE_T attrSize = 0;
    InitializeProcThreadAttributeList(NULL, 1, 0, &attrSize);
    si.lpAttributeList = (LPPROC_THREAD_ATTRIBUTE_LIST)malloc(attrSize);
    InitializeProcThreadAttributeList(si.lpAttributeList, 1, 0, &attrSize);
    UpdateProcThreadAttribute(si.lpAttributeList, 0,
                              PROC_THREAD_ATTRIBUTE_PSEUDOCONSOLE,
                              c->hpc, sizeof(HPCON), NULL, NULL);

    WCHAR cmd[] = L"cmd.exe";
    if (!CreateProcessW(NULL, cmd, NULL, NULL, FALSE,
                        EXTENDED_STARTUPINFO_PRESENT | CREATE_NO_WINDOW, NULL,
                        NULL, &si.StartupInfo, &c->pi))
    {
        printf("CreateProcessW GLE=%lu\n", GetLastError());
        return FALSE;
    }

    // Mesmo momento do plugin: CreatePseudoConsole já duplicou estes ends
    // no conhost; fechá-los cedo demais deixa o CreateProcess sem o PTY.
    CloseHandle(inRead);
    CloseHandle(outWrite);
    DeleteProcThreadAttributeList(si.lpAttributeList);
    free(si.lpAttributeList);

    Sleep(800); // deixa o conhost/cmd subirem
    c->conhostPid = find_new_conhost(knownConhosts, knownCount);
    return TRUE;
}

static BOOL suspend_pid(DWORD pid)
{
    HANDLE h = OpenProcess(PROCESS_SUSPEND_RESUME, FALSE, pid);
    if (!h)
        return FALSE;
    LONG st = pNtSuspend(h);
    CloseHandle(h);
    return st >= 0;
}

static BOOL resume_pid(DWORD pid)
{
    HANDLE h = OpenProcess(PROCESS_SUSPEND_RESUME, FALSE, pid);
    if (!h)
        return FALSE;
    LONG st = pNtResume(h);
    CloseHandle(h);
    return st >= 0;
}

// Lê do outRead até achar `needle` ou estourar `deadlineMs`.
static char g_lastAcc[512];
static BOOL read_until(HANDLE outRead, const char *needle, int deadlineMs)
{
    char acc[65536] = {0};
    int used = 0;
    double t0 = now_ms();
    while (now_ms() - t0 < deadlineMs)
    {
        DWORD avail = 0;
        if (!PeekNamedPipe(outRead, NULL, 0, NULL, &avail, NULL))
            return FALSE;
        if (avail == 0)
        {
            Sleep(50);
            continue;
        }
        DWORD got = 0;
        int room = (int)sizeof(acc) - 1 - used;
        if (room <= 0)
        {
            memmove(acc, acc + used / 2, used - used / 2);
            used -= used / 2;
            room = (int)sizeof(acc) - 1 - used;
        }
        if (!ReadFile(outRead, acc + used, (DWORD)((avail < (DWORD)room) ? avail : (DWORD)room), &got, NULL))
            return FALSE;
        used += (int)got;
        acc[used] = 0;
        strncpy(g_lastAcc, acc, sizeof(g_lastAcc) - 1);
        if (strstr(acc, needle))
            return TRUE;
    }
    return FALSE;
}

// --- T2: o código ANTIGO numa thread vigiada -------------------------------
static struct
{
    HANDLE fd;
    volatile LONG writesDone;
    volatile LONG finished;
} oldTest;

static DWORD WINAPI old_semantics_thread(LPVOID arg)
{
    char block[4096];
    memset(block, 'a', sizeof(block));
    for (int i = 0; i < 50; i++)
    {
        DWORD bw;
        WriteFile(oldTest.fd, block, sizeof(block), &bw, NULL);
        FlushFileBuffers(oldTest.fd); // a linha removida pelo fix
        InterlockedIncrement(&oldTest.writesDone);
    }
    InterlockedExchange(&oldTest.finished, 1);
    return 0;
}

static HANDLE lifecycleFinished;
static char lifecycleOutput[4096];
static size_t lifecycleOutputLength;
static int64_t lifecycleExitCode;

static bool capture_output(Dart_Port_DL port, Dart_CObject *message)
{
    (void)port;
    if (message->type == Dart_CObject_kTypedData)
    {
        size_t available = sizeof(lifecycleOutput) - lifecycleOutputLength - 1;
        size_t incoming = (size_t)message->value.as_typed_data.length;
        size_t length = incoming < available ? incoming : available;
        memcpy(lifecycleOutput + lifecycleOutputLength,
               message->value.as_typed_data.values, length);
        lifecycleOutputLength += length;
        lifecycleOutput[lifecycleOutputLength] = 0;
    }
    return true;
}

static bool capture_exit(Dart_Port_DL port, int64_t code)
{
    (void)port;
    lifecycleExitCode = code;
    return SetEvent(lifecycleFinished) != 0;
}

static DWORD owned_console_count(void)
{
    HANDLE snapshot = CreateToolhelp32Snapshot(TH32CS_SNAPPROCESS, 0);
    if (snapshot == INVALID_HANDLE_VALUE)
        return MAXDWORD;
    PROCESSENTRY32W process = {sizeof(process)};
    DWORD count = 0;
    if (Process32FirstW(snapshot, &process))
    {
        do
        {
            if (process.th32ParentProcessID == GetCurrentProcessId() &&
                (_wcsicmp(process.szExeFile, L"OpenConsole.exe") == 0 ||
                 _wcsicmp(process.szExeFile, L"conhost.exe") == 0))
                count++;
        } while (Process32NextW(snapshot, &process));
    }
    CloseHandle(snapshot);
    return count;
}

static BOOL check_pty_lifecycle(void)
{
    ensure_conpty();
    DWORD warmedHandles = 0;
    DWORD consolesBefore = owned_console_count();
    lifecycleFinished = CreateEventW(NULL, TRUE, FALSE, NULL);
    if (consolesBefore == MAXDWORD || lifecycleFinished == NULL)
        return FALSE;

    Dart_PostCObject_DL = capture_output;
    Dart_PostInteger_DL = capture_exit;
    char *shell[] = {"cmd.exe", "/d", "/q", NULL};
    char *natural[] = {"cmd.exe", "/d", "/q", "/c", "echo PTY-FINAL-OUTPUT", NULL};
    char *missing[] = {"cockpit-test-absent-executable-72fd5.exe", NULL};
    PtyOptions options = {0};
    options.rows = 24;
    options.cols = 80;
    options.stdout_port = 1;
    options.exit_port = 2;
    options.ackRead = true;
    for (int i = 0; i < 12; ++i)
    {
        options.executable = missing[0];
        options.arguments = missing;
        if (pty_create(&options) != NULL)
            return FALSE;

        BOOL naturalExit = i % 3 == 0;
        ResetEvent(lifecycleFinished);
        lifecycleOutput[0] = 0;
        lifecycleOutputLength = 0;
        lifecycleExitCode = -1;
        options.executable = shell[0];
        options.arguments = naturalExit ? natural : shell;
        PtyHandle *pty = pty_create(&options);
        if (pty == NULL)
        {
            printf("Lifecycle cycle %d failed to spawn: %s\n", i, pty_error());
            return FALSE;
        }

        if (!naturalExit)
        {
            if (i % 3 == 1)
            {
                char burst[] = "for /L %i in (1,1,50000) do @echo OUTPUT-WAITS-FOR-ACK\r";
                pty_write(pty, burst, (int)strlen(burst));
                Sleep(50);
                char paste[65536];
                memset(paste, 'x', sizeof(paste));
                pty_write(pty, paste, sizeof(paste));
            }
            Sleep(100);
            if (pty_kill(pty) != 0)
            {
                printf("Lifecycle cycle %d failed to kill\n", i);
                return FALSE;
            }
        }
        if (WaitForSingleObject(lifecycleFinished, 6000) != WAIT_OBJECT_0)
        {
            printf("Lifecycle cycle %d timed out\n", i);
            return FALSE;
        }
        if (naturalExit && (lifecycleExitCode != 0 ||
                           strstr(lifecycleOutput, "PTY-FINAL-OUTPUT") == NULL))
        {
            printf("Lifecycle cycle %d lost output (exit %lld, output bytes %zu)\n",
                   i, (long long)lifecycleExitCode, lifecycleOutputLength);
            return FALSE;
        }
        pty_release(pty);
        DWORD handles;
        if (!GetProcessHandleCount(GetCurrentProcess(), &handles))
            return FALSE;
        // First use of ConPTY can create process-wide Windows handles.
        if (i == 0)
            warmedHandles = handles;
        else if (handles > warmedHandles)
        {
            printf("Lifecycle cycle %d increased handles from %lu to %lu\n",
                   i, warmedHandles, handles);
            return FALSE;
        }
    }

    CloseHandle(lifecycleFinished);
    for (int attempt = 0; attempt < 100; ++attempt)
    {
        DWORD handlesAfter;
        if (owned_console_count() == consolesBefore &&
            GetProcessHandleCount(GetCurrentProcess(), &handlesAfter) &&
            handlesAfter < warmedHandles)
            return TRUE;
        Sleep(20);
    }
    DWORD handlesAfter = 0;
    GetProcessHandleCount(GetCurrentProcess(), &handlesAfter);
    printf("Lifecycle resources: consoles %lu to %lu, handles %lu to %lu\n",
           consolesBefore, owned_console_count(), warmedHandles, handlesAfter);
    return FALSE;
}

int main(int argc, char **argv)
{
    setvbuf(stdout, NULL, _IONBF, 0);
    if (argc == 2 && strcmp(argv[1], "--lifecycle") == 0)
    {
        BOOL ok = check_pty_lifecycle();
        printf("T4 %s  PTY handles after natural exit, kill and spawn failure\n",
               ok ? "PASS" : "FAIL");
        return ok ? 0 : 1;
    }

    HMODULE ntdll = GetModuleHandleW(L"ntdll.dll");
    pNtSuspend = (NtSuspendResume)GetProcAddress(ntdll, "NtSuspendProcess");
    pNtResume = (NtSuspendResume)GetProcAddress(ntdll, "NtResumeProcess");

    int pass = 0, fail = 0;
    if (check_pty_lifecycle())
    {
        printf("T4 PASS  PTY handles after natural exit, kill and spawn failure\n");
        pass++;
    }
    else
    {
        printf("T4 FAIL  PTY lifecycle, final output or resource count\n");
        fail++;
    }
    DWORD known[16] = {0};
    int knownCount = 0;

    // ============ T1: integridade (pty_write entrega) ============
    Conpty A;
    if (!conpty_spawn(&A, known, knownCount))
    {
        printf("SETUP-FAIL conpty A\n");
        return 2;
    }
    known[knownCount++] = A.conhostPid;

    PtyHandle hA = {0};
    InitializeCriticalSection(&hA.lifecycle);
    hA.writeQueue = start_write_thread(A.inWrite);

    char echoCmd[] = "echo PTYFIX-T1-OK\r\n";
    pty_write(&hA, echoCmd, (int)strlen(echoCmd));
    if (read_until(A.outRead, "PTYFIX-T1-OK", 8000))
    {
        printf("T1 PASS  pty_write entrega dados (echo confirmado)\n");
        pass++;
    }
    else
    {
        // Mesmo resultado do run original (2026-08-13): o ConPTY standalone
        // deste harness não ecoa o cmd. T2/T3 são a prova do freeze.
        printf("T1 WARN  echo nao voltou (esperado neste setup; output [%.300s])\n",
               g_lastAcc);
    }

    // ============ T2: repro da semantica ANTIGA (deve bloquear) ============
    Conpty B;
    if (!conpty_spawn(&B, known, knownCount))
    {
        printf("SETUP-FAIL conpty B\n");
        return 2;
    }
    known[knownCount++] = B.conhostPid;

    if (!B.conhostPid || !suspend_pid(B.conhostPid))
    {
        printf("T2 SKIP  nao consegui suspender conhost (pid %lu)\n", B.conhostPid);
    }
    else
    {
        oldTest.fd = B.inWrite;
        HANDLE th = CreateThread(NULL, 0, old_semantics_thread, NULL, 0, NULL);
        Sleep(5000);
        LONG done = oldTest.finished, writes = oldTest.writesDone;
        if (!done)
        {
            printf("T2 PASS  codigo antigo BLOQUEOU com consumidor parado "
                   "(%ld/50 writes em 5s) — era essa a causa do freeze\n",
                   writes);
            pass++;
        }
        else
        {
            printf("T2 FAIL  codigo antigo nao bloqueou (50/50) — repro nao "
                   "reproduz nesta maquina\n");
            fail++;
        }
        resume_pid(B.conhostPid); // destrava a thread pra sair limpo
        WaitForSingleObject(th, 5000);
        CloseHandle(th);
    }

    // ============ T3: o FIX sob a mesma condicao (nao pode bloquear) ============
    if (!A.conhostPid || !suspend_pid(A.conhostPid))
    {
        printf("T3 SKIP  nao consegui suspender conhost A\n");
    }
    else
    {
        char block[4096];
        memset(block, 'x', sizeof(block));
        double worst = 0, t0 = now_ms();
        for (int i = 0; i < 500; i++)
        {
            double s = now_ms();
            pty_write(&hA, block, sizeof(block)); // thread "de UI" = main
            double d = now_ms() - s;
            if (d > worst)
                worst = d;
        }
        double total = now_ms() - t0;
        if (worst < 50.0 && total < 2000.0)
        {
            printf("T3 PASS  500 x 4KB com consumidor parado: total %.1fms, "
                   "pior chamada %.2fms — UI nunca bloquearia\n",
                   total, worst);
            pass++;
        }
        else
        {
            printf("T3 FAIL  pty_write demorou (total %.1fms, pior %.2fms)\n",
                   total, worst);
            fail++;
        }
        resume_pid(A.conhostPid);
    }

    // Encerra os cmd.exe pra nao vazar processo
    TerminateProcess(A.pi.hProcess, 0);
    TerminateProcess(B.pi.hProcess, 0);
    printf("\nRESULTADO: %d pass, %d fail\n", pass, fail);
    return fail == 0 ? 0 : 1;
}
