# mzikmund-demos

Interactive [Uno Platform](https://platform.uno) WebAssembly demos that run inside posts on [mzikmund.dev](https://mzikmund.dev).

There are two kinds:

- **Host demos**: one small shared Uno app ([`src/MZikmund.Demos`](src/MZikmund.Demos)) with a WebAssembly head and no extras (no Hosting, DI or networking). The query string picks what it shows. Most demos belong here, since readers download the host once and it serves them all.
- **Standalone apps**: independent Uno apps under [`standalone/`](standalone), each with its own project and optionally its own `global.json`, for demos that need other packages, features or an Uno.Sdk version the host doesn't use.

```
https://cdn.mzikmund.dev/demos/index.html?demo=easing&theme=dark
https://cdn.mzikmund.dev/demos/standalone/hello-uno/index.html?theme=dark
```

`main` is always live at `https://cdn.mzikmund.dev/demos/`, which is the blog's `Demos:BaseUrl`. Blob Storage serves no default document, so links name `index.html` explicitly; the folder URL alone returns 404.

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
[demo app="hello-uno"]
```

`name` picks a host demo, `app` a standalone app. Any other allow-listed WebAssembly app can be embedded with `[demo src="https://…" title="…" source="…"]`.

The blog renders a light poster (title, description, download size, **Run**, **Open in new tab**, **View source**). Nothing loads until the reader clicks Run. Then an iframe pointing at this app replaces the poster.

The blog gets everything it needs from **`demos.json`** at `https://cdn.mzikmund.dev/demos/demos.json`. Its host entries come from [`src/MZikmund.Demos/demos.json`](src/MZikmund.Demos/demos.json), the one list of host demos in this repo:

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

At build time [`DemoCatalog.targets`](src/MZikmund.Demos/DemoCatalog.targets) turns `source` into a `sourceUrl` pinned to the commit being built (`GITHUB_SHA` in Actions, `main` locally), for example `https://github.com/MartinZikmund/mzikmund-demos/tree/<sha>/src/MZikmund.Demos/Demos/Easing`. The result is embedded in the app (for the picker and its own "View source" link) and copied to `wwwroot/demos.json`. The publish workflow then adds `downloadSizeMb`, the Brotli size of the whole host, and appends one entry per standalone app (see below). So the app, the blog and the deployed code can't disagree.

Standalone apps appear in the same file with `"kind": "app"`, so the blog makes one request for everything, and an app only shows up there once its files are uploaded:

```json
{
	"name": "hello-uno",
	"kind": "app",
	"title": "Hello, Uno",
	"description": "A tiny standalone Uno Platform app: a counter and a theme switch, running as WebAssembly.",
	"height": 320,
	"sourceUrl": "https://github.com/MartinZikmund/mzikmund-demos/tree/<sha>/standalone/hello-uno",
	"downloadSizeMb": 12.3
}
```

Entries without `kind` are host demos. Host demos and apps are looked up separately, so a name can't clash.

When the app is opened directly rather than inside a post, a footer links to the demo's source on GitHub. Inside a post, the blog's command bar has that link instead.

## Add a demo

1. Create a folder under `src/MZikmund.Demos/Demos/`, e.g. `Demos/Brushes/`, with a `UserControl` such as `BrushesDemo.xaml` and its code-behind (namespace `MZikmund.Demos.Demos`). Wrap the content in a `ScrollViewer` and use `Padding="20"` like the others, and add a `Narrow` visual state for phones (see `EasingDemo.xaml`).
2. Register it in `DemoShell.xaml.cs`:
   ```csharp
   ["brushes"] = () => new BrushesDemo(),
   ```
3. Add an entry to `src/MZikmund.Demos/demos.json` with `name`, `title`, `description`, `height` and `source` (`"Demos/Brushes"`).
4. Run it locally (below) and set `height` to the content's height at a ~740 px wide window.
5. Merge to `main`. A few minutes after the publish workflow finishes, the demo is ready for `[demo name="brushes"]`.

A name in `demos.json` without a registered view isn't offered by the app's picker, and a registered view without a `demos.json` entry is unreachable.

## Add a standalone app

1. Create `standalone/<name>/` (lowercase letters, digits and dashes; the name becomes part of the URL) with an Uno app that has a `net10.0-browserwasm` head and exactly one `.csproj`. [`standalone/hello-uno`](standalone/hello-uno) is a minimal starting point: copy it, rename the project and namespace.
2. Set `<WasmShellWebAppBasePath>./</WasmShellWebAppBasePath>`, since the app is served from `/demos/standalone/<name>/`, not a domain root.
3. Add `standalone/<name>/demo.json`:
   ```json
   {
   	"title": "Hello, Uno",
   	"description": "Shown on the blog's poster.",
   	"height": 320
   }
   ```
   `title` and a numeric `height` are required. The workflow adds `name`, `kind`, `sourceUrl` (this folder on GitHub, pinned to the commit) and `downloadSizeMb`.
4. Optionally add a `global.json` to pin a different SDK or Uno.Sdk. The app is published from its own folder, so that file applies to it alone. CI installs the .NET 10 SDK only, so pinning another SDK band also needs `publish.yml` and `build.yml` to install it.
5. The blog passes the page theme as `?theme=dark|light` and posts `{ type: "mz-demo-theme", theme }` messages when it changes. Honour them if you can (see `HelloHost.js` in the sample).
6. Merge to `main`, then embed it with `[demo app="<name>"]`.

`standalone/Directory.Build.props` stops the repository's own `Directory.Build.props` from applying, so each app sets its own properties. The root `NuGet.config` still applies.

## Run locally

You need the .NET SDK from [`global.json`](global.json) and the `wasm-tools` workload (`dotnet workload install wasm-tools`).

```bash
cd src/MZikmund.Demos
dotnet run -f net10.0-browserwasm
```

Then open the URL it prints with a demo and theme, e.g. `http://localhost:5000/?demo=easing&theme=dark`. Without `theme` the app follows the OS (`prefers-color-scheme`).

To run a standalone app, `cd standalone/<name>` and `dotnet run -f net10.0-browserwasm`.

To try the blog against a local build, publish and serve the output on port 5199, which is the blog's `Demos:BaseUrl` in development:

```bash
dotnet publish src/MZikmund.Demos -c Release -f net10.0-browserwasm -o publish
npx http-server publish/wwwroot -p 5199 --brotli
```

Any static server works as long as it serves `.wasm` as `application/wasm`.

## Publishing

[`publish.yml`](.github/workflows/publish.yml) runs on every push to `main` and on demand. Everything is uploaded to the **root** of the `demos` container, so `main` is always live at `https://cdn.mzikmund.dev/demos/`:

```
demos/index.html, uno-config.js, service-worker.js    host entry files
demos/package_<hash>/, demos/_framework/               host content-hashed files
demos/demos.json                                       catalog (host demos and standalone apps)
demos/standalone/<name>/...                            each standalone app, same layout
```

1. Publishes the host and every `standalone/<name>/` app in Release (interpreter mode, IL trimming, XAML resource trimming, invariant globalization).
2. Stages the files ([`stage.sh`](.github/scripts/stage.sh)). Anything Uno precompressed is uploaded as its Brotli bytes under the original name with `Content-Encoding: br`. Blob Storage does no content negotiation, and Front Door only compresses files up to 8 MB, which `dotnet.native.wasm` and the app assembly exceed. Every browser that runs WebAssembly accepts Brotli over HTTPS.
3. Builds `demos.json` ([`build-catalog.sh`](.github/scripts/build-catalog.sh)).
4. Uploads with an explicit `Content-Type` per extension ([`upload.sh`](.github/scripts/upload.sh)), in this order: content-hashed files of every app, then the entry files that reference them (`index.html` last), then `demos.json`. A visitor never gets an `index.html` whose files aren't there yet.
5. Deletes old builds ([`prune.sh`](.github/scripts/prune.sh)).
6. Writes the URLs to the job summary.

[`build.yml`](.github/workflows/build.yml) does steps 1 to 3 for pull requests and checks the catalog, without uploading anything.

### Caching

| Path | `Cache-Control` | Why |
|---|---|---|
| `package_<hash>/**` | `public, max-age=31536000, immutable` | The folder is named after a hash of its content. |
| `_framework/<name>.<fingerprint>.<ext>` | `public, max-age=31536000, immutable` | The .NET SDK fingerprints these (10 characters, the same rule Uno's service worker uses). |
| everything else (`index.html`, `uno-config.js`, `service-worker.js`, `demos.json`, …) | `public, max-age=300, must-revalidate` | These keep their names between builds. |

So a deploy reaches readers within about five minutes (up to twice that if Front Door and the browser both hold a copy), with no Front Door purge. The blog refreshes its copy of `demos.json` hourly.

The same rules apply to each `standalone/<name>/`.

**Service worker.** Uno emits `service-worker.js`, but it only registers when PWA support is on (`enable_pwa` in `uno-config.js`), and none of these apps turn it on, so readers never get one. If an app ever enables it, it still can't pin readers to an old build: it fetches `index.html` and `uno-config.js` network-first, only serves the content-hashed paths cache-first, and its cache name changes with every build, deleting the old cache on activation. `service-worker.js` itself has the short cache, so the browser sees a new one within five minutes.

### Clean-up

After a successful upload, each app keeps its **3 newest** `package_*` folders (by blob last-modified) and always the one the new `uno-config.js` references, so readers with a cached `index.html` still load. `_framework` files are re-uploaded by every deploy, so one older than the oldest kept package (minus 30 minutes) belongs to no kept build and is deleted too; files of the current build never are. The host only lists `package_*` and `_framework/` at the container root, and each standalone app only its own `standalone/<name>/` folder, so neither touches the other. Change `KEEP_BUILDS` in `publish.yml` to keep more.

The same step deletes folders named after a 12-character commit hash (`demos/<sha12>/`), left over from the earlier per-commit layout. It finds nothing once they're gone, and can be removed then.

## One-time Azure setup

The storage account behind `cdn.mzikmund.dev` hosts the files. The workflow signs in with OpenID Connect, so there are no keys to rotate.

1. **App registration**: create one (or reuse one) in Microsoft Entra ID and add a **federated credential** (scenario *Other issuer*):
   - Issuer: `https://token.actions.githubusercontent.com`
   - Subject: `repo:MartinZikmund@1075116/mzikmund-demos@1491856615:ref:refs/heads/main`
   - Audience: `api://AzureADTokenExchange`

   Newer GitHub repositories put the owner's and the repository's numeric IDs into the OIDC subject (`repo:<owner>@<owner-id>/<repo>@<repo-id>:…`), so a renamed or recreated repository can't inherit the trust. A credential with the older `repo:MartinZikmund/mzikmund-demos:ref:refs/heads/main` subject doesn't match; the login then fails with `AADSTS700213: No matching federated identity record found`, and that message shows the exact subject GitHub sent.
2. **Role**: give that app **Storage Blob Data Contributor** on the `demos` container (or the storage account). The workflow uploads and deletes blobs.
3. **Container**: create a container named `demos` with public access level **Blob** (anonymous read for blobs only). The workflow uploads to it but doesn't create it, since setting public access needs management-plane rights.
4. **Repository secrets** (Settings → Secrets and variables → Actions):
   - `AZURE_CLIENT_ID`: the app registration's client ID
   - `AZURE_TENANT_ID`: the directory (tenant) ID
   - `AZURE_SUBSCRIPTION_ID`: the subscription that holds the storage account
5. **Repository variable** `DEMOS_STORAGE_ACCOUNT`: the storage account's name. The workflow stops with a clear error if any of these are missing.
6. **Front Door**: make sure a route serves `/demos/*` from the storage origin (the same route as `/media/*` works). Compression on the route is fine, since Front Door passes responses that already carry `Content-Encoding` through, and caching should honour the origin's `Cache-Control`.
7. Run **Publish** once (Actions → Publish → Run workflow). The blog's `Demos:BaseUrl` is `https://cdn.mzikmund.dev/demos/` and never needs to change.

## License

[MIT](LICENSE)
