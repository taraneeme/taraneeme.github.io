"""Makes the offline PC folder: one self-contained HTML + icon + desktop-shortcut .bat"""
import base64, os, re, shutil, sys
S, O = sys.argv[1].rstrip('/') + '/', sys.argv[2].rstrip('/') + '/'
os.makedirs(O, exist_ok=True)
rd = lambda f: open(S + f, encoding='utf8').read()
MT = {'png': 'image/png', 'jpg': 'image/jpeg', 'woff2': 'font/woff2'}
uri = lambda f: 'data:%s;base64,%s' % (MT[f.rsplit('.', 1)[1]], base64.b64encode(open(S + f, 'rb').read()).decode())
css = re.sub(r'url\((fonts/[^)]+)\)', lambda m: 'url(' + uri(m[1]) + ')', rd('app.css'))
h = re.sub(r'<link rel="stylesheet"[^>]*>', lambda m: '<style>' + css + '</style>', rd('index.html'))
h = re.sub(r'(src|href)="((?:images/)?[\w-]+\.(?:png|jpg))"', lambda m: m[1] + '="' + uri(m[2]) + '"', h)
img = 'window.HYMN_IMG={"cover.jpg":"' + uri('images/cover.jpg') + '"};'
h = re.sub(r'<script src="([\w.]+)\?[^>]*></script>', lambda m: '<script>' + (img if m[1] == 'hymns.js' else '') + rd(m[1]).replace('</script', '<\\/script') + '</script>', h)
assert not re.search(r'\ssrc="(?!data:)', re.sub(r'<script>.*?</script>', '', h, flags=re.S)), 'a file was not embedded'
open(O + 'Taraneem.html', 'w', encoding='utf8').write(h)
shutil.copy(S + 'Taraneem.ico', O + 'Taraneem.ico')
ps = '\n'.join(['$here = $env:APP_HERE.TrimEnd([char]92)', '$sh = New-Object -ComObject WScript.Shell',
  '$lnk = $sh.CreateShortcut([IO.Path]::Combine([Environment]::GetFolderPath("Desktop"), "Taraneem.lnk"))',
  '$lnk.TargetPath = Join-Path $here "Taraneem.html"', '$lnk.WorkingDirectory = $here',
  '$lnk.IconLocation = (Join-Path $here "Taraneem.ico") + ",0"', '$lnk.Save()',
  'Add-Type -AssemblyName System.Windows.Forms',
  '[void][System.Windows.Forms.MessageBox]::Show("تم إنشاء اختصار «ترانيم ومدائح» على سطح المكتب.", "ترانيم ومدائح")'])
bat = '\r\n'.join(['@echo off', 'rem Creates a desktop shortcut to Taraneem.html with the app icon', 'set "APP_HERE=%~dp0"',
  'powershell -NoProfile -ExecutionPolicy Bypass -EncodedCommand ' + base64.b64encode(ps.encode('utf-16-le')).decode(), ''])
open(O + 'Create desktop shortcut.bat', 'w', encoding='ascii', newline='').write(bat)
