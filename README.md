# Building ccm26ToFoam for OpenFOAM 12: A Complete Guide

**Date:** August 2025  
**Author:** CFD Engineer  
**OpenFOAM Version:** 12  
**Platform:** Linux (Ubuntu)

## Introduction

The `ccm26ToFoam` utility is an essential tool for converting STAR-CCM+ mesh files (.ccm format) to OpenFOAM format. However, this utility is not compiled by default in OpenFOAM 12 because it requires the proprietary libccmio library from CD-adapco/Siemens. This guide documents the complete process of obtaining, compiling, and installing ccm26ToFoam in your user OpenFOAM directory.

## Table of Contents
1. [Prerequisites](#prerequisites)
2. [Understanding the Challenge](#understanding-the-challenge)
3. [Step-by-Step Installation](#step-by-step-installation)
4. [Troubleshooting](#troubleshooting)
5. [Verification](#verification)
6. [Usage](#usage)

## Prerequisites

- OpenFOAM 12 installed and configured
- Development tools (gcc, g++, make)
- wget for downloading files
- Basic understanding of OpenFOAM directory structure

## Understanding the Challenge

### Why ccm26ToFoam isn't built by default

1. **Licensing Requirements**: The libccmio library is proprietary software from Siemens
2. **Optional Utility**: Located in `$FOAM_APP/utilities/mesh/conversion/Optional/`
3. **API Changes**: OpenFOAM 12 has API changes that require code modifications

### Key Components

- **ccm26ToFoam source**: Located in OpenFOAM installation
- **libccmio library**: Must be obtained separately
- **User compilation**: Best practice to compile in user directory

## Step-by-Step Installation

### Step 1: Locate the Source Code

First, we need to find where ccm26ToFoam source code is located:

```bash
# Find ccm26ToFoam in OpenFOAM installation
find /opt/openfoam12/applications/utilities -name "*ccm26ToFoam*" -type f

# Output:
# /opt/openfoam12/applications/utilities/mesh/conversion/Optional/ccm26ToFoam/ccm26ToFoam.C
```

### Step 2: Set Up User Directory Structure

Create the necessary directories in your user OpenFOAM space:

```bash
# Check your OpenFOAM user environment
echo "FOAM_USER_APPBIN: $FOAM_USER_APPBIN"
echo "WM_PROJECT_USER_DIR: $WM_PROJECT_USER_DIR"

# Create directory structure
mkdir -p ~/OpenFOAM/$USER-12/applications/utilities/mesh/conversion/
```

### Step 3: Copy Source to User Directory

```bash
# Copy the ccm26ToFoam source to user directory
cp -r /opt/openfoam12/applications/utilities/mesh/conversion/Optional/ccm26ToFoam \
      ~/OpenFOAM/$USER-12/applications/utilities/mesh/conversion/
```

### Step 4: Download and Compile libccmio

This is the crucial step - obtaining and building the libccmio library:

```bash
# Navigate to user OpenFOAM directory
cd ~/OpenFOAM/$USER-12

# Download libccmio from SourceForge (foam-extend repository)
wget https://sourceforge.net/projects/foam-extend/files/ThirdParty/libccmio-2.6.1.tar.gz

# Extract the archive
tar -xzf libccmio-2.6.1.tar.gz

# Compile libccmio
cd libccmio-2.6.1
make -j4
```

**Expected Output:**
The compilation will build three libraries:
- libadf (ADF file format support)
- libccmio (main CCM I/O library)
- libcgns (CGNS format support)

Libraries will be placed in: `lib/linux64_2.4-x86-glibc_2.2.5/debug-shared/`

### Step 5: Create Header Links

The libccmio headers need to be accessible:

```bash
# Create lnInclude directory for headers
mkdir -p ~/OpenFOAM/$USER-12/libccmio-2.6.1/lnInclude

# Link header files
ln -sf ~/OpenFOAM/$USER-12/libccmio-2.6.1/*.h \
       ~/OpenFOAM/$USER-12/libccmio-2.6.1/lnInclude/
```

### Step 6: Configure Build Options

Update the Make/options file to point to the libccmio library:

```bash
cd ~/OpenFOAM/$USER-12/applications/utilities/mesh/conversion/ccm26ToFoam

cat > Make/options << 'EOF'
LIBCCMIO_DIR = $(HOME)/OpenFOAM/$(USER)-12/libccmio-2.6.1

EXE_INC = \
    -I$(LIB_SRC)/finiteVolume/lnInclude \
    -I$(LIB_SRC)/meshTools/lnInclude \
    -I$(LIBCCMIO_DIR)/libccmio \
    -I$(LIBCCMIO_DIR)

EXE_LIBS = \
    -lfiniteVolume \
    -lmeshTools \
    -L$(LIBCCMIO_DIR)/lib/linux64_2.4-x86-glibc_2.2.5/debug-shared \
    -Wl,-rpath,$(LIBCCMIO_DIR)/lib/linux64_2.4-x86-glibc_2.2.5/debug-shared \
    -lccmio \
    -ladf
EOF
```

### Step 7: Configure Installation Directory

Update Make/files to install in user bin directory:

```bash
cat > Make/files << 'EOF'
ccm26ToFoam.C

EXE = $(FOAM_USER_APPBIN)/ccm26ToFoam
EOF
```

### Step 8: Fix API Compatibility

OpenFOAM 12 has changed the cellZone constructor API. We need to patch the source:

```bash
# Create and apply the patch
cat > /tmp/fix_cellzone.patch << 'EOF'
--- a/ccm26ToFoam.C
+++ b/ccm26ToFoam.C
@@ -1093,8 +1093,7 @@
                 (
                     zoneName,
                     zoneCells[zoneI],
-                    nValidCellZones,
                     mesh.cellZones()
                 )
             );
EOF

# Apply the patch
patch ccm26ToFoam.C < /tmp/fix_cellzone.patch
```

### Step 9: Compile ccm26ToFoam

Now compile the utility:

```bash
# Clean any previous attempts
wclean

# Compile
wmake
```

## Troubleshooting

### Common Issues and Solutions

#### 1. Missing ccmio.h Error
```
fatal error: ccmio.h: No such file or directory
```
**Solution:** Ensure libccmio is properly compiled and headers are linked in lnInclude directory.

#### 2. cellZone Constructor Error
```
error: no matching function for call to 'Foam::cellZone::cellZone(...)'
```
**Solution:** Apply the API compatibility patch shown in Step 8.

#### 3. Permission Denied Error
```
cannot open output file /opt/openfoam12/platforms/.../ccm26ToFoam: Permission denied
```
**Solution:** Ensure Make/files uses `$(FOAM_USER_APPBIN)` not system directory.

#### 4. Library Not Found at Runtime
```
error while loading shared libraries: libccmio.so.2: cannot open shared object file
```
**Solution:** Check that `-Wl,-rpath` is included in Make/options to embed library path.

## Verification

Verify the installation:

```bash
# Check if ccm26ToFoam is in PATH
which ccm26ToFoam

# Expected output:
# /home/$USER/OpenFOAM/$USER-12/platforms/linux64GccDPInt32Opt/bin/ccm26ToFoam

# Display help
ccm26ToFoam -help
```

## Usage

### Basic Usage

```bash
# Convert a CCM file to OpenFOAM format
ccm26ToFoam mesh.ccm

# Specify a different case directory
ccm26ToFoam -case /path/to/case mesh.ccm
```

### Limitations

- Does not handle interfaces (couples), cyclics, or data fields
- Does not handle mesh regions (porosity, solids, etc.)
- Only converts mesh geometry and boundaries

### Workflow Example

1. Export mesh from STAR-CCM+ in .ccm format
2. Create OpenFOAM case directory structure
3. Run conversion:
   ```bash
   cd myCase
   ccm26ToFoam ../meshes/myMesh.ccm
   ```
4. Check mesh quality:
   ```bash
   checkMesh
   ```

## Complete Installation Script

For convenience, here's a complete script that automates the entire process:

```bash
#!/bin/bash
# install_ccm26tofoam.sh - Complete installation script for ccm26ToFoam

set -e  # Exit on error

echo "Installing ccm26ToFoam for OpenFOAM 12..."

# Variables
USER_OF_DIR="$HOME/OpenFOAM/$USER-12"
CCM_SRC="/opt/openfoam12/applications/utilities/mesh/conversion/Optional/ccm26ToFoam"

# Step 1: Create directories
echo "Creating directory structure..."
mkdir -p $USER_OF_DIR/applications/utilities/mesh/conversion/

# Step 2: Copy source
echo "Copying source files..."
cp -r $CCM_SRC $USER_OF_DIR/applications/utilities/mesh/conversion/

# Step 3: Download libccmio
echo "Downloading libccmio..."
cd $USER_OF_DIR
wget -q https://sourceforge.net/projects/foam-extend/files/ThirdParty/libccmio-2.6.1.tar.gz
tar -xzf libccmio-2.6.1.tar.gz

# Step 4: Compile libccmio
echo "Compiling libccmio..."
cd libccmio-2.6.1
make -j4 > /dev/null 2>&1

# Step 5: Create header links
mkdir -p lnInclude
ln -sf $PWD/*.h lnInclude/

# Step 6: Configure ccm26ToFoam
cd $USER_OF_DIR/applications/utilities/mesh/conversion/ccm26ToFoam

# Update Make/options
cat > Make/options << 'EOF'
LIBCCMIO_DIR = $(HOME)/OpenFOAM/$(USER)-12/libccmio-2.6.1

EXE_INC = \
    -I$(LIB_SRC)/finiteVolume/lnInclude \
    -I$(LIB_SRC)/meshTools/lnInclude \
    -I$(LIBCCMIO_DIR)/libccmio \
    -I$(LIBCCMIO_DIR)

EXE_LIBS = \
    -lfiniteVolume \
    -lmeshTools \
    -L$(LIBCCMIO_DIR)/lib/linux64_2.4-x86-glibc_2.2.5/debug-shared \
    -Wl,-rpath,$(LIBCCMIO_DIR)/lib/linux64_2.4-x86-glibc_2.2.5/debug-shared \
    -lccmio \
    -ladf
EOF

# Update Make/files
cat > Make/files << 'EOF'
ccm26ToFoam.C

EXE = $(FOAM_USER_APPBIN)/ccm26ToFoam
EOF

# Step 7: Apply API patch
echo "Applying OpenFOAM 12 compatibility patch..."
sed -i '/new cellZone/,/);/{/nValidCellZones,/d}' ccm26ToFoam.C

# Step 8: Compile
echo "Compiling ccm26ToFoam..."
wmake

echo "Installation complete!"
echo "Verify with: ccm26ToFoam -help"
```

## Conclusion

Building ccm26ToFoam for OpenFOAM 12 requires careful attention to:
1. Obtaining the proprietary libccmio library
2. Setting up proper directory structures
3. Fixing API compatibility issues
4. Configuring build paths correctly

This guide provides a complete, tested procedure that successfully builds ccm26ToFoam in the user's OpenFOAM directory, making it available for converting STAR-CCM+ meshes to OpenFOAM format.

## References

- [OpenFOAM Official Documentation](https://openfoam.org)
- [STAR-CCM+ User Guide](https://www.siemens.com/software/star-ccm)
- [foam-extend Project](https://sourceforge.net/projects/foam-extend/)

## License

This guide is provided as-is for educational purposes. The libccmio library is proprietary software from Siemens and may have licensing restrictions.

---

*Last updated: August 2025*
