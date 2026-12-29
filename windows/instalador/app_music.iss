; Instalador para Windows, feito com o Inno Setup 6.
; Antes: flutter build windows --release
; Depois: ISCC.exe windows\instalador\app_music.iss
; Sai em build\instalador.

#define Pasta "..\..\build\windows\x64\runner\Release"
#define Programa "app_music.exe"
; A versão vem do pubspec.yaml, pelo programa; "1.0.0+1" vira "1.0.0".
#define VersaoInteira GetStringFileInfo(Pasta + "\" + Programa, "ProductVersion")
#define Versao Copy(VersaoInteira, 1, Pos("+", VersaoInteira + "+") - 1)

[Setup]
; Identifica o aplicativo nas atualizações: nunca mudar.
AppId={{057B597A-6F09-46C9-98AB-03FA179A0515}
AppName=App Music
AppVersion={#Versao}
AppVerName=App Music {#Versao}
VersionInfoVersion={#Versao}
; Só para a pessoa que está usando o computador, sem pedir senha.
PrivilegesRequired=lowest
DefaultDirName={autopf}\App Music
DisableDirPage=yes
DisableProgramGroupPage=yes
DisableReadyPage=yes
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
MinVersion=10.0
SetupIconFile=..\runner\resources\app_icon.ico
UninstallDisplayIcon={app}\{#Programa}
WizardStyle=modern
SolidCompression=yes
OutputDir=..\..\build\instalador
OutputBaseFilename=Instalar App Music

[Languages]
Name: "pt"; MessagesFile: "compiler:Languages\BrazilianPortuguese.isl"

[InstallDelete]
; Tira o que era da versão anterior e a nova não usa mais.
Type: filesandordirs; Name: "{app}\data"

[Files]
Source: "{#Pasta}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs

[Icons]
Name: "{autoprograms}\App Music"; Filename: "{app}\{#Programa}"
Name: "{autodesktop}\App Music"; Filename: "{app}\{#Programa}"

[Run]
Filename: "{app}\{#Programa}"; Description: "{cm:LaunchProgram,App Music}"; Flags: nowait postinstall skipifsilent
