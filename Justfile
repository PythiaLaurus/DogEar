# Paths
# App
app_dir := "apps/dogear"
flutter_build_dir := app_dir / "build/windows/x64/runner/Release"
# Distribution
dist_dir := "dist"

# Scripts
scripts_dir := "scripts"
# Generate icons (SVG sources -> Windows ICOs, Flutter assets)
generate_icons_script := scripts_dir / "generate_icons.py"
# Copy Runtime DLLs
copy_runtime_dlls_script := scripts_dir / "Copy-Runtime-DLLs.ps1"
# Package
package_script := scripts_dir / "Setup.iss"
get_version_script := scripts_dir / "Get-Version.ps1"
# Generate Release Note
gen_release_note_script := scripts_dir / "Gen-Release-Note.ps1"
# Metadata
app_name := "DogEar"
platform := "Windows"
arch := "x64"
app_ver := `powershell -NoProfile -ExecutionPolicy Bypass -File scripts/Get-Version.ps1`
release_note_base_filename := "DogEar_" + app_ver + "_Release_Note"
setup_out_base_filename := "DogEar_" + app_ver + "_" + platform + "_" + arch + "_Setup"
release_title := "DogEar " + app_ver
notes_file := dist_dir / (release_note_base_filename + ".md")
exe_file := dist_dir / (setup_out_base_filename + ".exe")
tag_name := "v" + app_ver

set windows-shell := ["powershell.exe", "-NoProfile", "-ExecutionPolicy", "Bypass", "-Command"]

# Default recipe: clean, build and copy runtime DLLs.
default: build

# Clean, build the Flutter app and copy the runtime DLLs.
build: clean
    @Write-Host "Starting Flutter Build..." -ForegroundColor Cyan
    Set-Location "{{app_dir}}"; flutter build windows; $code = $LASTEXITCODE; Set-Location "{{justfile_directory()}}"; exit $code
    just copy-runtime
    @Write-Host "Flutter Build Complete!" -ForegroundColor Cyan

# Package the app and generate the release note.
package:
    @Write-Host "Packaging {{setup_out_base_filename}}.exe" -ForegroundColor Cyan
    ISCC "/DMyAppVersion={{app_ver}}" "/DOutputBaseFilename={{setup_out_base_filename}}" "/O{{dist_dir}}" "{{package_script}}"; if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
    just gen-release-note

# Build and package in one step.
build-package: build package

# Publish the release to GitHub.
publish:
    @Write-Host "Pushing commits to main..."
    git push origin main; if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
    @Write-Host "Creating local tag {{tag_name}}..."
    git tag {{tag_name}}; if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
    @Write-Host "Pushing tag to GitHub..."
    git push origin {{tag_name}}; if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
    @Write-Host "Creating GitHub Release and uploading {{exe_file}}..."
    gh release create {{tag_name}} "{{exe_file}}" --title "{{release_title}}" --notes-file "{{notes_file}}" --verify-tag; exit $LASTEXITCODE

# Tools
# Render the logo SVGs to Windows ICOs and sync app icons.
update-icons:
    @Write-Host "Generating icons..." -ForegroundColor Cyan
    python "{{generate_icons_script}}"; exit $LASTEXITCODE

# Print the current version.
echo-version:
    @Write-Output "{{app_ver}}"

# Clean the Flutter app.
clean:
    @Write-Host "Cleaning Previous Flutter Build..." -ForegroundColor Cyan
    Set-Location "{{app_dir}}"; flutter clean; exit $LASTEXITCODE

# Generate the release note (run automatically by package).
gen-release-note:
    @Write-Host "Generating Release Note..." -ForegroundColor Cyan
    powershell -NoProfile -ExecutionPolicy Bypass -File "{{gen_release_note_script}}" -Version "{{app_ver}}" -DistDir "{{dist_dir}}" -FileName "{{setup_out_base_filename}}.exe" -ReleaseNoteFilename "{{release_note_base_filename}}.md"; exit $LASTEXITCODE

# Inject MSVC runtimes into the release folder (run automatically by build).
copy-runtime:
    @Write-Host "Injecting MSVC Runtimes into Release folder..." -ForegroundColor Cyan
    powershell -NoProfile -ExecutionPolicy Bypass -File "{{copy_runtime_dlls_script}}" -BuildDir "{{flutter_build_dir}}"; exit $LASTEXITCODE
