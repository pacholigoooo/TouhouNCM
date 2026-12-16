#ifndef AppVersion
  #error AppVersion must be supplied by scripts/package.cjs
#endif

#define UserDataDir "{localappdata}\Pachi\NcmImmersive"

[Setup]
AppId={{A43B9781-56A8-4F5F-9277-B072764C99A8}
AppName=TouhouNCM
AppVersion={#AppVersion}
AppPublisher=pachi
AppPublisherURL=https://github.com/pacholigoooo/TouhouNCM
AppSupportURL=https://github.com/pacholigoooo/TouhouNCM/issues
AppUpdatesURL=https://github.com/pacholigoooo/TouhouNCM/releases/latest
DefaultDirName={#UserDataDir}
DefaultGroupName=TouhouNCM
PrivilegesRequired=lowest
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
MinVersion=10.0
DisableDirPage=auto
DisableProgramGroupPage=yes
DisableWelcomePage=yes
UsePreviousTasks=yes
OutputDir=..\dist
OutputBaseFilename=TouhouNCM-{#AppVersion}-Setup-x64
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
SetupLogging=yes
CloseApplications=yes
RestartApplications=no
UninstallDisplayName=TouhouNCM
UninstallDisplayIcon={app}\NcmImmersive.exe
VersionInfoVersion={#AppVersion}
VersionInfoDescription=TouhouNCM 安装程序

[Languages]
Name: "chinesesimplified"; MessagesFile: "ChineseSimplified.isl"

[Messages]
ReadyLabel1=为东方众设计的网易云音乐美化包。
ReadyLabel2b=点击“安装”即可完成安装。请先在电脑上安装网易云音乐 Windows 客户端。
FinishedLabel=安装完成。可通过桌面的“网易云音乐 · 沉浸听歌”启动 TouhouNCM。%n%n若网易云由原始入口启动，请先从系统托盘退出，再打开新的快捷方式。

[Tasks]
Name: "desktopicon"; Description: "创建桌面快捷方式"; Flags: checkedonce

[Files]
Source: "..\dist\NcmImmersive.exe"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\LICENSE"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\THIRD_PARTY.md"; DestDir: "{app}"; Flags: ignoreversion
Source: "InnoSetup-LICENSE.txt"; DestDir: "{app}\installer"; Flags: ignoreversion
Source: "..\assets\characters\manifest.json"; DestDir: "{app}\assets\characters"; Flags: ignoreversion

[Icons]
Name: "{autodesktop}\网易云音乐 · 沉浸听歌"; Filename: "{app}\NcmImmersive.exe"; Tasks: desktopicon
Name: "{group}\TouhouNCM"; Filename: "{app}\NcmImmersive.exe"
Name: "{group}\重新选择网易云路径"; Filename: "{app}\NcmImmersive.exe"; Parameters: "--select-client"
Name: "{group}\卸载 TouhouNCM"; Filename: "{uninstallexe}"

[Run]
Filename: "{app}\NcmImmersive.exe"; Description: "启动 TouhouNCM"; Flags: postinstall nowait skipifsilent unchecked

[InstallDelete]
; The ZIP installer used this script before Windows uninstall registration existed.
Type: files; Name: "{app}\Uninstall.ps1"; Check: IsDefaultDir

[UninstallDelete]
Type: files; Name: "{#UserDataDir}\session.txt"
Type: files; Name: "{#UserDataDir}\attach-error.txt"
Type: files; Name: "{#UserDataDir}\caption-region.txt"
Type: files; Name: "{#UserDataDir}\caption-region.txt.tmp"
Type: files; Name: "{code:UpdateCache}\setup-????????????????????????????????.exe"
Type: files; Name: "{code:UpdateCache}\last-install.log"
Type: dirifempty; Name: "{code:UpdateCache}"
Type: dirifempty; Name: "{app}\updates"

[Code]
function IsDefaultDir: Boolean;
begin
  Result := SameText(ExpandConstant('{app}'), ExpandConstant('{#UserDataDir}'));
end;

{ Keep custom installations in sync with ReleaseUpdater.CacheDirectory. }
function UpdateCache(Param: String): String;
begin
  Result := ExpandConstant('{app}\updates');
  if not IsDefaultDir then
    Result := Result + '\TouhouNCM';
end;

function InstalledDir: String;
begin
  if not RegQueryStringValue(HKCU, ExpandConstant(
    'Software\Microsoft\Windows\CurrentVersion\Uninstall\{#SetupSetting("AppId")}_is1'),
    'InstallLocation', Result) or (Result = '') then
    Result := ExpandConstant('{#UserDataDir}');
  Result := RemoveBackslashUnlessRoot(Result);
end;

function StopSession(const Directory: String): Boolean;
var
  Launcher: String;
  ExitCode: Integer;
begin
  Result := True;
  Launcher := AddBackslash(Directory) + 'NcmImmersive.exe';
  if FileExists(Launcher) and
    (FileExists(ExpandConstant('{#UserDataDir}\session.txt')) or
     FileExists(ExpandConstant('{#UserDataDir}\caption-region.txt'))) then
    Result := Exec(Launcher, '--detach', '', SW_HIDE, ewWaitUntilTerminated, ExitCode)
      and (ExitCode = 0);
end;

function PrepareToInstall(var NeedsRestart: Boolean): String;
begin
  Result := '';
  if WizardSilent and (ExpandConstant('{param:TOUHOUNCMAUTO|0}') = '1') then
  begin
    if CheckForMutexes('Local\Pachi.NcmImmersive.Launch,Local\Pachi.NcmImmersive.Mini.Host') then
      Result := '网易云已重新打开，将在下次退出时更新。'
    { A legacy ZIP copy can still request an update to the old default directory. }
    else if not SameText(InstalledDir, ExpandConstant('{app}')) then
      Result := '安装目录与已注册的位置不一致，请从已安装的 TouhouNCM 检查更新。';
    Exit;
  end;
  if not StopSession(InstalledDir) then
    Result := '请先从系统托盘退出网易云音乐，再点击“安装”。';
end;

procedure CurUninstallStepChanged(CurUninstallStep: TUninstallStep);
begin
  if (CurUninstallStep = usUninstall) and not StopSession(ExpandConstant('{app}')) then
    RaiseException('请先从系统托盘退出网易云音乐，再重新卸载。');
end;
