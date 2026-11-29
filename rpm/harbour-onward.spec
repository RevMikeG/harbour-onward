Name: harbour-onward
Summary: Native public transport journey planner
Version: 0.3.0
Release: 1
Group: Applications/Navigation
License: GPLv3
Source0: %{name}-%{version}.tar.bz2
BuildRequires: pkgconfig(sailfishapp)
BuildRequires: pkgconfig(Qt5Core)
BuildRequires: pkgconfig(Qt5Qml)
BuildRequires: pkgconfig(Qt5Quick)
BuildRequires: pkgconfig(Qt5Network)
BuildRequires: pkgconfig(Qt5Positioning)
Requires: sailfishsilica-qt5

%description
Native public transport journey planner powered by Transitous.

%prep
%setup -q

%build
%qmake5
%make_build

%install
%qmake5_install

%files
%{_bindir}/%{name}
%{_datadir}/%{name}
%{_datadir}/applications/%{name}.desktop
