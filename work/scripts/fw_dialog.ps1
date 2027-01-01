$ErrorActionPreference='Continue'
Add-Type -AssemblyName UIAutomationClient
Add-Type -AssemblyName UIAutomationTypes
$root = [System.Windows.Automation.AutomationElement]::RootElement
"=== FromHandle(1377100) ==="
try {
  $el = [System.Windows.Automation.AutomationElement]::FromHandle([IntPtr]1377100)
  "name=[$($el.Current.Name)] class=$($el.Current.ClassName) type=$($el.Current.ControlType.ProgrammaticName) pid=$($el.Current.ProcessId)"
  $all = $el.FindAll([System.Windows.Automation.TreeScope]::Descendants, [System.Windows.Automation.Condition]::TrueCondition)
  "descendants=$($all.Count)"
  foreach ($d in $all) {
    $n = $d.Current.Name
    if ($n -or $d.Current.ControlType -eq [System.Windows.Automation.ControlType]::Button) { "  type=$($d.Current.ControlType.ProgrammaticName) name=[$n] class=$($d.Current.ClassName)" }
  }
} catch { "FromHandle error: $($_.Exception.Message)" }
"=== find by ProcessId 4256 across descendants ==="
$condPid = New-Object System.Windows.Automation.PropertyCondition([System.Windows.Automation.AutomationElement]::ProcessIdProperty, 4256)
$pidEls = $root.FindAll([System.Windows.Automation.TreeScope]::Descendants, $condPid)
"pidEls=$($pidEls.Count)"
foreach ($e in $pidEls) {
  "  type=$($e.Current.ControlType.ProgrammaticName) name=[$($e.Current.Name)] hwnd=$($e.Current.NativeWindowHandle)"
}
$btnCond = New-Object System.Windows.Automation.PropertyCondition([System.Windows.Automation.AutomationElement]::ControlTypeProperty, [System.Windows.Automation.ControlType]::Button)
foreach ($e in $pidEls) {
  $btns = $e.FindAll([System.Windows.Automation.TreeScope]::Descendants, $btnCond)
  foreach ($b in $btns) {
    $nm = $b.Current.Name
    "  BUTTON: [$nm]"
    if ($nm -match '^(Allow|允许)$') {
      try { $b.GetCurrentPattern([System.Windows.Automation.InvokePattern]::Pattern).Invoke(); "  -> invoked [$nm]" } catch { "  -> invoke failed: $($_.Exception.Message)" }
    }
  }
}
Start-Sleep -Seconds 2
