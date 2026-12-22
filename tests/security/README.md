# Security Tests — FastMM4

This directory contains security-focused tests ported from
[FastMM4-AVX](https://github.com/maximmasiutin/FastMM4-AVX) and adapted for
FastMM4.

## Tests

| Test | Protects against | Build requirement |
|------|-----------------|-------------------|
| `IntegerOverflowTest.dpr` | Integer overflow in large block allocation (CVE-2017-17426 class) | Compile with `{$R+} {$Q+}`; run with and without `FullDebugMode` |
| `FpuStackTest.dpr` | FPU stack corruption in the 32-bit move and AllocMem routines (Issue #85) | Win32; run with and without `Align16Bytes` |

## How to run

### Delphi 12 (Win32/Win64)

In PowerShell, from the root of the repository:

```powershell
$out = "$env:TEMP\fastmm4"; New-Item -ItemType Directory -Force $out | Out-Null

# Integer overflow test (32-bit and 64-bit)
dcc32 -B -CC "-NSSystem;Winapi" '-$R+' '-$Q+' -Usrc -Isrc "-E$out" "-NU$out" tests\security\IntegerOverflowTest.dpr
& "$out\IntegerOverflowTest.exe"
dcc64 -B -CC "-NSSystem;Winapi" '-$R+' '-$Q+' -Usrc -Isrc "-E$out" "-NU$out" tests\security\IntegerOverflowTest.dpr
& "$out\IntegerOverflowTest.exe"

# FPU stack test (32-bit)
dcc32 -B -CC "-NSSystem;Winapi" -Usrc -Isrc "-E$out" "-NU$out" tests\security\FpuStackTest.dpr
& "$out\FpuStackTest.exe"
dcc32 -B -CC "-NSSystem;Winapi" -DAlign16Bytes -Usrc -Isrc "-E$out" "-NU$out" tests\security\FpuStackTest.dpr
& "$out\FpuStackTest.exe"
```

### Free Pascal (Linux)

```sh
mkdir -p /tmp/fastmm4
fpc -B -Mdelphi -Fusrc -Fisrc -FU/tmp/fastmm4 -o/tmp/fastmm4/IntegerOverflowTest tests/security/IntegerOverflowTest.dpr
/tmp/fastmm4/IntegerOverflowTest
fpc -B -Mdelphi -Fusrc -Fisrc -FU/tmp/fastmm4 -o/tmp/fastmm4/FpuStackTest tests/security/FpuStackTest.dpr
/tmp/fastmm4/FpuStackTest
```

## What each test validates

### IntegerOverflowTest

Verifies that `GetMem`/`ReallocMem` reject sizes near `High(NativeUInt)` that
would cause integer overflow when block overhead is added. This is the
CVE-2017-17426 class vulnerability. Tests cover:

- Normal 1 MB allocation succeeds
- `High(NativeUInt) - $FFFF` is rejected (overflow guard)
- `High(NativeUInt) - $56` is rejected (wraps to near-zero)
- `High(NativeUInt) - $FFFFF` (64-bit) / `$7FFF` (32-bit) is rejected
- `High(NativeUInt)` and `High(NativeUInt) - 1` are rejected
- `High(NativeInt)` is rejected
- FullDebugMode: sizes near the overhead boundary are rejected
- FullDebugMode: reallocation to a wrapping size preserves the original block

### FpuStackTest

Verifies that the 32-bit move routines (Move36-Move68, MoveX16LP and MoveX8LP)
and AllocMem do not depend on free registers of the x87 FPU stack (Issue #85).
Upsizes blocks with seven values on the FPU stack, calls AllocMem with eight,
and checks that:

- The FPU stack pointer is unchanged
- No stack fault or invalid operation is flagged
- Block contents are preserved through upsize
- AllocMem returns zeroed memory
- The FPU control word is restored

## CI integration

The `.github/workflows/ci.yml` workflow compiles and runs
`IntegerOverflowTest` and `FpuStackTest` with FPC, on 32-bit and 64-bit Linux,
on every push/pull request.
