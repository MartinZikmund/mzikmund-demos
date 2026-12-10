using System.Runtime.InteropServices.JavaScript;
using MZikmund.Demos.Demos;

namespace MZikmund.Demos;

/// <summary>
/// Root of the window: hosts one demo picked by name and applies the theme the embedding page asked for.
/// </summary>
public sealed partial class DemoShell : UserControl
{
	private const string RepositoryUrl = "https://github.com/MartinZikmund/mzikmund-demos";

	private static readonly Dictionary<string, Func<UIElement>> Registry = new(StringComparer.OrdinalIgnoreCase)
	{
		["theming"] = () => new ThemingDemo(),
		["easing"] = () => new EasingDemo(),
		["layout"] = () => new LayoutDemo(),
	};

	private readonly bool _embedded;

	public DemoShell(HostQuery query)
	{
		InitializeComponent();
		RequestedTheme = query.Theme;

		var hasHost = JSHost.GlobalThis.HasProperty("mzDemos");
		_embedded = hasHost && HostInterop.IsEmbedded();
		Show(query.Demo);

		if (hasHost)
		{
			HostInterop.ListenForTheme(theme =>
				DispatcherQueue.TryEnqueue(() => RequestedTheme = HostQuery.ParseTheme(theme)));
		}
	}

	internal static IEnumerable<DemoInfo> Available =>
		DemoCatalog.All.Where(demo => Registry.ContainsKey(demo.Name));

	public void Show(string? name)
	{
		Root.Children.Clear();
		var demo = name is null ? null : Available.FirstOrDefault(d => string.Equals(d.Name, name, StringComparison.OrdinalIgnoreCase));
		Root.Children.Add(demo is not null
			? Registry[demo.Name]()
			: new UnknownDemoView(name, this));

		SourceLink.NavigateUri = new Uri(demo?.SourceUrl ?? RepositoryUrl);
		SourceBar.Visibility = _embedded ? Visibility.Collapsed : Visibility.Visible;
	}
}
