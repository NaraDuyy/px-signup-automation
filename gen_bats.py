import os

pairs = [('w3', '127.0.0.1:5559'), ('w4', '127.0.0.1:5563'), ('w5', '127.0.0.1:5565'),
         ('w6', '127.0.0.1:5567'), ('w7', '127.0.0.1:5569'), ('w8', '127.0.0.1:5571'),
         ('w9', '127.0.0.1:5573')]
PY = '"' + r'C:\Program Files\Python313\python.exe' + '"'
for tag, ser in pairs:
    body = '@echo off\r\nset AJ_SERIAL=%s\r\n%s C:\\px-signup\\autojoin.py --watch >> C:\\px-signup\\autojoin_%s.log 2>&1\r\n' % (ser, PY, tag)
    open('run_autojoin_%s.bat' % tag, 'w', newline='').write(body)
    print('wrote', tag)
