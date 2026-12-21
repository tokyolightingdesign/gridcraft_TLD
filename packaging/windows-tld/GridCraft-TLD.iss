; GridCraft TLD版 のインストーラー (Inno Setup 6)。build-tld.ps1 から /D で値を渡してコンパイルする。
; 利用者ごとのインストール (管理者権限は不要): %LOCALAPPDATA%\Programs\GridCraft-TLD
; 公式の GridCraft (MSI) とは別のアプリとして入る (ProgID・登録名・アンインストール項目が別)。
; 関連付けは「プログラムから開く」と「既定のアプリ」の候補に出すだけで、既定そのものは変えない。

#ifndef AppVersion
  #error AppVersion を /DAppVersion=... で渡してください (build-tld.ps1 を使う)
#endif
#ifndef NumVersion
  #error NumVersion を /DNumVersion=... で渡してください
#endif
#ifndef StageDir
  #error StageDir を /DStageDir=... で渡してください
#endif
#ifndef OutputDir
  #error OutputDir を /DOutputDir=... で渡してください
#endif
#ifndef IconFile
  #error IconFile を /DIconFile=... で渡してください
#endif
#ifndef SourceCommit
  #define SourceCommit "unknown"
#endif

#define AppNameJa "GridCraft TLD版"
#define AppDescJa "パスワード付き保存に対応した GridCraft"

