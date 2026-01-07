SWU Card Inserter – DaVinci Resolve (Windows)

WHAT THIS DOES
--------------
This script automatically inserts Star Wars: Unlimited card images
into a DaVinci Resolve timeline based on timeline markers.

You place markers like:
  sor 82

Run the script, and the matching card image is downloaded (once),
cached, and inserted at the marker position on V3.


INSTALLATION
------------
1) Close DaVinci Resolve

2) Extract this ZIP somewhere (Desktop is fine)

3) Right-click:
     Install-SWU.ps1
   and choose:
     "Run with PowerShell"

4) If Windows warns about scripts:
   - Open PowerShell
   - Run:
       Set-ExecutionPolicy -Scope CurrentUser RemoteSigned
   - Close PowerShell
   - Run Install-SWU.ps1 again

5) Open DaVinci Resolve

6) Go to:
     Workspace → Scripts → Utility
   You should see:
     SWU_Card_Inserter


USAGE (IMPORTANT)
-----------------
1) Open a project and timeline in DaVinci Resolve

2) Add timeline markers where you want cards to appear
   Marker NAME format MUST be:

     <setCode> <cardNumber>

   Examples:
     sor 82
     sor 14
     twi 103

   - setCode = lowercase card set code
   - cardNumber = numeric card ID

3) Make sure Video Track 3 (V3) is UNLOCKED

4) Run the script:
     Workspace → Scripts → Utility → SWU_Card_Inserter

5) The script will:
   - Scan ALL markers
   - Download missing card images
   - Insert each card on V3 at the marker position
   - Skip markers where a clip already exists on V3

6) Restart the script at any time:
   - Already-inserted cards will NOT be duplicated


NOTES / LIMITATIONS
-------------------
- This is designed for DaVinci Resolve FREE
- No Fusion, no masking, no cropping
- Images are inserted as-is
- Card images are cached locally after first download
- Marker names must be exactly two parts (space separated)


CACHE LOCATION
--------------
Card images are stored here:
  %APPDATA%\Blackmagic Design\DaVinci Resolve\SWU_Cards_Cache

You can delete this folder at any time to force re-downloads.


UNINSTALL
---------
To remove the script:
- Right-click Uninstall-SWU.ps1 → Run with PowerShell

(Cache folder is NOT deleted automatically.)


TROUBLESHOOTING
---------------
• Script does not appear?
  - Restart DaVinci Resolve
  - Check Workspace → Scripts → Utility

• Nothing inserts?
  - Check marker spelling
  - Ensure V3 is unlocked
  - Ensure marker NAME is exactly: setCode space number

• Cards duplicate?
  - The script only skips clips that already exist ON V3
  - If you move clips to another track, rerunning will reinsert them


AUTHOR / NOTES
--------------
This script is intended to speed up SWU video workflows
by avoiding manual card placement.

No external dependencies required.
