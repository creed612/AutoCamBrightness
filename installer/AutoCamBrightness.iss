#define MyAppName "AutoCamBrightness"
#define MyAppVersion "2.0.0"
#define MyAppPublisher "AutoCamBrightness"
#define MyAppExeName "AutoCamBrightness.exe"

[Setup]
AppId={{B8E6D7A1-4F3C-4B9E-9A5D-2C8F6E1D4A7B}
AppName={#MyAppName}
AppVersion={#MyAppVersion}
AppVerName={#MyAppName} {#MyAppVersion}
AppPublisher={#MyAppPublisher}
DefaultDirName={localappdata}\Programs\{#MyAppName}
DefaultGroupName={#MyAppName}
AllowNoIcons=yes
PrivilegesRequired=lowest
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
OutputDir=..\dist-setup
OutputBaseFilename=AutoCamBrightness-Setup-2.0.0
SetupIconFile=..\assets\app.ico
UninstallDisplayIcon={app}\{#MyAppExeName}
UninstallDisplayName={#MyAppName}
Compression=lzma2/ultra
SolidCompression=yes
WizardStyle=modern
LanguageDetectionMethod=none
CloseApplications=yes
CloseApplicationsFilter=*.exe
RestartApplications=no
AppMutex=Local\AutoCamBrightness_SingleInstance

[Languages]
Name: "turkish"; MessagesFile: "compiler:Languages\Turkish.isl"
Name: "english"; MessagesFile: "compiler:Default.isl"

[CustomMessages]
turkish.InstantShortcutName=Parlaklığı Şimdi Ayarla
english.InstantShortcutName=Adjust Brightness Now
turkish.InstantShortcutDesc=Webcam ile ortam ışığını ölçerek ekran parlaklığını penceresiz ayarlar
english.InstantShortcutDesc=Silently measures ambient light via webcam and adjusts display brightness
turkish.RegisteringTasks=Açılış ve uyanış zamanlanmış görevi kaydediliyor...
english.RegisteringTasks=Registering startup and wake scheduled task...

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"; Flags: unchecked

[Files]
Source: "..\publish\{#MyAppExeName}"; DestDir: "{app}"; Flags: ignoreversion

[Icons]
Name: "{group}\{#MyAppName}"; Filename: "{app}\{#MyAppExeName}"; IconFilename: "{app}\{#MyAppExeName}"
Name: "{group}\{cm:InstantShortcutName}"; Filename: "{app}\{#MyAppExeName}"; Parameters: "--now"; IconFilename: "{app}\{#MyAppExeName}"; Comment: "{cm:InstantShortcutDesc}"
Name: "{autodesktop}\{#MyAppName}"; Filename: "{app}\{#MyAppExeName}"; IconFilename: "{app}\{#MyAppExeName}"; Tasks: desktopicon

[Run]
Filename: "{app}\{#MyAppExeName}"; Parameters: "--install-task"; StatusMsg: "{cm:RegisteringTasks}"; Flags: runhidden waituntilterminated
Filename: "{app}\{#MyAppExeName}"; Description: "{cm:LaunchProgram,{#StringChange(MyAppName, '&', '&&')}}"; Flags: nowait postinstall skipifsilent

[UninstallRun]
Filename: "{app}\{#MyAppExeName}"; Parameters: "--uninstall-task"; Flags: runhidden waituntilterminated; RunOnceId: "UninstallTasks"

[Code]
function IsAppRunning(): Boolean;
var
  WbemLocator, WbemServices, ProcessList: Variant;
  CheckedByWmi: Boolean;
  TmpFile: String;
  Output: AnsiString;
  ResultCode: Integer;
begin
  Result := False;
  CheckedByWmi := False;
  try
    WbemLocator := CreateOleObject('WbemScripting.SWbemLocator');
    WbemServices := WbemLocator.ConnectServer('', 'root\CIMV2');
    ProcessList := WbemServices.ExecQuery('SELECT ProcessId FROM Win32_Process WHERE Name = ''{#MyAppExeName}''');
    Result := (ProcessList.Count > 0);
    CheckedByWmi := True;
  except
    // Fall back to tasklist if WMI is unavailable
  end;

  if CheckedByWmi then
    Exit;

  TmpFile := ExpandConstant('{tmp}\acb_proc_check.txt');
  if Exec(
    ExpandConstant('{cmd}'),
    '/C ""' + ExpandConstant('{sys}\tasklist.exe') + '" /FI "IMAGENAME eq {#MyAppExeName}" /FO CSV /NH > "' + TmpFile + '""',
    '',
    SW_HIDE,
    ewWaitUntilTerminated,
    ResultCode) then
  begin
    if LoadStringFromFile(TmpFile, Output) then
      Result := (Pos(LowerCase('{#MyAppExeName}'), LowerCase(String(Output))) > 0);
    DeleteFile(TmpFile);
  end;
end;

procedure CloseRunningApp();
var
  TaskKillPath: String;
  ResultCode: Integer;
  Attempts: Integer;
begin
  if not IsAppRunning() then
    Exit;

  TaskKillPath := ExpandConstant('{sys}\taskkill.exe');
  Exec(TaskKillPath, '/IM {#MyAppExeName}', '', SW_HIDE, ewWaitUntilTerminated, ResultCode);

  Attempts := 0;
  while IsAppRunning() and (Attempts < 30) do
  begin
    Sleep(200);
    Attempts := Attempts + 1;
  end;

  if IsAppRunning() then
  begin
    Exec(TaskKillPath, '/F /IM {#MyAppExeName}', '', SW_HIDE, ewWaitUntilTerminated, ResultCode);
    Attempts := 0;
    while IsAppRunning() and (Attempts < 10) do
    begin
      Sleep(100);
      Attempts := Attempts + 1;
    end;
  end;
end;

function PrepareToInstall(var NeedsRestart: Boolean): String;
begin
  CloseRunningApp();
  Result := '';
end;

function InitializeUninstall(): Boolean;
begin
  CloseRunningApp();
  Result := True;
end;
