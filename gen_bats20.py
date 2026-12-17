import os

PY = '"' + r'C:\Program Files\Python313\python.exe' + '"'
for i in range(10):
    tag = 'w%d' % (10 + i)
    ser = '127.0.0.1:%d' % (5575 + 2 * i)
    body = '@echo off\r\nset AJ_SERIAL=%s\r\n%s C:\\px-signup\\autojoin.py --watch >> C:\\px-signup\\autojoin_%s.log 2>&1\r\n' % (ser, PY, tag)
    open('run_autojoin_%s.bat' % tag, 'w', newline='').write(body)
    print('wrote', tag, ser)
