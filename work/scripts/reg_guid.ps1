$ids = @('{6962A8A2-BF55-4246-AD5D-9D26E0C1E1CE}','{24398938-1339-43A6-B966-8F4F9A54845D}','{A09760C9-6974-4EBC-B43F-E03B9CAE27FF}','{C088D0F1-F292-4474-9B86-A5B35FD55FB6}')
foreach ($id in $ids) {
  "=== $id ==="
  foreach ($root in @('Registry::HKEY_CLASSES_ROOT\CLSID','Registry::HKEY_CLASSES_ROOT\Interface','Registry::HKEY_CLASSES_ROOT\WOW6432Node\CLSID')) {
    $p = Join-Path $root $id
    if (Test-Path -LiteralPath $p) {
      "FOUND $p"
      Get-ChildItem -LiteralPath $p -Recurse -ErrorAction SilentlyContinue | ForEach-Object { $_.Name; ($_ | Get-ItemProperty | Out-String).Trim() } | Select-Object -First 20
      (Get-ItemProperty -LiteralPath $p -ErrorAction SilentlyContinue | Out-String).Trim()
    }
  }
}
