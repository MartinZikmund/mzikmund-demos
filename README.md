# mzikmund-demos

Interactive [Uno Platform](https://platform.uno) WebAssembly demos that run inside posts on [mzikmund.dev](https://mzikmund.dev).

It's one small Uno app with a WebAssembly head and no extras (no Hosting, DI or networking). The query string picks what it shows:

```
https://cdn.mzikmund.dev/demos/<commit>/?demo=easing&theme=dark
```

| Demo | What it shows |
|---|---|
| `theming` | Real Fluent controls. Switch the sample's theme, drag the corner radius, type a name and Save. |
| `easing` | Every WinUI easing function and mode, animated by a Storyboard while a marker rides the curve. |
| `layout` | StackPanel vs. Grid: orientation, columns, item count, spacing and alignment, with the XAML it produces. |

An unknown or missing `demo` shows a picker listing everything in the catalog.

## How the blog uses it

A post embeds a demo with a shortcode on its own line:

```markdown
[demo name="easing"]
```

The blog renders a light poster (title, description, download size, **Run**, **Open in new tab**, **View source**). Nothing loads until the reader clicks Run. Then an iframe pointing at this app replaces the poster.

The blog gets everything it needs from **`demos.json`** at the root of the published site. That file is generated from [`src/MZikmund.Demos/demos.json`](src/MZikmund.Demos/demos.json), the one list of demos in this repo:

```json
{
	"name": "easing",
	"title": "Easing function playground",
	"description": "Pick an easing function, tweak its duration and watch a Storyboard animate it.",
	"height": 370,
	"source": "Demos/Easing"
}
```

- `name` is what `?demo=` and `[demo name="…"]` use. Matching ignores case.
- `title` and `description` show on the blog's poster and in the app's picker.
- `height` is the default frame height in pixels (a post can override it with `height="…"`). Make it fit the demo's content at a ~740 px wide frame, so the post has no empty band under the demo.
- `source` is the demo's folder (or file) relative to `src/MZikmund.Demos`.

At build time [`DemoCatalog.targets`](src/MZikmund.Demos/DemoCatalog.targets) turns `source` into a `sourceUrl` pinned to the commit being built (`GITHUB_SHA` in Actions, `main` locally), for example `https://github.com/MartinZikmund/mzikmund-demos/tree/<sha>/src/MZikmund.Demos/Demos/Easing`. The result is embedded in the app (for the picker and its own "View source" link) and copied to `wwwroot/demos.json`. The publish workflow also adds `downloadSizeMb`, the Brotli size of the whole host. So the app, the blog and the deployed code can't disagree.

When the app is opened directly rather than inside a post, a footer links to the demo's source on GitHub. Inside a post, the blog's command bar has that link instead.

## Add a demo

1. Create a folder under `src/MZikmund.Demos/Demos/`, e.g. `Demos/Brushes/`, with a `UserControl` such as `BrushesDemo.xaml` and its code-behind (namespace `MZikmund.Demos.Demos`). Wrap the content in a `ScrollViewer` and use `Padding="20"` like the others, and add a `Narrow` visual state for phones (see `EasingDemo.xaml`).
2. Register it in `DemoShell.xaml.cs`:
   ```csharp
   ["brushes"] = () => new BrushesDemo(),
   ```
3. Add an entry to `src/MZikmund.Demos/demos.json` with `name`, `title`, `description`, `height` and `source` (`"Demos/Brushes"`).
4. Run it locally (below) and set `height` to the content's height at a ~740 px wide window.
5. Merge to `main`. The publish workflow uploads a new build; point the blog's `Demos:BaseUrl` at it (see below), and the demo is ready for `[demo name="brushes"]`.

A name in `demos.json` without a registered view isn't offered by the app's picker, and a registered view without a `demos.json` entry is unreachable.

## Run locally

You need the .NET SDK from [`global.json`](global.json) and the `wasm-tools` workload (`dotnet workload install wasm-tools`).

```bash
cd src/MZikmund.Demos
dotnet run -f net10.0-browserwasm
```

Then open the URL it prints with a demo and theme, e.g. `http://localhost:5000/?demo=easing&theme=dark`. Without `theme` the app follows the OS (`prefers-color-scheme`).

To try the blog against a local build, publish and serve the output on port 5199, which is the blog's `Demos:BaseUrl` in development:

```bash
dotnet publish src/MZikmund.Demos -c Release -f net10.0-browserwasm -o publish
npx http-server publish/wwwroot -p 5199 --brotli
```

Any static server works as long as it serves `.wasm` as `application/wasm`.

## Publishing

[`publish.yml`](.github/workflows/publish.yml) runs on every push to `main` and on demand:

1. Publishes the app in Release (interpreter mode, IL trimming, XAML resource trimming, invariant globalization).
2. Stages the files. Anything Uno precompressed is uploaded as its Brotli bytes under the original name with `Content-Encoding: br`. Blob Storage does no content negotiation, and Front Door only compresses files up to 8 MB, which `dotnet.native.wasm` and the app assembly exceed. Every browser that runs WebAssembly accepts Brotli over HTTPS.
3. Uploads to the `demos` container under `<commit-sha-12>/` with an explicit `Content-Type` per extension and `Cache-Control: public, max-age=31536000, immutable`. Every path is versioned, so even `index.html` and `demos.json` never change.
4. Writes the new base URL to the job summary.

Nothing is live until the blog's `Demos:BaseUrl` (App Service setting `Demos__BaseUrl`) points at the new URL. Old builds stay where they are, so rolling back is a settings change.

[`build.yml`](.github/workflows/build.yml) builds pull requests and checks `demos.json`, without uploading anything.

## One-time Azure setup

The storage account behind `cdn.mzikmund.dev` hosts the files. The workflow signs in with OpenID Connect, so there are no keys to rotate.

1. **App registration**: create one (or reuse one) in Microsoft Entra ID and add a **federated credential**: *GitHub Actions deploying Azure resources*, organization `MartinZikmund`, repository `mzikmund-demos`, entity *Branch*, branch `main`.
2. **Role**: give that app **Storage Blob Data Contributor** on the storage account.
3. **Container**: create a container named `demos` with public access level **Blob** (anonymous read for blobs only). The workflow uploads to it but doesn't create it, since setting public access needs management-plane rights.
4. **Repository secrets** (Settings → Secrets and variables → Actions):
   - `AZURE_CLIENT_ID`: the app registration's client ID
   - `AZURE_TENANT_ID`: the directory (tenant) ID
   - `AZURE_SUBSCRIPTION_ID`: the subscription that holds the storage account
5. **Repository variable** `DEMOS_STORAGE_ACCOUNT`: the storage account's name. The workflow stops with a clear error if any of these are missing.
6. **Front Door**: make sure a route serves `/demos/*` from the storage origin (the same route as `/media/*` works). Compression on the route is fine, since Front Door passes responses that already carry `Content-Encoding` through, and caching should honour the origin's `Cache-Control`.
7. Run **Publish** once (Actions → Publish → Run workflow) and set the blog's `Demos__BaseUrl` to the URL in the job summary.

## License

[MIT](LICENSE)
