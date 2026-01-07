# SWU Card Inserter – DaVinci Resolve (Windows)

## What This Does
This script automatically inserts Star Wars: Unlimited card images into a DaVinci Resolve timeline based on timeline markers.

Place markers such as:

```
sor 82
```

Run the script, and the matching card image is downloaded (once), cached, and inserted at the marker position on V3.

---

## Installation

1. Close DaVinci Resolve.  
2. Extract the ZIP folder anywhere (Desktop is fine).  
3. Right-click:
   ```
   Install-SWU.ps1
   ```
   then select:
   ```
   Run with PowerShell
   ```
4. If Windows blocks script execution:  
   - Open PowerShell  
   - Run:
     ```
     Set-ExecutionPolicy -Scope CurrentUser RemoteSigned
     ```
   - Close PowerShell  
   - Run `Install-SWU.ps1` again  
5. Open DaVinci Resolve.  
6. Go to:
   ```
   Workspace → Scripts → Utility
   ```
   You should now see:
   ```
   SWU_Card_Inserter
   ```

---

## Usage

1. Open a project and timeline in DaVinci Resolve.  
2. Add timeline markers where cards should appear. Marker **name** MUST follow:

```
<setCode> <cardNumber>
```

Examples:
```
sor 82
sor 14
twi 103
```

3. Ensure Video Track 3 (V3) is unlocked.  
4. Run:
   ```
   Workspace → Scripts → Utility → SWU_Card_Inserter
   ```
5. The script will:
   - Scan all markers  
   - Download missing card images  
   - Insert cards on V3  
   - Skip markers already populated on V3  

---

## Cache Location

```
%APPDATA%\Blackmagic Design\DaVinci Resolve\SWU_Cards_Cache
```

---

## Uninstall

Right-click:
```
Uninstall-SWU.ps1
```
→ Run with PowerShell

---

## Troubleshooting

- Script not appearing? Restart Resolve and check:
  ```
  Workspace → Scripts → Utility
  ```

- Nothing inserts? Check marker spelling, ensure V3 is unlocked.

- Duplicate cards? The script only skips clips already on V3.
