# Troubleshooting Guide for ccm26ToFoam Installation

## Common Build Errors and Solutions

### 1. Missing Header File: ccmio.h

**Error Message:**
```
ccm26ToFoam.C:46:10: fatal error: ccmio.h: No such file or directory
   46 | #include <ccmio.h>
```

**Cause:** The libccmio library is not installed or the include paths are incorrect.

**Solution:**
1. Verify libccmio is compiled:
   ```bash
   ls ~/OpenFOAM/$USER-12/libccmio-2.6.1/libccmio/ccmio.h
   ```

2. Check Make/options includes the correct paths:
   ```bash
   -I$(LIBCCMIO_DIR)/libccmio \
   -I$(LIBCCMIO_DIR)
   ```

3. Create symbolic links for headers:
   ```bash
   cd ~/OpenFOAM/$USER-12/libccmio-2.6.1
   mkdir -p lnInclude
   ln -sf $PWD/*.h lnInclude/
   ```

### 2. API Incompatibility: cellZone Constructor

**Error Message:**
```
error: no matching function for call to 'Foam::cellZone::cellZone(Foam::word&, Foam::DynamicList<int>&, Foam::label&, Foam::cellZoneList&)'
```

**Cause:** OpenFOAM 12 changed the cellZone constructor API. The old constructor took 4 arguments, the new one takes 3.

**Solution:**
Apply the patch to remove the `nValidCellZones` parameter:

```bash
# Manual fix
sed -i '/new cellZone/,/);/{/nValidCellZones,/d}' ccm26ToFoam.C
```

Or apply the provided patch:
```bash
patch ccm26ToFoam.C < cellzone_patch.diff
```

### 3. Permission Denied During Installation

**Error Message:**
```
/usr/bin/ld: cannot open output file /opt/openfoam12/platforms/linux64GccDPInt32Opt/bin/ccm26ToFoam: Permission denied
```

**Cause:** The build system is trying to install to the system OpenFOAM directory instead of the user directory.

**Solution:**
Ensure Make/files uses the user binary directory:
```makefile
EXE = $(FOAM_USER_APPBIN)/ccm26ToFoam
```

NOT:
```makefile
EXE = $(FOAM_APPBIN)/ccm26ToFoam
```

### 4. Library Not Found at Runtime

**Error Message:**
```
ccm26ToFoam: error while loading shared libraries: libccmio.so.2: cannot open shared object file: No such file or directory
```

**Cause:** The runtime linker cannot find the libccmio library.

**Solution:**
1. Add rpath to Make/options:
   ```makefile
   -Wl,-rpath,$(LIBCCMIO_DIR)/lib/linux64_2.4-x86-glibc_2.2.5/debug-shared
   ```

2. Alternative: Add to LD_LIBRARY_PATH (not recommended):
   ```bash
   export LD_LIBRARY_PATH=$HOME/OpenFOAM/$USER-12/libccmio-2.6.1/lib/linux64_2.4-x86-glibc_2.2.5/debug-shared:$LD_LIBRARY_PATH
   ```

### 5. wmake Command Not Found

**Error Message:**
```
wmake: command not found
```

**Cause:** OpenFOAM environment is not loaded.

**Solution:**
Source the OpenFOAM bashrc:
```bash
source /opt/openfoam12/etc/bashrc
```

Or add to your ~/.bashrc:
```bash
alias of12='source /opt/openfoam12/etc/bashrc'
```

### 6. Download Fails

**Error Message:**
```
ERROR 404: Not Found
```

**Cause:** The libccmio download URL may have changed.

**Alternative Download Sources:**
1. foam-extend SourceForge:
   ```bash
   https://sourceforge.net/projects/foam-extend/files/ThirdParty/
   ```

2. Direct from old OpenFOAM distributions:
   ```bash
   # Check older OpenFOAM versions that included it
   ```

3. Build from OpenFOAM.com ThirdParty:
   ```bash
   git clone https://develop.openfoam.com/Development/ThirdParty-common.git
   ```

### 7. Compilation Warnings

**Common Warnings (can be safely ignored):**
```
warning: unused parameter 'Lendata' [-Wunused-parameter]
warning: the use of `mktemp' is dangerous, better use `mkstemp'
```

These are from the libccmio library itself and don't affect functionality.

### 8. Wrong Architecture Build

**Error Message:**
```
wrong ELF class: ELFCLASS32
```

**Cause:** Mixing 32-bit and 64-bit builds.

**Solution:**
Ensure consistent architecture:
```bash
echo $WM_ARCH_OPTION  # Should be 64
echo $WM_ARCH         # Should be linux64
```

Clean and rebuild if necessary:
```bash
wclean
wcleanLnIncludeAll
wmake
```

## Verification Steps

After installation, verify everything is working:

### 1. Check Binary Location
```bash
which ccm26ToFoam
# Should output: /home/$USER/OpenFOAM/$USER-12/platforms/linux64GccDPInt32Opt/bin/ccm26ToFoam
```

### 2. Check Library Dependencies
```bash
ldd $(which ccm26ToFoam) | grep ccmio
# Should show libccmio.so.2 and libadf.so.5 are found
```

### 3. Test Help Output
```bash
ccm26ToFoam -help
# Should display usage information without errors
```

### 4. Test with Sample File
If you have a test CCM file:
```bash
mkdir -p testCase/constant/polyMesh
cd testCase
ccm26ToFoam ../test.ccm
checkMesh
```

## Debug Build

For debugging issues, compile with debug flags:

```bash
# Edit Make/options to add debug flags
sed -i '1i\CXXFLAGS += -g -O0' Make/options

# Clean and rebuild
wclean
wmake

# Run with gdb
gdb ccm26ToFoam
```

## Getting Help

If you encounter issues not covered here:

1. Check the OpenFOAM forums: https://www.cfd-online.com/Forums/openfoam/
2. Review the ccm26ToFoam source code for comments
3. Check if your CCM file version is supported (CCM26 format)
4. Verify your OpenFOAM installation is complete

## Clean Uninstall

To remove ccm26ToFoam and start fresh:

```bash
# Remove the binary
rm -f $FOAM_USER_APPBIN/ccm26ToFoam

# Remove the source directory
rm -rf ~/OpenFOAM/$USER-12/applications/utilities/mesh/conversion/ccm26ToFoam

# Optionally remove libccmio
rm -rf ~/OpenFOAM/$USER-12/libccmio-2.6.1*
```

---

*Last updated: August 2025*