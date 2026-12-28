; KN File Explorer's installer (Inno Setup 6.7.4 or later; 6.6 brought dark mode).
; KN File Explorer is a modified version of Arke (changed 2026-12-27), developed by Khaled Nasr;
; see NOTICE for the original copyright and license terms.
;
;   iscc /DAppVersion=0.4.0 /DArch=x64 /DSourceExe=..\dist\kn-file-explorer-0.4.0.exe /O..\dist installer\kn-file-explorer.iss
;
; `cargo xtask build` runs this when Inno Setup is installed. It installs for the current user by
; default (%LOCALAPPDATA%\Programs\KN File Explorer, no administrator approval); the first dialog also offers
; "all users" (Program Files). Besides the files it only writes the uninstall entry Windows lists
; under Settings > Apps, and for all users KN File Explorer's COM class (see [Registry]).
;
; KN File Explorer's own updater runs a newer setup with /VERYSILENT /SUPPRESSMSGBOXES /NORESTART
; /NOREDIRECTIONGUARD, and /LAUNCH to start KN File Explorer again when it is done (with /BACKGROUND: in the
; background, no window). Without /LAUNCH (KN File Explorer was quit) nothing starts; the next start is the new
; version.
;
; RedirectionGuard (#406): Inno Setup 6.7.0 and later turn on this Windows mitigation for Setup,
; and a process with it can't follow junctions a standard user made (Scoop's `current`: os error
; 448). 6.7.0 to 6.7.3 pass it on to the KN File Explorer started by [Run], and so does 6.7.4 when Setup didn't
; have to ask for elevation, as in a per-user install; KN File Explorer then starts itself again through the
; desktop shell (crates/app/src/platform/windows/redirection_guard.rs). An update is per-user and
; silent, so the updater turns the mitigation off for it (/NOREDIRECTIONGUARD); an install started
; by hand keeps it.
; Uninstalling runs `kn-file-explorer.exe --uninstall --quiet` first, which undoes what KN File Explorer changed itself
; (the search service, "Open folders in KN File Explorer", saved passwords, its data folders). Settings are
; kept or removed as asked; /KEEPSETTINGS or /REMOVESETTINGS answer for the in-app "Remove KN File Explorer".
;
; The program file goes in as kn-file-explorer.exe.new, is started once to see that it runs, and takes the name
; kn-file-explorer.exe by two renames, the old one becoming kn-file-explorer.exe.kept (`PutNewIn`). Left to Inno Setup, the
; old file is deleted before the new one takes its name, and rolling back doesn't bring it back, so
; a rename that failed left no KN File Explorer at all (#1723); and whatever runs from kn-file-explorer.exe had to be ended
; first, with the windows of the programs in KN File Explorer's menu helper (#1739). A running program can be
; renamed, and goes on with the file it started from.
; When an update fails, the old version is there or goes back, and is started again. If no kn-file-explorer.exe
; can be had at all, folders are handed back to File Explorer. Setup's log is kept as
; setup-failed.log beside KN File Explorer's own log, and the download's signature is renamed to .failed: no
; KN File Explorer runs a download without its signature, and one that knows the mark doesn't put that version
; in by itself again (crates/app/src/update.rs, `failed_setups`).

; 6.7.0 to 6.7.3 pass RedirectionGuard on to the programs [Run] starts (see above).
#if Ver < EncodeVer(6,7,4)
  #error Inno Setup 6.7.4 or later is needed (6.7.0 to 6.7.3 pass RedirectionGuard on to KN File Explorer, #406)
#endif

#ifndef AppVersion
  #define AppVersion "0.0.0"
#endif
#ifndef Arch
  #define Arch "x64"
#endif
; Previews only: /DWizardMode=light or dark; releases follow Windows (dynamic).
#ifndef WizardMode
  #define WizardMode "dynamic"
#endif
#ifndef SourceExe
  #error Pass /DSourceExe=<path to kn-file-explorer.exe>
#endif
#if Arch == "arm64"
  #define ArchSuffix "-arm64"
  #define ArchAllowed "arm64"
#else
  #define ArchSuffix ""
  #define ArchAllowed "x64compatible"
#endif

[Setup]
AppId={{17054519-8396-4E13-9561-1B0527154004}
AppName=KN File Explorer
AppVersion={#AppVersion}
AppVerName=KN File Explorer {#AppVersion}
AppPublisher=Khaled Nasr
AppPublisherURL=https://github.com/Khalednasr555/KN-File-Explorer
AppSupportURL=https://github.com/Khalednasr555/KN-File-Explorer/issues
VersionInfoVersion={#Copy(AppVersion, 1, Pos("-", AppVersion + "-") - 1)}
VersionInfoProductName=KN File Explorer
VersionInfoDescription=KN File Explorer setup
VersionInfoCopyright=Copyright (C) 2026 Khaled Nasr (modifications); based on Arke, Copyright (C) 2026 Koimsurai
DefaultDirName={autopf}\KN File Explorer
DisableProgramGroupPage=yes
DisableReadyPage=yes
PrivilegesRequired=lowest
PrivilegesRequiredOverridesAllowed=dialog
ArchitecturesAllowed={#ArchAllowed}
ArchitecturesInstallIn64BitMode={#ArchAllowed}
MinVersion=10.0.17763
OutputBaseFilename=kn-file-explorer-{#AppVersion}{#ArchSuffix}-setup
SetupIconFile=..\crates\app\assets\brand\arke.ico
UninstallDisplayIcon={app}\kn-file-explorer.exe
UninstallDisplayName=KN File Explorer
WizardStyle=modern {#WizardMode}
WizardSizePercent=100
WizardImageFile=wizard-100.bmp,wizard-125.bmp,wizard-150.bmp,wizard-175.bmp,wizard-200.bmp
WizardSmallImageFile=wizard-small-100.bmp,wizard-small-125.bmp,wizard-small-150.bmp,wizard-small-175.bmp,wizard-small-200.bmp
; Dynamic mode takes separate images for dark; the transparent ones work on both backgrounds.
WizardImageFileDynamicDark=wizard-100.bmp,wizard-125.bmp,wizard-150.bmp,wizard-175.bmp,wizard-200.bmp
WizardSmallImageFileDynamicDark=wizard-small-100.bmp,wizard-small-125.bmp,wizard-small-150.bmp,wizard-small-175.bmp,wizard-small-200.bmp
WizardImageAlphaFormat=defined
WizardImageStretch=no
WizardImageBackColor=$fbfbfb
WizardImageBackColorDynamicDark=$272727
Compression=lzma2/max
SolidCompression=yes
; KN File Explorer is asked to quit first (PrepareToInstall). Nothing else is closed: see above.
CloseApplications=no
RestartApplications=no
; A log in the temp folder every time: an update runs unseen, and its log says why it failed.
SetupLogging=yes

; Every language of the app that this Inno Setup has a translation for. Some ship as unofficial
; translations, and which ones differ between versions, so each is added only when its file is
; there. The names are the language codes of the app, lower case without the dash (`ptbr`).
#define ZhTw FileExists(CompilerPath + "Languages\ChineseTraditional.isl")
#define ZhCn FileExists(CompilerPath + "Languages\ChineseSimplified.isl")
#define LangJa FileExists(CompilerPath + "Languages\Japanese.isl")
#define LangDe FileExists(CompilerPath + "Languages\German.isl")
#define LangEs FileExists(CompilerPath + "Languages\Spanish.isl")
#define LangPtBr FileExists(CompilerPath + "Languages\BrazilianPortuguese.isl")
#define LangRu FileExists(CompilerPath + "Languages\Russian.isl")
#define LangFr FileExists(CompilerPath + "Languages\French.isl")
#define LangKo FileExists(CompilerPath + "Languages\Korean.isl")
#define LangTh FileExists(CompilerPath + "Languages\Thai.isl")
#define LangVi FileExists(CompilerPath + "Languages\Vietnamese.isl")
#define LangIt FileExists(CompilerPath + "Languages\Italian.isl")
#define LangPl FileExists(CompilerPath + "Languages\Polish.isl")
#define LangUk FileExists(CompilerPath + "Languages\Ukrainian.isl")
#define LangSk FileExists(CompilerPath + "Languages\Slovak.isl")
#define LangCs FileExists(CompilerPath + "Languages\Czech.isl")
#define LangAr FileExists(CompilerPath + "Languages\Arabic.isl")

; A release build sets ARKE_REQUIRE_ALL_LANGUAGES (the install-inno-setup action does), and then a
; language whose file is missing stops the build instead of being left out of the installer (#2301).
; A local build without it still skips what its Inno Setup lacks.
#define Strict (GetEnv("ARKE_REQUIRE_ALL_LANGUAGES") != "")
#if Strict
#if !ZhTw
#error Languages\ChineseTraditional.isl is missing from Inno Setup
#endif
#if !ZhCn
#error Languages\ChineseSimplified.isl is missing from Inno Setup
#endif
#if !LangJa
#error Languages\Japanese.isl is missing from Inno Setup
#endif
#if !LangDe
#error Languages\German.isl is missing from Inno Setup
#endif
#if !LangEs
#error Languages\Spanish.isl is missing from Inno Setup
#endif
#if !LangPtBr
#error Languages\BrazilianPortuguese.isl is missing from Inno Setup
#endif
#if !LangRu
#error Languages\Russian.isl is missing from Inno Setup
#endif
#if !LangFr
#error Languages\French.isl is missing from Inno Setup
#endif
#if !LangKo
#error Languages\Korean.isl is missing from Inno Setup
#endif
#if !LangTh
#error Languages\Thai.isl is missing from Inno Setup
#endif
#if !LangVi
#error Languages\Vietnamese.isl is missing from Inno Setup
#endif
#if !LangIt
#error Languages\Italian.isl is missing from Inno Setup
#endif
#if !LangPl
#error Languages\Polish.isl is missing from Inno Setup
#endif
#if !LangUk
#error Languages\Ukrainian.isl is missing from Inno Setup
#endif
#if !LangSk
#error Languages\Slovak.isl is missing from Inno Setup
#endif
#if !LangCs
#error Languages\Czech.isl is missing from Inno Setup
#endif
#if !LangAr
#error Languages\Arabic.isl is missing from Inno Setup
#endif
#endif

[Languages]
Name: "en"; MessagesFile: "compiler:Default.isl"
#if ZhTw
Name: "zhtw"; MessagesFile: "compiler:Languages\ChineseTraditional.isl"
#endif
#if ZhCn
Name: "zhcn"; MessagesFile: "compiler:Languages\ChineseSimplified.isl"
#endif
#if LangJa
Name: "ja"; MessagesFile: "compiler:Languages\Japanese.isl"
#endif
#if LangDe
Name: "de"; MessagesFile: "compiler:Languages\German.isl"
#endif
#if LangEs
Name: "es"; MessagesFile: "compiler:Languages\Spanish.isl"
#endif
#if LangPtBr
Name: "ptbr"; MessagesFile: "compiler:Languages\BrazilianPortuguese.isl"
#endif
#if LangRu
Name: "ru"; MessagesFile: "compiler:Languages\Russian.isl"
#endif
#if LangFr
Name: "fr"; MessagesFile: "compiler:Languages\French.isl"
#endif
#if LangKo
Name: "ko"; MessagesFile: "compiler:Languages\Korean.isl"
#endif
#if LangTh
Name: "th"; MessagesFile: "compiler:Languages\Thai.isl"
#endif
#if LangVi
Name: "vi"; MessagesFile: "compiler:Languages\Vietnamese.isl"
#endif
#if LangIt
Name: "it"; MessagesFile: "compiler:Languages\Italian.isl"
#endif
#if LangPl
Name: "pl"; MessagesFile: "compiler:Languages\Polish.isl"
#endif
#if LangUk
Name: "uk"; MessagesFile: "compiler:Languages\Ukrainian.isl"
#endif
#if LangSk
Name: "sk"; MessagesFile: "compiler:Languages\Slovak.isl"
#endif
#if LangCs
Name: "cs"; MessagesFile: "compiler:Languages\Czech.isl"
#endif
#if LangAr
Name: "ar"; MessagesFile: "compiler:Languages\Arabic.isl"
#endif

[Messages]
; The tasks page starts the install (no Ready page), and its button says so.
en.SelectTasksLabel2=Select the additional tasks you would like Setup to perform while installing [name], then click Install.
#if LangAr
ar.SelectTasksLabel2=حدد المهام الإضافية التي تريد أن ينفذها برنامج الإعداد أثناء تثبيت [name]، ثم انقر فوق تثبيت.
#endif
#if Arch == "arm64"
; What Setup says on a PC `ArchitecturesAllowed` leaves out (a Windows too old has a message of its
; own). Its usual text blames the version of Windows (#1507).
en.WindowsVersionNotSupported=This is the ARM64 version of KN File Explorer, for Windows PCs with an ARM processor. This PC needs the other one: kn-file-explorer-setup.exe, on the same download page.
#if ZhTw
zhtw.WindowsVersionNotSupported=這是 KN File Explorer 的 ARM64 版，給使用 ARM 處理器的 Windows 電腦。這台電腦要用另一個安裝檔：同一個下載頁的 kn-file-explorer-setup.exe。
#endif
#if ZhCn
zhcn.WindowsVersionNotSupported=这是 KN File Explorer 的 ARM64 版，给使用 ARM 处理器的 Windows 电脑。这台电脑要用另一个安装包：同一个下载页的 kn-file-explorer-setup.exe。
#endif
#if LangJa
ja.WindowsVersionNotSupported=これは ARM64 版の KN File Explorer です。ARM プロセッサを搭載した Windows PC 用です。この PC には別のインストーラー kn-file-explorer-setup.exe が必要です。同じダウンロードページにあります。
#endif
#if LangDe
de.WindowsVersionNotSupported=Dies ist die ARM64-Version von KN File Explorer für Windows-PCs mit ARM-Prozessor. Dieser PC benötigt die andere Version: kn-file-explorer-setup.exe auf derselben Download-Seite.
#endif
#if LangEs
es.WindowsVersionNotSupported=Esta es la versión ARM64 de KN File Explorer, para PC con Windows y procesador ARM. Este PC necesita la otra: kn-file-explorer-setup.exe, en la misma página de descarga.
#endif
#if LangPtBr
ptbr.WindowsVersionNotSupported=Esta é a versão ARM64 do KN File Explorer, para PCs com Windows e processador ARM. Este PC precisa da outra: kn-file-explorer-setup.exe, na mesma página de download.
#endif
#if LangRu
ru.WindowsVersionNotSupported=Это версия KN File Explorer для ARM64, предназначенная для компьютеров Windows с процессором ARM. Для этого компьютера нужна другая версия: kn-file-explorer-setup.exe на той же странице загрузки.
#endif
#if LangFr
fr.WindowsVersionNotSupported=Ceci est la version ARM64 d'KN File Explorer, pour les PC Windows à processeur ARM. Ce PC a besoin de l'autre version : kn-file-explorer-setup.exe, sur la même page de téléchargement.
#endif
#if LangKo
ko.WindowsVersionNotSupported=이 설치 파일은 ARM 프로세서를 사용하는 Windows PC용 KN File Explorer ARM64 버전입니다. 이 PC에는 같은 다운로드 페이지에 있는 다른 설치 파일인 kn-file-explorer-setup.exe가 필요합니다.
#endif
#if LangTh
th.WindowsVersionNotSupported=นี่คือ KN File Explorer รุ่น ARM64 สำหรับพีซี Windows ที่ใช้โปรเซสเซอร์ ARM พีซีเครื่องนี้ต้องใช้อีกรุ่นหนึ่ง คือ kn-file-explorer-setup.exe ในหน้าดาวน์โหลดเดียวกัน
#endif
#if LangVi
vi.WindowsVersionNotSupported=Đây là bản ARM64 của KN File Explorer, dành cho PC Windows dùng bộ xử lý ARM. PC này cần bản còn lại: kn-file-explorer-setup.exe, trên cùng trang tải xuống.
#endif
#if LangIt
it.WindowsVersionNotSupported=Questa è la versione ARM64 di KN File Explorer, per PC Windows con processore ARM. Questo PC richiede l'altra versione: kn-file-explorer-setup.exe, nella stessa pagina di download.
#endif
#if LangPl
pl.WindowsVersionNotSupported=To jest wersja ARM64 programu KN File Explorer, przeznaczona dla komputerów z systemem Windows i procesorem ARM. Ten komputer wymaga drugiej wersji: kn-file-explorer-setup.exe, na tej samej stronie pobierania.
#endif
#if LangUk
uk.WindowsVersionNotSupported=Це версія KN File Explorer для ARM64, призначена для комп'ютерів Windows із процесором ARM. Цьому комп'ютеру потрібна інша версія: kn-file-explorer-setup.exe на тій самій сторінці завантаження.
#endif
#if LangSk
sk.WindowsVersionNotSupported=Toto je verzia KN File Explorer pre ARM64, určená pre počítače s Windows a procesorom ARM. Tento počítač potrebuje druhú verziu: kn-file-explorer-setup.exe na tej istej stránke na stiahnutie.
#endif
#if LangCs
cs.WindowsVersionNotSupported=Toto je verze KN File Explorer pro ARM64, určená pro počítače s Windows a procesorem ARM. Tento počítač potřebuje druhou verzi: kn-file-explorer-setup.exe na stejné stránce ke stažení.
#endif
#if LangAr
ar.WindowsVersionNotSupported=هذه نسخة ARM64 من KN File Explorer، لأجهزة Windows ذات معالج ARM. هذا الجهاز يحتاج النسخة الأخرى: kn-file-explorer-setup.exe، في صفحة التنزيل نفسها.
#endif
#endif

[CustomMessages]
en.KeepSettings=Keep your KN File Explorer settings, pinned folders and workspaces for next time?
#if ZhTw
zhtw.KeepSettings=要保留 KN File Explorer 的設定、釘選的資料夾和工作區，下次安裝時繼續使用嗎？
#endif
#if ZhCn
zhcn.KeepSettings=要保留 KN File Explorer 的设置、固定的文件夹和工作区，下次安装时继续使用吗？
#endif
#if LangJa
ja.KeepSettings=次回のために、KN File Explorer の設定、ピン留めしたフォルダー、ワークスペースを保持しますか？
#endif
#if LangDe
de.KeepSettings=Sollen Ihre KN File Explorer-Einstellungen, angehefteten Ordner und Arbeitsbereiche für das nächste Mal behalten werden?
#endif
#if LangEs
es.KeepSettings=¿Quieres conservar la configuración de KN File Explorer, las carpetas ancladas y los espacios de trabajo para la próxima vez?
#endif
#if LangPtBr
ptbr.KeepSettings=Manter as configurações do KN File Explorer, as pastas fixadas e os espaços de trabalho para a próxima vez?
#endif
#if LangRu
ru.KeepSettings=Сохранить параметры KN File Explorer, закреплённые папки и рабочие области для следующего раза?
#endif
#if LangFr
fr.KeepSettings=Conserver les paramètres d'KN File Explorer, les dossiers épinglés et les espaces de travail pour la prochaine fois ?
#endif
#if LangKo
ko.KeepSettings=다음에 사용할 수 있도록 KN File Explorer 설정, 고정한 폴더, 작업 영역을 보관하시겠습니까?
#endif
#if LangTh
th.KeepSettings=เก็บการตั้งค่า KN File Explorer โฟลเดอร์ที่ปักหมุด และพื้นที่ทำงานไว้สำหรับครั้งถัดไปหรือไม่
#endif
#if LangVi
vi.KeepSettings=Giữ lại cài đặt KN File Explorer, các thư mục đã ghim và không gian làm việc cho lần sau?
#endif
#if LangIt
it.KeepSettings=Mantenere le impostazioni di KN File Explorer, le cartelle fissate e le aree di lavoro per la prossima volta?
#endif
#if LangPl
pl.KeepSettings=Zachować ustawienia KN File Explorer, przypięte foldery i obszary robocze na następny raz?
#endif
#if LangUk
uk.KeepSettings=Зберегти параметри KN File Explorer, закріплені папки та робочі області на наступний раз?
#endif
#if LangSk
sk.KeepSettings=Ponechať nastavenia KN File Explorer, pripnuté priečinky a pracovné priestory na budúce?
#endif
#if LangCs
cs.KeepSettings=Ponechat nastavení KN File Explorer, připnuté složky a pracovní prostory pro příště?
#endif
#if LangAr
ar.KeepSettings=هل تريد الاحتفاظ بإعدادات KN File Explorer والمجلدات المثبتة ومساحات العمل للمرة القادمة؟
#endif

[Tasks]
; Shortcuts are made on a first install only (`Updating`, #1712): Setup would otherwise tick this
; again as the last install left it and bring back a shortcut the user deleted or moved.
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"; Flags: unchecked

[Files]
Source: "{#SourceExe}"; DestDir: "{app}"; DestName: "kn-file-explorer.exe.new"; Flags: ignoreversion; AfterInstall: PutNewIn

[UninstallDelete]
; Setup only knows kn-file-explorer.exe.new.
Type: files; Name: "{app}\kn-file-explorer.exe"
Type: files; Name: "{app}\kn-file-explorer.exe.kept*"

[Icons]
; The installed copy's AppUserModelID (`crates/platform/src/windows/app_id.rs`): pinned from
; these, KN File Explorer shares the taskbar button of its windows (#589).
; An update makes none (`Updating`): one the user deleted stays deleted, one they moved stays where
; it is, and one that is there isn't touched (it points at the same kn-file-explorer.exe).
Name: "{autoprograms}\KN File Explorer"; Filename: "{app}\kn-file-explorer.exe"; AppUserModelID: "KhaledNasr.KNFileExplorer"; Check: IsFirstInstall
Name: "{autodesktop}\KN File Explorer"; Filename: "{app}\kn-file-explorer.exe"; AppUserModelID: "KhaledNasr.KNFileExplorer"; Tasks: desktopicon; Check: IsFirstInstall

[Registry]
; All users only (#451): "Open folders in KN File Explorer" points folders at KN File Explorer's COM class from HKCU, but a
; program running as administrator doesn't read per-user COM classes, so it got "Class not
; registered". The class in HKLM lets it reach KN File Explorer; RunAs "Interactive User" makes COM start
; kn-file-explorer.exe as the signed-in user, never as administrator. On its own (the setting off) nothing uses
; it. Uninstalling deletes both keys.
Root: HKLM; Subkey: "Software\Classes\CLSID\{{CD3DBB0A-7586-46A2-B4F3-5648259BA85F}"; ValueType: string; ValueName: ""; ValueData: "KN File Explorer"; Flags: uninsdeletekey; Check: IsAdminInstallMode
Root: HKLM; Subkey: "Software\Classes\CLSID\{{CD3DBB0A-7586-46A2-B4F3-5648259BA85F}"; ValueType: string; ValueName: "AppID"; ValueData: "{{CD3DBB0A-7586-46A2-B4F3-5648259BA85F}"; Check: IsAdminInstallMode
Root: HKLM; Subkey: "Software\Classes\CLSID\{{CD3DBB0A-7586-46A2-B4F3-5648259BA85F}\LocalServer32"; ValueType: string; ValueName: ""; ValueData: """{app}\kn-file-explorer.exe"""; Check: IsAdminInstallMode
Root: HKLM; Subkey: "Software\Classes\AppID\{{CD3DBB0A-7586-46A2-B4F3-5648259BA85F}"; ValueType: string; ValueName: "RunAs"; ValueData: "Interactive User"; Flags: uninsdeletekey; Check: IsAdminInstallMode

[Run]
; Each KN File Explorer started here says so (`--from-setup`, and 0 in `--after-update 0`): it starts itself
; again through the desktop shell, or the programs it opens stay tied to Setup (#414).
Filename: "{app}\kn-file-explorer.exe"; Parameters: "--from-setup"; Description: "{cm:LaunchProgram,KN File Explorer}"; Flags: nowait postinstall skipifsilent runasoriginaluser
; After an update KN File Explorer reopens the tabs that were open (`--after-update`; 0: the old process is
; already gone, there is nothing to wait for).
Filename: "{app}\kn-file-explorer.exe"; Parameters: "--after-update 0"; Check: LaunchAfterUpdate; Flags: nowait runasoriginaluser
; Updated while KN File Explorer ran in the background with no window open: back in the background.
Filename: "{app}\kn-file-explorer.exe"; Parameters: "--from-setup --background"; Check: LaunchInBackground; Flags: nowait runasoriginaluser

[Code]
const
  UninstallKey = 'Software\Microsoft\Windows\CurrentVersion\Uninstall\{17054519-8396-4E13-9561-1B0527154004}_is1';
  { Setup's exit code when the old version is back although the files went in. }
  ExitPutBack = 100;

var
  KeepSettings: Boolean;
  { The program file, the name the old one gets, and the version Windows lists for it. }
  Exe, Kept, KeptVersion: String;
  { The new program file is in place and starts. }
  Installed: Boolean;
  { [Run] starts whatever kn-file-explorer.exe is there, the old one too. }
  StartedByRun: Boolean;
  { An KN File Explorer of this install mode is there already (set before anything is installed: Setup writes
    its own entry at the end). }
  Updating: Boolean;

function HasParam(Name: String): Boolean;
begin
  Result := Pos(Uppercase(Name), Uppercase(GetCmdTail)) > 0;
end;

{ For [Icons]: a Check names a function. }
function IsFirstInstall: Boolean;
begin
  Result := not Updating;
end;

{ An update has nothing to ask on the tasks page: its only task is a shortcut, and an update makes
  none. The page would offer the box ticked as the last install left it (#1712). }
function ShouldSkipPage(PageID: Integer): Boolean;
begin
  Result := (PageID = wpSelectTasks) and RegKeyExists(HKA, UninstallKey);
end;

{ KN File Explorer's updater passes /LAUNCH so the new version starts when the silent update is done. }
function LaunchAfterUpdate: Boolean;
begin
  Result := WizardSilent and HasParam('/LAUNCH') and not HasParam('/BACKGROUND');
end;

{ /LAUNCH /BACKGROUND: KN File Explorer ran in the background with no window, and goes back to that. }
function LaunchInBackground: Boolean;
begin
  Result := WizardSilent and HasParam('/LAUNCH') and HasParam('/BACKGROUND');
end;

{ Without the Ready page, the page before it starts the install: say so on its button. }
procedure CurPageChanged(CurPageID: Integer);
begin
  if CurPageID = wpSelectTasks then
    WizardForm.NextButton.Caption := SetupMessage(msgButtonInstall);
end;

{ Renames a file, trying for up to 10 s: security software may have it open for a moment. }
function RenamePatiently(From, Target: String): Boolean;
var
  I: Integer;
begin
  for I := 1 to 20 do
  begin
    Result := RenameFile(From, Target);
    if Result then
      Break;
    Sleep(500);
  end;
  Log(Format('%s to %s: %d', [ExtractFileName(From), ExtractFileName(Target), Ord(Result)]));
end;

{ Frees the name kn-file-explorer.exe.kept. What an update before left there is deleted, or moved aside while
  something still runs from it; the next KN File Explorer that starts deletes those too
  (crates/app/src/update.rs, `clean_up_old`). }
procedure FreeKept;
var
  I: Integer;
begin
  for I := 1 to 99 do
    DeleteFile(Kept + IntToStr(I));
  if not FileExists(Kept) or DeleteFile(Kept) then
    Exit;
  for I := 1 to 99 do
    if not FileExists(Kept + IntToStr(I)) and RenameFile(Kept, Kept + IntToStr(I)) then
      Break;
end;

{ Puts the old program file back when there is none. Returns whether there is one now. }
function PutOldBack: Boolean;
begin
  Result := FileExists(Exe) or (FileExists(Kept) and RenamePatiently(Kept, Exe));
end;

{ Deletes `Key`\command when it starts this program file, and the keys above it once they are
  empty (an empty one hides Windows' own), up to but not including `Top`. }
function HandBack(Key, Top: String): Boolean;
var
  Command: String;
begin
  Result := False;
  if not RegQueryStringValue(HKCU, Key + '\command', '', Command) then
    Exit;
  if Pos(Lowercase('"' + Exe + '"'), Lowercase(Command)) <> 1 then
    Exit;
  Result := True;
  RegDeleteKeyIncludingSubkeys(HKCU, Key + '\command');
  while (CompareText(Key, Top) <> 0) and RegDeleteKeyIfEmpty(HKCU, Key) do
    Key := ExtractFileDir(Key);
  Log('Handed back to File Explorer: ' + Key);
end;

{ Removes the copy of Windows' "Open in new window" that KN File Explorer gives a place Win+E opens
  (home_specs in crates/core/src/folder_handler.rs), when it is still exactly that. Anything else
  in the key leaves all of it: it runs File Explorer as it is, and a key with no command would not
  (#2539). }
procedure HandBackHome(Clsid: String);
var
  Key, Text: String;
  Flags: Cardinal;
  Values, Keys: TArrayOfString;
begin
  Key := 'Software\Classes\CLSID\' + Clsid + '\shell\opennewwindow';
  if not RegGetValueNames(HKCU, Key, Values) or (GetArrayLength(Values) <> 3) then
    Exit;
  if not RegGetSubkeyNames(HKCU, Key, Keys) or (GetArrayLength(Keys) <> 1) then
    Exit;
  if not RegQueryDWordValue(HKCU, Key, 'LaunchExplorerFlags', Flags) or (Flags <> 1) then
    Exit;
  if not RegQueryStringValue(HKCU, Key, 'OnlyInBrowserWindow', Text) or (Text <> '') then
    Exit;
  if not RegQueryStringValue(HKCU, Key, 'MultiSelectModel', Text) or (Text <> 'Document') then
    Exit;
  if not RegGetValueNames(HKCU, Key + '\command', Values) or (GetArrayLength(Values) <> 1) then
    Exit;
  if not RegGetSubkeyNames(HKCU, Key + '\command', Keys) or (GetArrayLength(Keys) <> 0) then
    Exit;
  if not RegQueryStringValue(HKCU, Key + '\command', 'DelegateExecute', Text)
    or (CompareText(Text, '{11dbb47c-a525-400b-9e80-a54615a090c0}') <> 0) then
    Exit;
  RegDeleteKeyIncludingSubkeys(HKCU, Key);
  repeat
    Key := ExtractFileDir(Key);
  until (CompareText(Key, 'Software\Classes\CLSID') = 0) or not RegDeleteKeyIfEmpty(HKCU, Key);
end;

{ No KN File Explorer is left to open folders with: File Explorer opens them again, and Win+E. What
  `kn-file-explorer --restore-explorer` does, for when there is no program to run
  (crates/core/src/folder_handler.rs). The setting and KN File Explorer's own record of what was there before
  stay, so an KN File Explorer installed later takes folders over again. }
procedure HandFoldersBack;
var
  Opened, NewWindow: Boolean;
begin
  Opened := HandBack('Software\Classes\Folder\shell\open', 'Software\Classes\Folder');
  HandBack('Software\Classes\Folder\shell\explore', 'Software\Classes\Folder');
  NewWindow := HandBack('Software\Classes\Folder\shell\opennewwindow', 'Software\Classes\Folder');
  HandBack('Software\Classes\CLSID\{52205fd8-5dfb-447d-801a-d0b52f2e83e1}\shell\opennewwindow',
    'Software\Classes\CLSID');
  { These name no program: only beside verbs that were this install's, as another install may
    still want them. }
  if not (Opened or NewWindow) then
    Exit;
  HandBackHome('{679f85cb-0220-4080-b29b-5540cc05aab6}');
  HandBackHome('{f874310e-b6b7-47dc-bc84-b9e6b38f5903}');
  HandBackHome('{20D04FE0-3AEA-1069-A2D8-08002B30309D}');
end;

{ Ask a running KN File Explorer to quit. Nothing happens when none is running. }
function PrepareToInstall(var NeedsRestart: Boolean): String;
var
  Code: Integer;
begin
  Result := '';
  Exe := ExpandConstant('{app}\kn-file-explorer.exe');
  Kept := Exe + '.kept';
  Updating := RegKeyExists(HKA, UninstallKey);
  if not RegQueryStringValue(HKA, UninstallKey, 'DisplayVersion', KeptVersion) then
    KeptVersion := '';
  if FileExists(Exe) then
  begin
    { Returns once KN File Explorer is gone (up to 10 s). What still runs keeps the old file. }
    Exec(Exe, '--quit', '', SW_HIDE, ewWaitUntilTerminated, Code);
  end;
end;

{ The new program file is there as kn-file-explorer.exe.new (before [Run]): it takes the place of the old one if
  it starts, which security software may prevent. On a first install there is nothing to lose. }
procedure PutNewIn;
var
  New: String;
  Code: Integer;
begin
  StartedByRun := True;
  New := Exe + '.new';
  if Exec(New, '--version', '', SW_HIDE, ewWaitUntilTerminated, Code) and (Code = 0)
    or not FileExists(Exe) and not FileExists(Kept) then
  begin
    if not FileExists(Exe) then
      Installed := RenamePatiently(New, Exe)
    else
    begin
      FreeKept;
      Installed := RenamePatiently(Exe, Kept) and RenamePatiently(New, Exe);
    end;
  end
  else
    Log(Format('The new version does not start: %d', [Code]));
  if Installed then
    Exit;
  PutOldBack;
  DeleteFile(New);
  { By hand: the last page says KN File Explorer was installed. }
  if not WizardSilent then
    MsgBox(SetupMessage(msgSetupAborted), mbError, MB_OK);
end;

{ What is done after a failure, with the old version back or not. }
procedure AfterFailure(Back: Boolean);
var
  Code: Integer;
  Source, Arguments: String;
begin
  { KN File Explorer would find the download again and put it in by itself, over and over. The file itself is
    in use while Setup runs. }
  Source := ExpandConstant('{srcexe}');
  if Pos('\kn file explorer\updates\', Lowercase(Source)) > 0 then
  begin
    DeleteFile(Source + '.failed');
    RenameFile(Source + '.minisig', Source + '.failed');
  end;
  { Windows' list of apps got the new version's number when the files went in. }
  if Back and (KeptVersion <> '') then
    RegWriteStringValue(HKA, UninstallKey, 'DisplayVersion', KeptVersion);
  if not Back then
    HandFoldersBack
  else if not StartedByRun and WizardSilent and HasParam('/LAUNCH') then
  begin
    Arguments := '--after-update 0';
    if HasParam('/BACKGROUND') then
      Arguments := '--from-setup --background';
    ExecAsOriginalUser(Exe, Arguments, '', SW_SHOWNORMAL, ewNoWait, Code);
  end;
  Log(Format('KN File Explorer was not installed. The version from before is there: %d', [Ord(Back)]));
  if DirExists(ExpandConstant('{localappdata}\KN File Explorer')) then
    FileCopy(ExpandConstant('{log}'), ExpandConstant('{localappdata}\KN File Explorer\setup-failed.log'), False);
end;

{ The last thing Setup does, after a failure and a cancel too. }
procedure DeinitializeSetup;
var
  Back: Boolean;
begin
  if Exe = '' then
    Exit;
  { Looked at again: the new one may be gone by now, before or after [Run] tried to start it. }
  if not FileExists(Exe) then
  begin
    Installed := False;
    StartedByRun := False;
  end;
  Back := PutOldBack;
  { Stays while something still runs from it. }
  if Installed and Back then
    DeleteFile(Kept);
  if not Installed or not Back then
    AfterFailure(Back);
end;

function GetCustomSetupExitCode: Integer;
begin
  Result := 0;
  if not Installed or not FileExists(Exe) then
    Result := ExitPutBack;
end;

procedure CurUninstallStepChanged(CurUninstallStep: TUninstallStep);
var
  Params: String;
  Code, I: Integer;
begin
  if CurUninstallStep = usUninstall then
  begin
    if HasParam('/KEEPSETTINGS') then
      KeepSettings := True
    else if HasParam('/REMOVESETTINGS') then
      KeepSettings := False
    else if UninstallSilent then
      KeepSettings := True
    else
      KeepSettings := MsgBox(CustomMessage('KeepSettings'), mbConfirmation, MB_YESNO) = IDYES;
    Params := '--uninstall --quiet';
    if KeepSettings then
      Params := Params + ' --keep-settings';
    Exec(ExpandConstant('{app}\kn-file-explorer.exe'), Params, '', SW_HIDE, ewWaitUntilTerminated, Code);
    { KN File Explorer has quit, but Windows may hold its exe a moment longer: wait until it can go. }
    for I := 1 to 30 do
    begin
      if not FileExists(ExpandConstant('{app}\kn-file-explorer.exe')) then
        Break;
      if DeleteFile(ExpandConstant('{app}\kn-file-explorer.exe')) then
        Break;
      Sleep(500);
    end;
  end;
  { There was no kn-file-explorer.exe to undo it (#1723): folders would stay with a program that is gone. }
  if CurUninstallStep = usPostUninstall then
  begin
    Exe := ExpandConstant('{app}\kn-file-explorer.exe');
    if not FileExists(Exe) then
      HandFoldersBack;
  end;
end;
