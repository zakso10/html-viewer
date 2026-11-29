# HTML Viewer — GitHub build package

This package contains the source project and an automated GitHub Actions workflow. GitHub's hosted macOS runner compiles the native app, so you do not need Xcode or Terminal on your Mac.

## 1. Create the repository

1. Sign in to https://github.com.
2. Create a **new public repository** named `html-viewer`.
3. Leave **Add a README**, **.gitignore**, and **license** unchecked. Create the empty repository.

## 2. Upload these files

1. Open the empty repository and choose **Add file → Upload files**.
2. Open this ZIP on your Mac and open the extracted `HTML-Viewer-GitHub-Setup` folder.
3. Upload the *contents* of that folder, including the `.github` folder. Do not upload the outer folder itself.
4. The repository's main page must show these three items at its top level:
   - `.github`
   - `HTMLViewer`
   - `HTMLViewer.xcodeproj`
   It should also show `README-FIRST.md`.
5. Commit the upload to the `main` branch.

If GitHub's upload page does not show the hidden `.github` folder, create it on GitHub manually: **Add file → Create new file**, enter `.github/workflows/build-and-release.yml` as the filename, and paste the contents of the matching file from this package.

## 3. Run the first build

1. Open the repository's **Actions** tab.
2. Select **Build and release HTML Viewer**.
3. Open the newest run and wait for it to finish with a green checkmark.
4. Open the run. Under **Artifacts**, download `HTML-Viewer-macOS`.
5. Unzip it. It contains `HTML Viewer.app`.

The workflow also runs whenever you push a change to `main`. Build artifacts are retained for 30 days.

## 4. Publish a public download on GitHub Releases

After the first successful build:

1. In your repository, open **Releases → Create a new release**.
2. In **Choose a tag**, type `v1.0.0` and choose **Create new tag: v1.0.0 on publish**.
3. Give the release the title `HTML Viewer 1.0.0`.
4. Publish the release.

The tag triggers the macOS build. When it succeeds, the workflow automatically attaches `HTML-Viewer-macOS.zip` to that GitHub Release. Visitors can download it from the repository's **Releases** section. For later versions, use a new tag such as `v1.0.1` or `v1.1.0`.

## 5. Install and open

1. Double-click the downloaded ZIP to extract it.
2. Drag `HTML Viewer.app` into Applications.
3. This build is not signed or notarized. macOS may block its first launch. If so, Control-click the app in Applications, choose **Open**, and confirm **Open**.
4. To make it the default for HTML files: select an `.html` file in Finder → **Get Info** → **Open with** → **HTML Viewer** → **Change All**.

## App behaviour

- Native macOS app using WebKit (`WKWebView`).
- Displays rendered HTML, not source code.
- Supports JavaScript and local sibling assets (CSS, JavaScript, images, fonts).
- Opens `.html` and `.htm` files from Finder, the Open dialog, or drag and drop.
- No tabs, address bar, browser toolbar, or sidebar.
- Transparent title bar with standard macOS window controls.
- Universal build targeting Apple Silicon and Intel Macs.

The first successful build must still be tested on a Mac before distributing it broadly. Because the app is unsigned and unnotarized, recipients may see a Gatekeeper warning.
