$ErrorActionPreference='Continue'
Add-Type -AssemblyName UIAutomationClient
Add-Type -AssemblyName UIAutomationTypes
$el = [System.Windows.Automation.AutomationElement]::FromHandle([IntPtr]1245970)
"name=[$($el.Current.Name)] class=$($el.Current.ClassName) type=$($el.Current.ControlType.ProgrammaticName) pid=$($el.Current.ProcessId)"
$all = $el.FindAll([System.Windows.Automation.TreeScope]::Descendants, [System.Windows.Automation.Condition]::TrueCondition)
"descendants=$($all.Count)"
$invoked = $false
foreach ($d in $all) {
  $n = $d.Current.Name
  $t = $d.Current.ControlType.ProgrammaticName
  if ($n -or $t -match 'Button|Text') { "  type=$t name=[$n] class=$($d.Current.ClassName) hwnd=$($d.Current.NativeWindowHandle)" }
  if ($t -eq 'ControlType.Button' -and $n -match '^(Allow|允许)$') {
    try { $d.GetCurrentPattern([System.Windows.Automation.InvokePattern]::Pattern).Invoke(); "  -> invoked [$n]"; $invoked = $true } catch { "  -> invoke failed: $($_.Exception.Message)" }
  }
}
if (-not $invoked) { "NOT INVOKED via UIA" }
Start-Sleep -Seconds 2
