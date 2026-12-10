using System.Text.Json;
using System.Text.Json.Serialization;

namespace MZikmund.Demos;

/// <summary>
/// One entry of demos.json, as the build writes it (with <c>sourceUrl</c> pinned to the built commit).
/// </summary>
public sealed record DemoInfo(string Name, string Title, string Description, int Height, string? SourceUrl);

/// <summary>
/// The demos listed in demos.json. The blog reads the same file from the published site, so the two can't disagree.
/// </summary>
public static class DemoCatalog
{
	private static readonly Lazy<IReadOnlyList<DemoInfo>> Demos = new(Load);

	public static IReadOnlyList<DemoInfo> All => Demos.Value;

	public static DemoInfo? Find(string name) =>
		All.FirstOrDefault(demo => string.Equals(demo.Name, name, StringComparison.OrdinalIgnoreCase));

	private static DemoInfo[] Load()
	{
		using var stream = typeof(DemoCatalog).Assembly.GetManifestResourceStream("demos.json")
			?? throw new InvalidOperationException("demos.json is not embedded; check DemoCatalog.targets.");
		return JsonSerializer.Deserialize(stream, DemoCatalogJsonContext.Default.DemoInfoArray) ?? [];
	}
}

[JsonSourceGenerationOptions(PropertyNamingPolicy = JsonKnownNamingPolicy.CamelCase)]
[JsonSerializable(typeof(DemoInfo[]))]
internal sealed partial class DemoCatalogJsonContext : JsonSerializerContext;
