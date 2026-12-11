using System.Runtime.InteropServices.JavaScript;

namespace HelloUno;

public sealed partial class MainPage : Page
{
	private int _count;

	public MainPage()
	{
		InitializeComponent();

		// The blog passes ?theme=dark|light and posts later theme changes into the frame.
		Loaded += (_, _) => ApplyTheme(HostInterop.GetQueryTheme());
		HostInterop.ListenForTheme(theme => DispatcherQueue.TryEnqueue(() => ApplyTheme(theme)));
	}

	private void ApplyTheme(string? theme) => DarkSwitch.IsOn = theme switch
	{
		"dark" => true,
		"light" => false,
		_ => ActualTheme == ElementTheme.Dark,
	};

	private void OnCountClick(object sender, RoutedEventArgs e)
	{
		_count++;
		CountText.Text = _count == 1 ? "Clicked once" : $"Clicked {_count} times";
	}

	private void OnDarkToggled(object sender, RoutedEventArgs e) =>
		RequestedTheme = DarkSwitch.IsOn ? ElementTheme.Dark : ElementTheme.Light;
}

internal static partial class HostInterop
{
	[JSImport("globalThis.helloUno.queryTheme")]
	internal static partial string? GetQueryTheme();

	[JSImport("globalThis.helloUno.listenForTheme")]
	internal static partial void ListenForTheme([JSMarshalAs<JSType.Function<JSType.String>>] Action<string> callback);
}
