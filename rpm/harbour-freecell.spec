Name:       harbour-freecell
Summary:    Classic FreeCell Solitaire for Sailfish OS
Version:    0.1
Release:    1
License:    MIT
URL:        https://github.com/veskuh/harbour-freecell
Source0:    %{name}-%{version}.tar.bz2
Requires:   sailfishsilica-qt5 >= 0.10.9
BuildRequires:  pkgconfig(sailfishapp) >= 1.0.2
BuildRequires:  pkgconfig(Qt5Core)
BuildRequires:  pkgconfig(Qt5Qml)
BuildRequires:  pkgconfig(Qt5Quick)
BuildRequires:  desktop-file-utils

%description
Classic FreeCell solitaire card game for Sailfish OS featuring standard numbered
Microsoft FreeCell deals, supermoves, tap-to-move and drag-and-drop controls,
unlimited undo, hints, and a classic green felt card table.

%prep
%setup -q -n %{name}-%{version}

%build
%qmake5
%make_build

%install
%qmake5_install
for sz in 86x86 108x108 128x128 172x172; do
    install -D -m 0644 "icons/${sz}/%{name}.png" \
        "%{buildroot}%{_datadir}/icons/hicolor/${sz}/apps/%{name}.png"
done
desktop-file-install --delete-original \
    --dir %{buildroot}%{_datadir}/applications \
    %{buildroot}%{_datadir}/applications/*.desktop

%files
%defattr(-,root,root,-)
%{_bindir}/%{name}
%{_datadir}/%{name}
%{_datadir}/applications/%{name}.desktop
%{_datadir}/icons/hicolor/*/apps/%{name}.png
