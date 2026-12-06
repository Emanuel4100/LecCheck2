; LecCheck's setup for Windows (Inno Setup 6), built by scripts/windows_build.ps1
; from `flutter build windows --release` (with the VC++ runtime copied in).
;
; It installs for the current user only, so it never asks for admin rights, in
; %LOCALAPPDATA%\Programs\LecCheck. The same setup updates LecCheck: the app
; downloads it, checks its SHA-256 and runs it with
; /VERYSILENT /NORESTART /RELAUNCH=1 /LOG=... (lib/core/update/windows_install.dart):
; no window unless something fails.
;
; Never change AppId: Windows and the setup know an installed LecCheck by it.
; The data (%APPDATA%\LecCheck) is never touched, except when the person
; uninstalling says yes to deleting it (asked, No by default; never silently).

#ifndef AppVersion
  #define AppVersion "0.0.0-dev"
#endif
; Numbers only (major.minor.patch.build), for the setup's file properties.
#ifndef AppNumericVersion
  #define AppNumericVersion "0.0.0.0"
#endif
#ifndef BuildDir
  #define BuildDir "..\..\build\windows\x64\runner\Release"
#endif
#ifndef OutputDir
  #define OutputDir "..\..\build\windows\installer"
#endif

; Held by the running app (windows/runner/main.cpp).
#define AppMutex "LecCheck.com.leccheck.app"
; The app window's class (windows/runner/win32_window.h), to ask it to close.
#define AppWindowClass "LECCHECK_WINDOW"
; Wizard images for 100-200 % display scale, from design/make_installer_images.ps1.
#define Scales(Name) "images\" + Name + "-100.bmp,images\" + Name + "-125.bmp,images\" + Name + "-150.bmp,images\" + Name + "-175.bmp,images\" + Name + "-200.bmp"

