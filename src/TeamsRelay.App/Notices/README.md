# Included licenses and notices

TeamsRelay is licensed under GPL-3.0-only. See `LICENSE` beside `TeamsRelay.exe`.
See `SOURCE.txt` in the GitHub Release ZIPs for the corresponding source.

`DotNet-LICENSE.txt` contains the upstream MIT license for the .NET app host,
`System.Management`, and `System.CodeDom`. The library notices come from the
NuGet versions included in the application. .NET 10 can supply `System.CodeDom`
from the Windows Desktop runtime instead of the NuGet package.

The self-contained ZIP also includes the licenses and notices for the .NET
runtime and Windows Desktop components. The runtime license and notices and
the Windows Desktop license come from the restored runtime packs. The Windows
Desktop runtime pack omits component notices. The copy included here comes
from the [WPF](https://github.com/dotnet/wpf/blob/v10.0.15/THIRD-PARTY-NOTICES.TXT)
and [Windows Forms](https://github.com/dotnet/winforms/blob/v10.0.15/THIRD-PARTY-NOTICES.TXT)
10.0.15 sources. Check those two files and the [MIT license](https://github.com/dotnet/runtime/blob/v10.0.15/LICENSE.TXT)
for upstream changes when updating the .NET SDK.
