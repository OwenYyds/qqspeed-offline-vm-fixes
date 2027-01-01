$d=[IO.File]::ReadAllBytes('C:\Users\owen\Desktop\lua_dump\LUA_LUA200072_LOAD_uiroot.luc')
$p=[byte[]](0xb5,0xb1,0xc7,0xb0,0xc6,0xb5,0xb5,0xc0,0xc3,0xbb,0xd3,0xd0,0xb7,0xfe,0xce,0xf1,0xc6,0xf7)
$hit=$false
for($i=0;$i -le $d.Length-$p.Length;$i++){ if($d[$i] -eq $p[0]){ $j=1; while($j -lt $p.Length -and $d[$i+$j] -eq $p[$j]){$j++}; if($j -eq $p.Length){ "hit at 0x{0:X}" -f $i; $hit=$true; break } } }
"len=$($d.Length) hit=$hit"