[Setup]
AppId={{7D49E649-14CD-4DF2-BE7F-7EC3EA3FF682}
AppName=LecCheck
AppVersion={#AppVersion}
AppVerName=LecCheck {#AppVersion}
; What Installed apps shows as the publisher (the copyright stays the author's).
AppPublisher=LecCheck
AppPublisherURL=https://github.com/Emanuel4100/LecCheck2
AppSupportURL=https://github.com/Emanuel4100/LecCheck2/issues
AppUpdatesURL=https://github.com/Emanuel4100/LecCheck2/releases
AppCopyright=Copyright (C) 2026 Emanuel. Licensed under the GNU GPL v3 or later.
VersionInfoVersion={#AppNumericVersion}
VersionInfoProductVersion={#AppNumericVersion}
VersionInfoProductTextVersion={#AppVersion}
VersionInfoDescription=LecCheck setup
DefaultDirName={localappdata}\Programs\LecCheck
; Few clicks: no folder, Start menu folder or "Ready to install" pages. The
; folder is per user and fixed; the desktop icon page stays.
DisableDirPage=yes
DisableProgramGroupPage=yes
DisableReadyPage=yes
PrivilegesRequired=lowest
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
; Windows 10 1903: the time zone comes from Windows' own ICU (icu.dll).
MinVersion=10.0.18362
WizardStyle=modern
WizardImageFile={#Scales("wizard")}
WizardSmallImageFile={#Scales("small")}
SetupIconFile=..\runner\resources\app_icon.ico
UninstallDisplayIcon={app}\leccheck.exe
UninstallDisplayName=LecCheck
OutputDir={#OutputDir}
OutputBaseFilename=LecCheck-{#AppVersion}-windows-setup
Compression=lzma2/max
SolidCompression=yes
; The code below waits for LecCheck to close instead.
CloseApplications=no
RestartApplications=no
; One setup at a time.
SetupMutex=LecCheckSetup.com.leccheck.app
ShowLanguageDialog=auto

[Languages]
Name: "en"; MessagesFile: "compiler:Default.isl"
Name: "he"; MessagesFile: "compiler:Languages\Hebrew.isl"

[CustomMessages]
en.CloseLecCheck=LecCheck is open. Close it, then choose OK to continue.
he.CloseLecCheck=LecCheck פתוחה. סגרו אותה ובחרו "אישור" כדי להמשיך.
en.DeleteData=Also delete your LecCheck data on this computer?%n%nThis removes your semesters, courses, attendance, settings and backups saved here. If you sync with an account, your data stays in the account. It can't be undone.%n%nChoose No to keep it for a later install.
he.DeleteData=למחוק גם את הנתונים של LecCheck במחשב הזה?%n%nפעולה זו מוחקת את הסמסטרים, הקורסים, הנוכחות, ההגדרות והגיבויים השמורים כאן. אם אתם מסנכרנים עם חשבון, הנתונים נשארים בחשבון. אי אפשר לבטל את המחיקה.%n%nבחרו "לא" כדי לשמור אותם להתקנה הבאה.

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"; Flags: unchecked

[InstallDelete]
; Flutter's assets are replaced whole, so none of an older version's stay.
Type: filesandordirs; Name: "{app}\data"

[Files]
Source: "{#BuildDir}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
; The same app id as the running app (main.cpp), so a pinned LecCheck and the
; open one are one taskbar button.
Name: "{autoprograms}\LecCheck"; Filename: "{app}\leccheck.exe"; AppUserModelID: "com.leccheck.app"
Name: "{autodesktop}\LecCheck"; Filename: "{app}\leccheck.exe"; AppUserModelID: "com.leccheck.app"; Tasks: desktopicon

[Run]
Filename: "{app}\leccheck.exe"; Description: "{cm:LaunchProgram,LecCheck}"; Flags: nowait postinstall skipifsilent
; An update from inside the app: open the new version.
Filename: "{app}\leccheck.exe"; Flags: nowait; Check: Relaunch

[Code]
function Relaunch: Boolean;
begin
  Result := ExpandConstant('{param:RELAUNCH|0}') = '1';
end;

{ Whether LecCheck is closed, waiting up to Seconds for it to close. }
function LecCheckClosed(Seconds: Integer): Boolean;
var
  I: Integer;
begin
  for I := 1 to Seconds * 2 do
  begin
    if not CheckForMutexes('{#AppMutex}') then
    begin
      Result := True;
      Exit;
    end;
    Sleep(500);
  end;
  Result := not CheckForMutexes('{#AppMutex}');
end;

{ Asks an open LecCheck to close, as its window's close button does (the
  window saves its place), and waits up to Seconds for it. }
function CloseLecCheck(Seconds: Integer): Boolean;
var
  Wnd: HWND;
begin
  Result := LecCheckClosed(0);
  if Result then
    Exit;
  Wnd := FindWindowByClassName('{#AppWindowClass}');
  if Wnd <> 0 then
    PostMessage(Wnd, 16 { WM_CLOSE }, 0, 0);
  Result := LecCheckClosed(Seconds);
end;

{ An update from inside the app quits LecCheck right after starting this
  setup: wait for it. Started by hand while LecCheck is open: close it, and
  ask only if it doesn't close. }
function PrepareToInstall(var NeedsRestart: Boolean): String;
begin
  Result := '';
  if WizardSilent then
  begin
    if not LecCheckClosed(30) then
      Result := CustomMessage('CloseLecCheck');
    Exit;
  end;
  if CloseLecCheck(10) then
    Exit;
  while not LecCheckClosed(1) do
    if MsgBox(CustomMessage('CloseLecCheck'), mbInformation, MB_OKCANCEL) = IDCANCEL then
    begin
      Result := CustomMessage('CloseLecCheck');
      Exit;
    end;
end;

function InitializeUninstall: Boolean;
begin
  Result := True;
  if not UninstallSilent and CloseLecCheck(10) then
    Exit;
  while not LecCheckClosed(1) do
  begin
    if UninstallSilent then
    begin
      Result := False;
      Exit;
    end;
    if MsgBox(CustomMessage('CloseLecCheck'), mbInformation, MB_OKCANCEL) = IDCANCEL then
    begin
      Result := False;
      Exit;
    end;
  end;
end;

{ After uninstalling by hand: offer to delete the data too, No by default.
  Never in a silent uninstall. The data is %APPDATA%\LecCheck (database,
  settings, sign-in, snapshots, window place); downloaded updates are in
  %LOCALAPPDATA%\LecCheck (not Programs\LecCheck, which is the app). }
procedure CurUninstallStepChanged(CurUninstallStep: TUninstallStep);
begin
  if (CurUninstallStep <> usPostUninstall) or UninstallSilent then
    Exit;
  if not DirExists(ExpandConstant('{userappdata}\LecCheck')) then
    Exit;
  if MsgBox(CustomMessage('DeleteData'), mbConfirmation, MB_YESNO or MB_DEFBUTTON2) = IDYES then
  begin
    DelTree(ExpandConstant('{userappdata}\LecCheck'), True, True, True);
    DelTree(ExpandConstant('{localappdata}\LecCheck'), True, True, True);
  end;
end;
