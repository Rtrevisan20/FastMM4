# Checksums SHA-256 - FastMM4 binaries

The precompiled binaries are not in the repository. They are attached to the
[precompiled-1](https://github.com/Rtrevisan20/FastMM4/releases/tag/precompiled-1)
release, and the debug libraries are also attached to each version.

```
3c17fe0014a592565877bb6bae8297e726c4443edd52c3a98e6b53c8c118bee9  BorlndMM-precompiled.zip
27b22fd081c96b4891f507765bf18229df4c1072aff468d1caf41abb7d1c1982  FastMM_FullDebugMode.dll
ec31020dd861bcd06742767b74d96bae700f690f84e0f6f050558c5aff66c100  FastMM_FullDebugMode.lib
68381f65563c5220cf651a7e31e54aeb97232e8f604eda02fdec5f47331ab7f2  FastMM_FullDebugMode64.dll
da0338bec872ad6b2b7acdb89bbfdf76e0f29ad22c20905968e531d57db01650  libFastMM_FullDebugMode.dylib
```

| File | Where to put it |
|------|-----------------|
| `FastMM_FullDebugMode.dll`, `FastMM_FullDebugMode64.dll`, `libFastMM_FullDebugMode.dylib` | Next to the executable. The build scripts and tests look in `FullDebugMode DLL/Precompiled/` |
| `FastMM_FullDebugMode.lib` | C++ Builder import library. See `FullDebugMode DLL/CPP Builder Support/Readme.txt` |
| `BorlndMM-precompiled.zip` | Old builds of the replacement `BorlndMM.dll`, in their original folders. Prefer to build it from `Replacement BorlndMM DLL/` |

The release workflow checks the files against this list.
