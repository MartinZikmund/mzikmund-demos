using Uno.UI.Hosting;

var host = UnoPlatformHostBuilder.Create()
	.App(() => new HelloUno.App())
	.UseWebAssembly()
	.Build();

await host.RunAsync();
