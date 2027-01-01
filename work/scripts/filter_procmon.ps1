$csv='C:\Windows\Temp\vtest.csv'; $dst='\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\vtest_procmon.csv'
$out='C:\Windows\Temp\filter_procmon.out'; Remove-Item $out -ErrorAction SilentlyContinue
$sr=New-Object IO.StreamReader($csv); $hdr=$sr.ReadLine(); "HEADER: $hdr" | Add-Content $out
$sw=New-Object IO.StreamWriter($dst,$false,[Text.UTF8Encoding]::new($false)); $sw.WriteLine($hdr)
$n=0; $nproc=0
while(($line=$sr.ReadLine()) -ne $null){
  $n++
  if($line -match 'vertest\.exe'){ $nproc++; $sw.WriteLine($line) }
}
$sr.Close(); $sw.Close()
"total=$n vertest_lines=$nproc out=$dst size=" + (Get-Item $dst).Length | Add-Content $out
Get-Content $out
