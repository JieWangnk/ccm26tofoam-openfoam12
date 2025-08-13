#!/bin/bash
# install_ccm26tofoam.sh - Automated installation script for ccm26ToFoam on OpenFOAM 12
# Author: CFD Engineer
# Date: August 2025

set -e  # Exit on error

# Color codes for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Function to print colored messages
print_status() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

# Check if OpenFOAM is loaded
if [ -z "$WM_PROJECT_DIR" ]; then
    print_error "OpenFOAM environment not loaded. Please source OpenFOAM bashrc first."
    exit 1
fi

print_status "Starting ccm26ToFoam installation for OpenFOAM 12..."
print_status "OpenFOAM version: $WM_PROJECT_VERSION"
print_status "User directory: $WM_PROJECT_USER_DIR"

# Variables
USER_OF_DIR="$WM_PROJECT_USER_DIR"
CCM_SRC="$WM_PROJECT_DIR/applications/utilities/mesh/conversion/Optional/ccm26ToFoam"
LIBCCMIO_VERSION="2.6.1"
LIBCCMIO_URL="https://sourceforge.net/projects/foam-extend/files/ThirdParty/libccmio-${LIBCCMIO_VERSION}.tar.gz"

# Check if source exists
if [ ! -d "$CCM_SRC" ]; then
    print_error "ccm26ToFoam source not found at: $CCM_SRC"
    print_error "Please check your OpenFOAM installation"
    exit 1
fi

# Step 1: Create directories
print_status "Creating directory structure..."
mkdir -p $USER_OF_DIR/applications/utilities/mesh/conversion/

# Step 2: Copy source
print_status "Copying source files..."
if [ -d "$USER_OF_DIR/applications/utilities/mesh/conversion/ccm26ToFoam" ]; then
    print_warning "ccm26ToFoam directory already exists. Backing up..."
    mv $USER_OF_DIR/applications/utilities/mesh/conversion/ccm26ToFoam \
       $USER_OF_DIR/applications/utilities/mesh/conversion/ccm26ToFoam.backup.$(date +%Y%m%d_%H%M%S)
fi
cp -r $CCM_SRC $USER_OF_DIR/applications/utilities/mesh/conversion/

# Step 3: Download libccmio
cd $USER_OF_DIR
if [ -f "libccmio-${LIBCCMIO_VERSION}.tar.gz" ]; then
    print_status "libccmio archive already exists, skipping download..."
else
    print_status "Downloading libccmio..."
    wget -q --show-progress $LIBCCMIO_URL
fi

# Step 4: Extract libccmio
if [ -d "libccmio-${LIBCCMIO_VERSION}" ]; then
    print_warning "libccmio directory already exists, removing..."
    rm -rf libccmio-${LIBCCMIO_VERSION}
fi
print_status "Extracting libccmio..."
tar -xzf libccmio-${LIBCCMIO_VERSION}.tar.gz

# Step 5: Compile libccmio
print_status "Compiling libccmio (this may take a few minutes)..."
cd libccmio-${LIBCCMIO_VERSION}
make -j$(nproc) > make.log 2>&1 || {
    print_error "libccmio compilation failed. Check make.log for details"
    exit 1
}

# Step 6: Create header links
print_status "Creating header links..."
mkdir -p lnInclude
ln -sf $PWD/*.h lnInclude/

# Step 7: Configure ccm26ToFoam
cd $USER_OF_DIR/applications/utilities/mesh/conversion/ccm26ToFoam

print_status "Configuring build options..."

# Update Make/options
cat > Make/options << EOF
LIBCCMIO_DIR = \$(HOME)/OpenFOAM/\$(USER)-12/libccmio-${LIBCCMIO_VERSION}

EXE_INC = \\
    -I\$(LIB_SRC)/finiteVolume/lnInclude \\
    -I\$(LIB_SRC)/meshTools/lnInclude \\
    -I\$(LIBCCMIO_DIR)/libccmio \\
    -I\$(LIBCCMIO_DIR)

EXE_LIBS = \\
    -lfiniteVolume \\
    -lmeshTools \\
    -L\$(LIBCCMIO_DIR)/lib/linux64_2.4-x86-glibc_2.2.5/debug-shared \\
    -Wl,-rpath,\$(LIBCCMIO_DIR)/lib/linux64_2.4-x86-glibc_2.2.5/debug-shared \\
    -lccmio \\
    -ladf
EOF

# Update Make/files
cat > Make/files << 'EOF'
ccm26ToFoam.C

EXE = $(FOAM_USER_APPBIN)/ccm26ToFoam
EOF

# Step 8: Apply API compatibility patch
print_status "Applying OpenFOAM 12 API compatibility patch..."

# Create backup
cp ccm26ToFoam.C ccm26ToFoam.C.orig

# Apply the patch using sed
sed -i '
/new cellZone/,/);/ {
    /nValidCellZones,/d
}
' ccm26ToFoam.C

# Step 9: Clean and compile
print_status "Cleaning previous builds..."
wclean > /dev/null 2>&1

print_status "Compiling ccm26ToFoam..."
wmake > wmake.log 2>&1 || {
    print_error "Compilation failed. Check wmake.log for details"
    exit 1
}

# Step 10: Verify installation
print_status "Verifying installation..."
if which ccm26ToFoam > /dev/null 2>&1; then
    print_status "Installation successful!"
    echo
    echo "ccm26ToFoam installed at: $(which ccm26ToFoam)"
    echo
    print_status "Testing ccm26ToFoam..."
    ccm26ToFoam -help > /dev/null 2>&1 && {
        print_status "ccm26ToFoam is working correctly!"
    } || {
        print_warning "ccm26ToFoam installed but may have runtime issues"
    }
else
    print_error "Installation failed - ccm26ToFoam not found in PATH"
    exit 1
fi

echo
print_status "Installation complete!"
print_status "You can now use: ccm26ToFoam <ccmFile>"
echo