# Suíte de Regressão — FastMM4

## Visão geral

A suíte de regressão está em `tests/` e valida comportamentos críticos do
gerenciador de memória. É compilada com Delphi 12 (Win32/Win64). Os testes que
também compilam com Free Pascal estão em `tests/security/`.

## Arquivos

| Arquivo | Descrição |
|---------|-----------|
| `tests/FastMM4RegressionTest.dpr` | Teste de regressão funcional |
| `tests/FastMM4StressTest.dpr` | Teste de stress multi-thread |
| `tests/FastMM4DebugModeTest.dpr` | Testes do `FullDebugMode` |
| `tests/FastMM4ReallocTest.dpr` | `ReallocMem` concorrente e sem memória disponível |
| `tests/dll/DllUnloadTest.dpr` | Carrega e descarrega a `DllUnloadTestLib.dll` |

## Testes cobertos (Regressão)

| Teste | Descrição |
|-------|-----------|
| Versão | Valida que `FastMMVersion = '4.995.2'` |
| Alocação básica | `GetMem`/`ReallocMem`/`FreeMem` com blocos pequenos e médios |
| Strings e arrays | `string` e `TArray<Integer>` |
| Tamanhos negativos | `GetMem(-1)` devolve `nil`; em `FullDebugMode`, os handlers do FastMM rejeitam tamanhos negativos (commit #104) |
| Tamanho zero | `GetMem(0)` não deve levantar exceção |
| Alocação grande | 1 MB com preenchimento e liberação |
| Alinhamento | Blocos alinhados a 8 bytes (e 16 bytes se `Align16Bytes`) |
| Multi-threading | 4 threads, 1000 alocações cada, concorrência |

## Testes cobertos (Stress)

| Teste | Descrição |
|-------|-----------|
| Stress multi-thread | 8 threads, 500 iterações cada, 50 blocos por iteração, realocações concorrentes, strings |

## Como executar (Delphi 12)

Em PowerShell, na raiz do repositório:

```powershell
$out = "$env:TEMP\fastmm4"; New-Item -ItemType Directory -Force $out | Out-Null

# Win32
dcc32 -B -CC "-NSSystem;Winapi" -Usrc -Isrc "-E$out" "-NU$out" tests\FastMM4RegressionTest.dpr
& "$out\FastMM4RegressionTest.exe"
dcc32 -B -CC "-NSSystem;Winapi" -Usrc -Isrc "-E$out" "-NU$out" tests\FastMM4StressTest.dpr
& "$out\FastMM4StressTest.exe"

# Win64
dcc64 -B -CC "-NSSystem;Winapi" -Usrc -Isrc "-E$out" "-NU$out" tests\FastMM4RegressionTest.dpr
& "$out\FastMM4RegressionTest.exe"
dcc64 -B -CC "-NSSystem;Winapi" -Usrc -Isrc "-E$out" "-NU$out" tests\FastMM4StressTest.dpr
& "$out\FastMM4StressTest.exe"
```

## Como executar com FullDebugMode

Baixe a `FastMM_FullDebugMode.dll` em
[GitHub Releases](https://github.com/Rtrevisan20/FastMM4/releases) e salve-a em
`FullDebugMode DLL/Precompiled/`.

```powershell
$out = "$env:TEMP\fastmm4"; New-Item -ItemType Directory -Force $out | Out-Null

dcc32 -B -CC "-NSSystem;Winapi" "-DFullDebugMode;LoadDebugDLLDynamically" -Usrc -Isrc "-E$out" "-NU$out" tests\FastMM4RegressionTest.dpr
Copy-Item "FullDebugMode DLL\Precompiled\FastMM_FullDebugMode.dll" $out
& "$out\FastMM4RegressionTest.exe"
```

Em Win64, use `dcc64` e `FastMM_FullDebugMode64.dll`.

## Testes que dependem de opções

Compile cada linha em Win32 e Win64, com `-D` e os defines indicados. Os que usam
`FullDebugMode` ou `LogLockContention` precisam da DLL de FullDebugMode junto do
executável.

| Teste | Defines |
|-------|---------|
| `FastMM4DebugModeTest` | `FullDebugMode;LoadDebugDLLDynamically` |
| `FastMM4ReallocTest` | nenhum |
| `FastMM4ReallocTest` | `LogLockContention;NoMessageBoxes` |
| `dll/DllUnloadTestLib` e `dll/DllUnloadTest` | nenhum |
| `dll/DllUnloadTestLib` e `dll/DllUnloadTest` | `UseReleaseStack;NoMessageBoxes` |
| `dll/DllUnloadTestLib` e `dll/DllUnloadTest` | `UseReleaseStack;NoMessageBoxes;AnotherMM` |

Compile a DLL e o programa na mesma pasta de saída. `DllUnloadTest threads`
repete o teste com 8 threads chamando a DLL.

```powershell
$out = "$env:TEMP\fastmm4-dll"; New-Item -ItemType Directory -Force $out | Out-Null
$opts = '-B', '-CC', '-NSSystem;Winapi', '-DUseReleaseStack;NoMessageBoxes', '-Usrc', '-Isrc', "-E$out", "-NU$out"

dcc32 @opts tests\dll\DllUnloadTestLib.dpr
dcc32 @opts tests\dll\DllUnloadTest.dpr
& "$out\DllUnloadTest.exe"
& "$out\DllUnloadTest.exe" threads
```

## Integração com CI

O workflow `.github/workflows/ci.yml` não tem Delphi, por isso não executa
estes testes. Ele executa, com FPC em Linux (i386 e x86-64), um teste básico e
os de `tests/security/`.

## Critérios de aceitação

- [ ] Todos os testes passam em Win32 (Delphi 12)
- [ ] Todos os testes passam em Win64 (Delphi 12)
- [ ] Os handlers `GetMem(-1)` e `ReallocMem(-1)` devolvem `nil` em `FullDebugMode`
- [ ] `FastMMVersion = '4.995.2'`
- [ ] Teste de stress com 8 threads não apresenta falhas
- [ ] Nenhum vazamento de memória na finalização (verificado com FullDebugMode)
