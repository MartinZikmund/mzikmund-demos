namespace HelloUno;

public partial class App : Application
{
	public App()
	{
		InitializeComponent();
	}

	protected override void OnLaunched(LaunchActivatedEventArgs args)
	{
		Window window = new();
		window.Content = new MainPage();
		window.Activate();
	}
}
