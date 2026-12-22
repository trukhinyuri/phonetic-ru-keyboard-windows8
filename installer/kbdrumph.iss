; Setup program for the "Russian - QWERTY (Mac)" keyboard layout.
;
; It carries the same files as the zip and runs the same scripts, so both
; packages install the layout in the same way. Setup adds what winget and
; Settings > Apps need: a silent installation, exit codes and an uninstall entry.
;
; build.ps1 -Installer compiles it and passes these defines.

#ifndef AppVersion
  #error Compile this file with build.ps1 -Installer
#endif
#ifndef PackageDir
  #error Compile this file with build.ps1 -Installer
#endif

#define AppName "Russian - QWERTY (Mac) keyboard layout"
#define AppUrl "https://github.com/trukhinyuri/russian-phonetic-keyboard-windows"

[Setup]
AppId={{BACEDB74-F1BA-4600-8E29-C74C7D45E3A7}
AppName={#AppName}
AppVersion={#AppVersion}
AppVerName={#AppName} {#AppVersion}
AppPublisher=Yuri Trukhin
AppPublisherURL={#AppUrl}
AppSupportURL={#AppUrl}/issues
AppUpdatesURL={#AppUrl}/releases
VersionInfoVersion={#AppVersion}
UninstallDisplayName={#AppName}
DefaultDirName={autopf}\Russian QWERTY Mac Layout
DisableDirPage=yes
DisableProgramGroupPage=yes
; x64compatible does not match Windows 10 on ARM64, which cannot run x64 programs.
ArchitecturesInstallIn64BitMode=x64compatible or arm64
MinVersion=10.0
PrivilegesRequired=admin
; Install.ps1 replaces a layout DLL that is in use by itself.
CloseApplications=no
SetupLogging=yes
WizardStyle=modern
SolidCompression=yes

[Languages]
Name: "en"; MessagesFile: "compiler:Default.isl"
Name: "ru"; MessagesFile: "compiler:Languages\Russian.isl"

[Messages]
en.FinishedLabelNoIcons=[name] is installed. Press Win+Space to switch to it. If an open application does not offer it yet, sign out and back in.
ru.FinishedLabelNoIcons=Раскладка [name] установлена. Переключиться на неё: Win+Пробел. Если открытая программа её ещё не видит, выйдите из системы и войдите снова.

[CustomMessages]
en.MachineFailed=The keyboard layout could not be installed.
ru.MachineFailed=Не удалось установить раскладку.
en.UserFailed=The layout is installed, but it could not be added to your input methods. Add it in Settings > Time & language > Language & region > Russian > Keyboards.
ru.UserFailed=Раскладка установлена, но не добавлена в ваши способы ввода. Добавьте её сами: Параметры > Время и язык > Язык и регион > Русский > Клавиатуры.
en.UninstallFailed=The keyboard layout could not be removed completely. It stays in the list of installed apps, so you can try again.
ru.UninstallFailed=Не удалось полностью удалить раскладку. Она осталась в списке установленных приложений, удаление можно повторить.

[Files]
Source: "{#PackageDir}\Install.ps1"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#PackageDir}\Uninstall.ps1"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#PackageDir}\arm64\kbdrumph.dll"; DestDir: "{app}\arm64"; Flags: ignoreversion
Source: "{#PackageDir}\amd64\kbdrumph.dll"; DestDir: "{app}\amd64"; Flags: ignoreversion
Source: "{#PackageDir}\x86\kbdrumph.dll"; DestDir: "{app}\x86"; Flags: ignoreversion
Source: "{#PackageDir}\wow64\kbdrumph.dll"; DestDir: "{app}\wow64"; Flags: ignoreversion
Source: "{#PackageDir}\LICENSE"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#PackageDir}\NOTICE"; DestDir: "{app}"; Flags: ignoreversion

[Code]
const
  { Returned when the layout is installed but not in the user's input methods. }
  UserStepFailed = 10;

var
  CustomExitCode: Integer;

function PowerShell: String;
begin
  Result := ExpandConstant('{sys}\WindowsPowerShell\v1.0\powershell.exe');
end;

function ScriptParams(const Script, Options: String): String;
begin
  Result := '-NoProfile -NonInteractive -ExecutionPolicy Bypass -File "' + Script + '" ' + Options;
end;

{ The machine-wide step runs before Setup copies anything. When it fails, Setup
  stops with exit code 7 and leaves no entry in the list of installed apps. }
function PrepareToInstall(var NeedsRestart: Boolean): String;
var
  Dir, LogFile: String;
  Lines: TArrayOfString;
  ResultCode, I: Integer;
begin
  Result := '';
  ExtractTemporaryFiles('{app}\Install.ps1');
  ExtractTemporaryFiles('{app}\arm64\kbdrumph.dll');
  ExtractTemporaryFiles('{app}\amd64\kbdrumph.dll');
  ExtractTemporaryFiles('{app}\x86\kbdrumph.dll');
  ExtractTemporaryFiles('{app}\wow64\kbdrumph.dll');
  { Setup keeps the unexpanded constant as the folder name. }
  Dir := ExpandConstant('{tmp}') + '\{app}';
  LogFile := ExpandConstant('{tmp}\machine.log');

  if not Exec(PowerShell, ScriptParams(Dir + '\Install.ps1', '-MachineOnly -LogFile "' + LogFile + '"'),
    '', SW_HIDE, ewWaitUntilTerminated, ResultCode) then
    Result := CustomMessage('MachineFailed') + #13#10 + SysErrorMessage(ResultCode)
  else if ResultCode <> 0 then
    Result := CustomMessage('MachineFailed');

  if LoadStringsFromFile(LogFile, Lines) then
    for I := 0 to GetArrayLength(Lines) - 1 do begin
      Log('Install.ps1: ' + Lines[I]);
      if Result <> '' then
        Result := Result + #13#10 + Lines[I];
    end;
end;

{ Input methods belong to a user, so this step runs as the user who started
  Setup, even when another account approved the administrator prompt. }
procedure CurStepChanged(CurStep: TSetupStep);
var
  ResultCode: Integer;
  Started: Boolean;
begin
  if CurStep <> ssPostInstall then
    Exit;
  Started := ExecAsOriginalUser(PowerShell, ScriptParams(ExpandConstant('{app}\Install.ps1'), '-UserOnly'),
    '', SW_HIDE, ewWaitUntilTerminated, ResultCode);
  if not Started or (ResultCode <> 0) then begin
    Log(Format('Install.ps1 -UserOnly failed, code %d', [ResultCode]));
    CustomExitCode := UserStepFailed;
    SuppressibleMsgBox(CustomMessage('UserFailed'), mbError, MB_OK, IDOK);
  end;
end;

function GetCustomSetupExitCode: Integer;
begin
  Result := CustomExitCode;
end;

procedure CurUninstallStepChanged(CurUninstallStep: TUninstallStep);
var
  ResultCode: Integer;
  Started: Boolean;
begin
  if CurUninstallStep <> usUninstall then
    Exit;
  Started := Exec(PowerShell, ScriptParams(ExpandConstant('{app}\Uninstall.ps1'), ''),
    '', SW_HIDE, ewWaitUntilTerminated, ResultCode);
  if not Started or (ResultCode <> 0) then begin
    Log(Format('Uninstall.ps1 failed, code %d', [ResultCode]));
    SuppressibleMsgBox(CustomMessage('UninstallFailed'), mbError, MB_OK, IDOK);
    { Keeps the files and the entry, and returns an exit code other than 0. }
    Abort;
  end;
end;
