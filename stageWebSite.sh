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
#   - place the WebMakeUp repository next to these directories and build it (npm run build)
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
# The script always builds the complete web site, so that the contents of the staging area can be removed at any
# time. The reference documentation for SKIRT 9 and PTS 9 is not generated from source code but unpacked from
# the frozen copies in the staging/frozen directory.
#

# Generate Doxygen input pages from publications database and from smile schema file
mkdir -p root/text-generated
python/makePublicationPages.py root/text/21-Publications ../../ResourcesC/Publications root/text-generated
python/makeSkiFileHelpPages.py ../../SKIRT9/release/MakeUp/schemas root/text-generated
python/makeDownloadPage.py ../../Resources9/Publish root/text-generated

# Unpack the frozen copy of the SKIRT 9 and PTS 9 reference documentation if it is not yet present or out of date
mkdir -p ../stage
for NAME in skirt9 pts9; do
    if [ ! -d ../stage/$NAME ] || [ staging/frozen/$NAME.zip -nt ../stage/$NAME ]; then
        rm -rf ../stage/$NAME
        if ! unzip -q staging/frozen/$NAME.zip -d ../stage; then
            echo "Failed to unpack the frozen documentation in staging/frozen/$NAME.zip"
            rm -rf ../stage/$NAME
            exit 1
        fi
        touch ../stage/$NAME   # unzip restores the original time stamp, which is older than the zip file
    fi
done

# Generate html documentation in the staging area next to our git folder
mkdir -p staging/tagfiles-generated
/Applications/Doxygen.app/Contents/Resources/doxygen staging/doxygen_skirt.txt
/Applications/Doxygen.app/Contents/Resources/doxygen staging/doxygen_pts.txt
/Applications/Doxygen.app/Contents/Resources/doxygen staging/doxygen_root.txt

# Copy the 'mouse over' SKIRT logo
cp staging/SkirtLogoSmall-home.png ../stage/skirt10/
cp staging/SkirtLogoSmall-home.png ../stage/pts10/
cp staging/SkirtLogoSmall-home.png ../stage/root/

# Copy redirecting index.html files
cp staging/index_root.html ../stage/index.html
cp staging/index_skirt.html ../stage/skirt10/index.html
for NAME in makeup9 makeup10; do   # the addresses used by the help menu in the desktop versions of MakeUp
    mkdir -p ../stage/$NAME
    cp staging/index_makeup.html ../stage/$NAME/index.html
done

# Copy the WebMakeUp application, and have it offer just the schema for the SKIRT version documented on the web site
rsync -qrt --delete --exclude /schemas ../../WebMakeUp/build/ ../stage/webmakeup
mkdir -p ../stage/webmakeup/schemas
cp ../../SKIRT9/release/MakeUp/schemas/skirt.smile ../stage/webmakeup/schemas/skirt10.smile
echo '[ { "label": "SKIRT 10", "file": "skirt10.smile" } ]' > ../stage/webmakeup/schemas/index.json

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
