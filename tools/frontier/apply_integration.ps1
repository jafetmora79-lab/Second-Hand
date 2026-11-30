# The shared-script changes (docs/frontier/integration.patch), checked or applied. Nothing here merges or commits anything.
#
#   Check whether the patch still fits a branch (in a throw-away worktree; your files are not touched):
#       powershell -ExecutionPolicy Bypass -File tools\frontier\apply_integration.ps1 -Check feature/harlan-affair
#   Apply it to this checkout, once art/frontier-collection has been merged into it:
#       powershell -ExecutionPolicy Bypass -File tools\frontier\apply_integration.ps1 -Apply
#
# Both use a three-way apply, so lines that have only moved or whose neighbours changed are still placed; only a real overlap
# is left as a conflict, marked in the file, and listed.
param(
    [string]$Check,
    [switch]$Apply
)
$root = (Resolve-Path (Join-Path $PSScriptRoot "..\..")).Path
$patch = Join-Path $root "docs\frontier\integration.patch"
if (-not (Test-Path $patch)) { Write-Host "No patch at $patch"; exit 2 }
if (($Check -ne "") -eq [bool]$Apply) { Write-Host "Say either -Check <branch> or -Apply."; exit 2 }

function Show-Result($where, $code) {
    if ($code -eq 0) { Write-Host "The patch fits."; return }
    $clashes = @(git -C $where diff --name-only --diff-filter=U)
    if ($clashes.Count -gt 0) {
        Write-Host "Overlapping changes, to settle by hand in:"
        $clashes | ForEach-Object { Write-Host "    $_" }
    } else {
        Write-Host "The patch could not be applied (see git's message above)."
    }
}

if ($Check) {
    $tmp = Join-Path ([IO.Path]::GetTempPath()) ("frontier-check-" + [guid]::NewGuid().ToString("N"))
    git -C $root worktree add --detach --quiet $tmp $Check
    if ($LASTEXITCODE -ne 0) { Write-Host "No such branch or commit: $Check"; exit 2 }
    try {
        git -C $tmp apply --3way --whitespace=nowarn $patch
        $code = $LASTEXITCODE
        Show-Result $tmp $code
    } finally {
        git -C $root worktree remove --force $tmp
    }
    exit $code
}

if (-not (Test-Path (Join-Path $root "scripts\frontier\frontier_items.gd"))) { Write-Host "Merge art/frontier-collection into this branch first."; exit 2 }
if (@(git -C $root status --porcelain --untracked-files=no).Count -gt 0) { Write-Host "This checkout has uncommitted changes: commit or set them aside first."; exit 2 }
git -C $root apply --3way --whitespace=nowarn $patch
$code = $LASTEXITCODE
Show-Result $root $code
foreach ($kind in "belt_buckle", "revolver", "canteen", "flask", "sheriff_badge") {
    Copy-Item (Join-Path $root "assets\frontier\$kind\icon.png") (Join-Path $root "assets\ui\items\$kind.png")
}
Write-Host "Ledger icons copied. Now import the project, then run the tests listed in docs/FRONTIER_COLLECTION_HANDOFF.md."
exit $code
