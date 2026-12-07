# CHANGELOG

## Version 2.18.0.0

    - ⬆️ Upgrade pjsip version to 2.18
    - ⬆️ Upgrade .net version to 11
    - ⬇️ Dropped support of x86_64 on apple targets
    - ⬇️ Changed minimum supported version of iOS to 15.0
    - ⬇️ Changed minimum supported version of macOS to 17.0
    - ⬇️ Changed minimum supported version of Android to 24.0
    
## Version 2.17.0.5

    - 🧩 Improvement: Add .cs, .cpp and .h source files to src directory in final package 

## Version 2.17.0.4

    - 🧩 Improvement: Produce xml documentation in C# SWIG bindings 

## Version 2.17.0.3

    - 🐞 BugFix: apple namespaces werent working
    - 🐞 BugFix: native libs on maccatalyst arm64 now use the correct binaries for the abi
    - 🧩 Improvement: Updated docs to include Windows and MacCatalyst support
    - 🧩 Improvement: Unified projects into a new libpjsua2maui.csproj for packaging

## Version 2.17.0.2

    - 🐞 BugFix: fixed the pjsip version (was using 2.16 instead of 2.17)
    - 🐞 BugFix: Android targets was not found symbols throwing System.EntryPointNotFoundException
    - 🧩 Improvement: Changed the namespace for libpjsua2.maui as in the pjsip maui sample

## Version 2.17.0.1

    - 🐞 BugFix: Fixed the reference to old pjsip version in targets which causes the use the use of previous pjsip native library version
    - 🐞 BugFix: Using the correct built C# managed wrappers with right built native library avoiding System.EntryPointNotFound exception in Android
    - 🧩 Feature: Changed Namespace to use the pjsip namespace convention used in pjsip .NET MAUI sample

## Version 2.17.0

    - ⬆️ upgrade pjsip version
    - 🎯 update README.md 
    - 🐞 BugFix: windows `pjsua2maui.pjsua` namespace unavailable when targeting windows

## Version 2.16.0.1

    - 🧩 Feature: Add MacOSX support (both arm64 and x86_64)
    - 🧩 Feature: Add Windows support (both x64 and arm64)
    - 🐞 BugFix: Android java classes not found at startup fixed
    - ⬆️ Upgrade: Using ios/macosx sdk version 26.2 as version target
        
## Version 2.16

    - ⬆️ upgrade pjsip version
    - ⬆️ upgrade .net version of package
        
## Version 2.15.1.3

    - ❇️ Fix missing java sources not linked to consumer project from package on android targets

## Version 2.15.1.2

    - ❇️ Fix missing native lib of bcg729 missing on package for android targets
    - 🎯 Moved Repo to Remote Code Hub organization

## Version 2.15.1.1

    - ✅ Removed Warnings of page size from android native libs on android builds
    - 🧬 Added support on iOS to arm64 simulators
    - 🎯 Closes #5
    - 🎯 Closes #33
    - 🎯 Closes #34

## Version 2.15.1

    - 🔗 Fixed bad linking with bcg729 and pjsip on iOS platforms
    - ⬆️ Upgraded pjsip to version 2.15.1
    - 🧩 Unified third party libraries versions 
    - 🚫 Dropped support to Android < 9.0
    
## Version 2.14.1.2

    - ⬆️ added bcg729 to third party built-in libraries
    - ⬆️ upgraded package to .net 9.0, android 14 and ios 18.1

## Version 2.14.1

    - ⬆️ upgrade pjsip version
    - 🧬 follow pjsip version 
    - 📦 publish to nuget

## Version 1.2.14.010

    - 🧩 Unified packages
    - 🔗 Fixed #2

## Version  1.2.14.0

    - 📦 Initial release
    