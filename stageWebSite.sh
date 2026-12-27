#!/bin/bash
# (use "chmod +rx scriptname" to make script executable)
#
# This script builds the HTML pages for the complete SKIRT project web site,
# including the documentation for both SKIRT and PTS. The resulting directory
# and file tree can be copied (published) directly to the SKIRT web site server.
#
# This script DOES NOT stage downloadable/viewable data files (other than images
# that form an integral part of the documentation). Because of size restrictions
# on the UGent web site server and in GitHub repositories, these data files are
# provided for download from a seperate server.
#
# Instructions:
#   - use on macOS only
#   - place the Resources9 and ResourcesC directories next to Web9 in a common parent directory
#   - place the SKIRT9 and PTS9 repositories next to Web9 in a common parent directory
#   - git pull the most recent master branch version of both SKIRT9 and PTS9
#   - build that version of SKIRT9, including MakeUp (to generate the skirt.smile file)
#   - run this script with the directory in which it resides as the current directory
#
# This script resides in the Web9/git directory and should be executed with that
# directory as the current directory. The resulting HTML pages are placed inside
# the Web9/stage directory (which is created if necessary). All internal links are
# relative so they can be tested locally on the staged copy before publishing.
# Links to downloadable/viewable data files are absolute because these files are
# provided on a seperate server. Assuming the data files are properly published to
# that server, these links can be tested locally on the staged copy as well.
#

# Generate Doxygen input pages from publications database and from smile schema file
mkdir -p root/text-generated
python/makePublicationPages.py root/text/21-Publications ../../ResourcesC/Publications root/text-generated
python/makeSkiFileHelpPages.py ../../SKIRT9/release/MakeUp/schemas root/text-generated
python/makeDownloadPage.py ../../Resources9/Publish root/text-generated

# Generate html documentation in the staging area next to our git folder
mkdir -p ../stage
mkdir -p staging/tagfiles-generated
/Applications/Doxygen.app/Contents/Resources/doxygen staging/doxygen_skirt.txt
/Applications/Doxygen.app/Contents/Resources/doxygen staging/doxygen_pts.txt
/Applications/Doxygen.app/Contents/Resources/doxygen staging/doxygen_root.txt

# Copy the 'mouse over' SKIRT logo
cp staging/SkirtLogoSmall-home.png ../stage/skirt9/
cp staging/SkirtLogoSmall-home.png ../stage/pts9/
cp staging/SkirtLogoSmall-home.png ../stage/root/

# Copy redirecting index.html files
cp staging/index_root.html ../stage/index.html
cp staging/index_skirt.html ../stage/skirt9/index.html
mkdir -p ../stage/makeup9
cp staging/index_makeup.html ../stage/makeup9/index.html

# Copy dustpedia files
rsync -qrt --delete dustpedia ../stage

# Obtain the MathJax files if the required version is not yet present (3.2.2, June 2022, is the last version 3 release)
MATHJAX_VERSION=3.2.2
if ! grep -qs "VERSION=\"$MATHJAX_VERSION\"" ../stage/mathjax/es5/tex-chtml.js; then

    # Clone the required version of the repository
    rm -rf ../stage/mathjaxtmp
    if ! git clone --depth 1 --branch $MATHJAX_VERSION https://github.com/mathjax/MathJax.git ../stage/mathjaxtmp; then
        echo "Failed to obtain MathJax version $MATHJAX_VERSION"
        exit 1
    fi

    # Copy just the files used by our pages, replacing any other version. A formula that uses a command provided by
    # another MathJax extension, or another font, needs an extra file. If an extension is missing, none of the formulas
    # on the page are shown. After changing the list of files, remove the ../stage/mathjax directory.
    rm -rf ../stage/mathjax
    mkdir -p ../stage/mathjax/es5/input/tex/extensions ../stage/mathjax/es5/output/chtml/fonts/woff-v2
    cp ../stage/mathjaxtmp/es5/tex-chtml.js ../stage/mathjax/es5/
    cp ../stage/mathjaxtmp/es5/input/tex/extensions/boldsymbol.js ../stage/mathjax/es5/input/tex/extensions/
    for FONT in Main-Regular Main-Bold Math-Italic Math-BoldItalic AMS-Regular Calligraphic-Regular \
                Size1-Regular Size2-Regular Size3-Regular Size4-Regular Vector-Regular Zero; do
        cp ../stage/mathjaxtmp/es5/output/chtml/fonts/woff-v2/MathJax_$FONT.woff \
           ../stage/mathjax/es5/output/chtml/fonts/woff-v2/
    done

    # Remove the repository
    rm -rf ../stage/mathjaxtmp
fi
