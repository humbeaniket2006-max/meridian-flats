; The Windows installer. .github/workflows/windows.yml builds it with: iscc /DV=0.9.4 pack\windows.iss
[Setup]
AppId={{6E1B0C2A-94C5-4E0B-9C57-3F2D7A51F0A4}
AppName=Meridian Flats
AppVersion={#V}
AppVerName=Meridian Flats {#V}
AppPublisher=Aniket
AppPublisherURL=https://github.com/humbeaniket2006-max/meridian-flats
VersionInfoVersion={#V}
; for this user only, so Windows does not ask for an administrator
PrivilegesRequired=lowest
DefaultDirName={autopf}\Meridian Flats
DisableProgramGroupPage=yes
DisableWelcomePage=no
DisableReadyPage=yes
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
MinVersion=10.0
WizardStyle=modern
WizardImageFile=side.bmp
WizardSmallImageFile=small.bmp
SetupIconFile=..\tex\icon.ico
UninstallDisplayIcon={app}\MeridianFlats.exe
UninstallDisplayName=Meridian Flats
Compression=lzma2/max
SolidCompression=yes
LZMAUseSeparateProcess=yes
OutputDir=..\build
OutputBaseFilename=MeridianFlats-Setup
[Messages]
WelcomeLabel2=This installs [name/ver] on your computer.%n%nIt needs about 450 MB. Your ranch is kept when you update or remove the game.
[Tasks]
Name: desktop; Description: "Put an icon on the desktop"
[Files]
Source: "..\build\Meridian Flats\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs
[Icons]
Name: "{autoprograms}\Meridian Flats"; Filename: "{app}\MeridianFlats.exe"
Name: "{autodesktop}\Meridian Flats"; Filename: "{app}\MeridianFlats.exe"; Tasks: desktop
[Run]
Filename: "{app}\MeridianFlats.exe"; Description: "Play Meridian Flats now"; Flags: nowait postinstall skipifsilent