[Setup]
; AppId は版をまたいで固定 (変えると上書き更新ではなく別アプリになる)
AppId={{6C1E4B7A-2F3D-4E8B-9A51-0D7C3B2E9F14}
AppName={#AppNameJa}
AppVersion={#AppVersion}
AppVerName={#AppNameJa} {#AppVersion}
AppPublisher=Tokyo Lighting Design (社内配布)
AppComments=GridCraft (Apache-2.0 / MIT) に「パスワード付きで保存」を加えた社内版。ソース: github.com/tokyolightingdesign/gridcraft_TLD ({#SourceCommit})
AppCopyright=Copyright (c) the GridCraft authors. MIT OR Apache-2.0.
DefaultDirName={autopf}\GridCraft-TLD
DisableDirPage=yes
DisableProgramGroupPage=yes
DisableWelcomePage=no
PrivilegesRequired=lowest
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
MinVersion=10.0
OutputDir={#OutputDir}
OutputBaseFilename=GridCraft-TLD-Setup-{#AppVersion}
SetupIconFile={#IconFile}
UninstallDisplayIcon={app}\gridcraft.exe
UninstallDisplayName={#AppNameJa}
WizardStyle=modern
Compression=lzma2/ultra64
SolidCompression=yes
ChangesAssociations=yes
CloseApplications=yes
RestartApplications=no
VersionInfoVersion={#NumVersion}
VersionInfoProductName={#AppNameJa}
VersionInfoProductVersion={#NumVersion}
VersionInfoDescription={#AppNameJa} セットアップ
VersionInfoCompany=Tokyo Lighting Design

[Languages]
Name: "ja"; MessagesFile: "compiler:Languages\Japanese.isl"

[Tasks]
Name: "assoc"; Description: "Excel ファイル (.xlsx など) と CSV の「プログラムから開く」に {#AppNameJa} を出す"
Name: "desktopicon"; Description: "デスクトップにショートカットを作る"; Flags: unchecked

[Files]
Source: "{#StageDir}\gridcraft.exe"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#StageDir}\gridcraft-cli.exe"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#StageDir}\README-TLD.txt"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#StageDir}\build-info.txt"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#StageDir}\licences\*"; DestDir: "{app}\licences"; Flags: ignoreversion recursesubdirs

[InstallDelete]
; 手作業で入れていた頃の登録スクリプト (インストーラー版では不要)
Type: files; Name: "{app}\register-file-association.ps1"
Type: files; Name: "{app}\unregister-file-association.ps1"

[Icons]
Name: "{autoprograms}\{#AppNameJa}"; Filename: "{app}\gridcraft.exe"; WorkingDir: "{app}"; Comment: "{#AppDescJa}"
Name: "{autoprograms}\{#AppNameJa} の説明"; Filename: "{app}\README-TLD.txt"
Name: "{autodesktop}\{#AppNameJa}"; Filename: "{app}\gridcraft.exe"; WorkingDir: "{app}"; Comment: "{#AppDescJa}"; Tasks: desktopicon

[Registry]
; ---- ProgID: ブック (.xlsx .xlsm .xlsb .ods)
Root: HKA; Subkey: "Software\Classes\GridCraftTLD.Workbook"; ValueType: string; ValueName: ""; ValueData: "{#AppNameJa} ワークブック"; Flags: uninsdeletekey; Tasks: assoc
Root: HKA; Subkey: "Software\Classes\GridCraftTLD.Workbook\DefaultIcon"; ValueType: string; ValueName: ""; ValueData: """{app}\gridcraft.exe"",0"; Tasks: assoc
Root: HKA; Subkey: "Software\Classes\GridCraftTLD.Workbook\shell\open"; ValueType: string; ValueName: "FriendlyAppName"; ValueData: "{#AppNameJa}"; Tasks: assoc
Root: HKA; Subkey: "Software\Classes\GridCraftTLD.Workbook\shell\open\command"; ValueType: string; ValueName: ""; ValueData: """{app}\gridcraft.exe"" ""%1"""; Tasks: assoc
Root: HKA; Subkey: "Software\Classes\GridCraftTLD.Workbook\Application"; ValueType: string; ValueName: "ApplicationName"; ValueData: "{#AppNameJa}"; Tasks: assoc
Root: HKA; Subkey: "Software\Classes\GridCraftTLD.Workbook\Application"; ValueType: string; ValueName: "ApplicationDescription"; ValueData: "{#AppDescJa}"; Tasks: assoc
Root: HKA; Subkey: "Software\Classes\GridCraftTLD.Workbook\Application"; ValueType: string; ValueName: "ApplicationIcon"; ValueData: """{app}\gridcraft.exe"",0"; Tasks: assoc
; ---- ProgID: テキスト データ (.csv .tsv)
Root: HKA; Subkey: "Software\Classes\GridCraftTLD.TextData"; ValueType: string; ValueName: ""; ValueData: "{#AppNameJa} テキスト データ"; Flags: uninsdeletekey; Tasks: assoc
Root: HKA; Subkey: "Software\Classes\GridCraftTLD.TextData\DefaultIcon"; ValueType: string; ValueName: ""; ValueData: """{app}\gridcraft.exe"",0"; Tasks: assoc
Root: HKA; Subkey: "Software\Classes\GridCraftTLD.TextData\shell\open"; ValueType: string; ValueName: "FriendlyAppName"; ValueData: "{#AppNameJa}"; Tasks: assoc
Root: HKA; Subkey: "Software\Classes\GridCraftTLD.TextData\shell\open\command"; ValueType: string; ValueName: ""; ValueData: """{app}\gridcraft.exe"" ""%1"""; Tasks: assoc
Root: HKA; Subkey: "Software\Classes\GridCraftTLD.TextData\Application"; ValueType: string; ValueName: "ApplicationName"; ValueData: "{#AppNameJa}"; Tasks: assoc
Root: HKA; Subkey: "Software\Classes\GridCraftTLD.TextData\Application"; ValueType: string; ValueName: "ApplicationDescription"; ValueData: "{#AppDescJa}"; Tasks: assoc
Root: HKA; Subkey: "Software\Classes\GridCraftTLD.TextData\Application"; ValueType: string; ValueName: "ApplicationIcon"; ValueData: """{app}\gridcraft.exe"",0"; Tasks: assoc
; ---- 「プログラムから開く」の候補 (値の名前だけが使われる。既定のアプリは変えない)
; ValueType: none は値を作らない (キーだけ) ので、空文字の値で登録する
Root: HKA; Subkey: "Software\Classes\.xlsx\OpenWithProgids"; ValueType: string; ValueName: "GridCraftTLD.Workbook"; ValueData: ""; Flags: uninsdeletevalue; Tasks: assoc
Root: HKA; Subkey: "Software\Classes\.xlsm\OpenWithProgids"; ValueType: string; ValueName: "GridCraftTLD.Workbook"; ValueData: ""; Flags: uninsdeletevalue; Tasks: assoc
Root: HKA; Subkey: "Software\Classes\.xlsb\OpenWithProgids"; ValueType: string; ValueName: "GridCraftTLD.Workbook"; ValueData: ""; Flags: uninsdeletevalue; Tasks: assoc
Root: HKA; Subkey: "Software\Classes\.ods\OpenWithProgids"; ValueType: string; ValueName: "GridCraftTLD.Workbook"; ValueData: ""; Flags: uninsdeletevalue; Tasks: assoc
Root: HKA; Subkey: "Software\Classes\.csv\OpenWithProgids"; ValueType: string; ValueName: "GridCraftTLD.TextData"; ValueData: ""; Flags: uninsdeletevalue; Tasks: assoc
Root: HKA; Subkey: "Software\Classes\.tsv\OpenWithProgids"; ValueType: string; ValueName: "GridCraftTLD.TextData"; ValueData: ""; Flags: uninsdeletevalue; Tasks: assoc
; ---- 設定 › 既定のアプリ に出す登録
Root: HKA; Subkey: "Software\GridCraftTLD"; Flags: uninsdeletekeyifempty; Tasks: assoc
Root: HKA; Subkey: "Software\GridCraftTLD\Capabilities"; ValueType: string; ValueName: "ApplicationName"; ValueData: "{#AppNameJa}"; Flags: uninsdeletekey; Tasks: assoc
Root: HKA; Subkey: "Software\GridCraftTLD\Capabilities"; ValueType: string; ValueName: "ApplicationDescription"; ValueData: "{#AppDescJa}"; Tasks: assoc
Root: HKA; Subkey: "Software\GridCraftTLD\Capabilities"; ValueType: string; ValueName: "ApplicationIcon"; ValueData: """{app}\gridcraft.exe"",0"; Tasks: assoc
Root: HKA; Subkey: "Software\GridCraftTLD\Capabilities\FileAssociations"; ValueType: string; ValueName: ".xlsx"; ValueData: "GridCraftTLD.Workbook"; Tasks: assoc
Root: HKA; Subkey: "Software\GridCraftTLD\Capabilities\FileAssociations"; ValueType: string; ValueName: ".xlsm"; ValueData: "GridCraftTLD.Workbook"; Tasks: assoc
Root: HKA; Subkey: "Software\GridCraftTLD\Capabilities\FileAssociations"; ValueType: string; ValueName: ".xlsb"; ValueData: "GridCraftTLD.Workbook"; Tasks: assoc
Root: HKA; Subkey: "Software\GridCraftTLD\Capabilities\FileAssociations"; ValueType: string; ValueName: ".ods"; ValueData: "GridCraftTLD.Workbook"; Tasks: assoc
Root: HKA; Subkey: "Software\GridCraftTLD\Capabilities\FileAssociations"; ValueType: string; ValueName: ".csv"; ValueData: "GridCraftTLD.TextData"; Tasks: assoc
Root: HKA; Subkey: "Software\GridCraftTLD\Capabilities\FileAssociations"; ValueType: string; ValueName: ".tsv"; ValueData: "GridCraftTLD.TextData"; Tasks: assoc
Root: HKA; Subkey: "Software\RegisteredApplications"; ValueType: string; ValueName: "{#AppNameJa}"; ValueData: "Software\GridCraftTLD\Capabilities"; Flags: uninsdeletevalue; Tasks: assoc

[Run]
Filename: "{app}\gridcraft.exe"; Description: "{#AppNameJa} を起動する"; Flags: nowait postinstall skipifsilent
