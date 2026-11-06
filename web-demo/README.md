# Mango Leaf Check — browser demo

A standalone portfolio page with an interactive browser classifier, three
development samples, a project overview, and transparent validation notes.
It uses the existing model through TensorFlow Lite WebAssembly in a worker.
There is no inference server, database, photo-upload endpoint or analytics.

## Local preview

Use Node.js 22 or later. No dependency installation is required:

```sh
cd web-demo
npm run dev
```

Open **http://127.0.0.1:4173**. The first prediction downloads the pinned
TensorFlow runtime from jsDelivr, so an internet connection is needed.
Uploads are limited to JPG/PNG, 20 MiB compressed and 24 megapixels decoded.

Select one of the sample leaves or choose your own photo, then press
**Analyze leaf**. Real model scores populate the readout. There are no canned
prediction results. Clearing the photo also terminates an active worker.

## Deploy to Vercel

Import **AsfawSr/Mango-disease-detection** in Vercel and select:

| Setting | Value |
| --- | --- |
| Root Directory | `web-demo` |
| Framework Preset | Other |
| Build Command | `npm run build` |
| Output Directory | `public` |
| Environment variables | None |

The repository is private; your Vercel GitHub connection must have permission
to import it. Only the `public` output directory is served, not the mobile
source, evaluation data or developer scripts. The `vercel.json` file declares
the build, output and security headers. See Vercel's
[build configuration documentation](https://vercel.com/docs/builds/configure-a-build).

Alternatively, from this directory:

```sh
vercel login
vercel --prod
```

On Windows PowerShell, if its script policy blocks the npm-generated `.ps1`
wrapper, use `vercel.cmd` and `npm.cmd`; changing execution policy is unnecessary.
Choose a new project such as `mango-leaf-check-demo` when prompted. Once deployed,
copy the production URL to your resume. The Vercel credential available during
implementation was invalid, so this work does not claim an actual deployment.

## Verification

```sh
npm test
npm run build
```

Ten logic tests cover score ranking, uncertainty, malformed outputs, RGB
normalization, bilinear interpolation, image-header limits, sample headers and
the model checksum. Build checks inspect local links, application element hooks,
JavaScript syntax, Vercel output settings and bundled model integrity.

With the preview server running, a second terminal can check HTTP serving:

```sh
node scripts/smoke-http.mjs
```

An optional test executes the actual worker and official WebAssembly engine in
a Node VM, using synthetic pixels rather than labelled test images:

```sh
node scripts/verify-runtime.mjs
```

That command downloads official runtime files into ignored `.cache/runtime/`.
It passed during implementation, including native model initialization and a
real inference. It emits a Node experimental-loader warning because it uses the
VM's default ESM loader. It is an engine smoke test, not browser UI testing,
field validation, or measured model accuracy.

Browser automation was unavailable during implementation. Before sharing the
link, check the deployed page on desktop and mobile: layout and keyboard access;
all samples; a real photo; bad/oversized input; cold runtime loading; retry and
clear during inference; slow/offline requests; and browser console/CSP errors.
The original Flutter application's 16 tests and Android build remain separate
from these browser checks. No real-browser compatibility claim is made yet.

## Model and runtime notes

- The original model SHA-256 is checked before inference.
- Class order: Gall Midge, Healthy, Sooty Mould.
- Browser image decoding applies EXIF orientation, followed by explicit bilinear
  RGB resize and division by 255. Compatibility with the original model export
  remains unverified. Numerical equivalence with Dart decoding is not established.
- The provisional confidence/margin display thresholds match the mobile policy;
  they do not guarantee correctness or rejection of unsupported images.
- TensorFlow.js core/CPU 4.9.0 matches the published TFLite adapter's peer version.
  The adapter is pinned to `0.0.1-alpha.10`; its engine assets live in `/wasm/`.
- The model runs in a classic worker with one thread, so cross-origin isolation
  and a SharedArrayBuffer are not required. The worker CSP permits only the
  pinned runtime's CDN origin, local model access, and necessary WASM execution.

The browser companion is an experimental port, not a Flutter web build. Mobile
evaluation results must not be represented as browser accuracy evidence.
The development samples are not independent evaluation data. Source attribution
and limitations are available in [project notes](public/credits.html) and the
repository's [NOTICE](../NOTICE.md).

Suggested resume wording, once you have deployed and checked it:

> Built a Flutter mango-leaf classification app and a Vercel-hosted browser demo
> using TensorFlow Lite/WebAssembly, with local image processing, uncertainty
> handling, automated software checks, and reproducible evaluation tooling.

Do not add an accuracy percentage until independent evaluation supports it.
