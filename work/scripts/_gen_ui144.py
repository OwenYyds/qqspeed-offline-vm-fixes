import subprocess, sys, re
subprocess.run([sys.executable,'_gen_ui.py', sys.argv[1], sys.argv[2]], check=True)
s=open(sys.argv[1],encoding='utf-8-sig').read()
pat=re.compile(r'function Shot\(\[string\]\$name\)\{.*?\n\}', re.S)
new='''function Shot([string]$name){
  $bmp=New-Object System.Drawing.Bitmap 3840,1920
  $g=[System.Drawing.Graphics]::FromImage($bmp)
  $g.CopyFromScreen(0,0,0,0,(New-Object System.Drawing.Size 3840,1920))
  $g.Dispose()
  $bmp.Save("C:\\Windows\\Temp\\ui_$name.png",[System.Drawing.Imaging.ImageFormat]::Png); $bmp.Dispose()
  Copy-Item -LiteralPath "C:\\Windows\\Temp\\ui_$name.png" -Destination "\\\\Mac\\Home\\Downloads\\PJs\\TXtrash\\work\\evidence\\$name.png" -Force
  "shot $name"
}'''
s2=pat.sub(lambda m:new,s,count=1)
assert s2!=s
open(sys.argv[1],'w',encoding='utf-8-sig').write(s2)
