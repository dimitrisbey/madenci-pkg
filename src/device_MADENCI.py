# name=MADENCI
import transport
import midi

def _locate_seconds(d):
    # F0 7F 7F 06 44 06 01 hr mn sc fr sub F7
    hr, mn, sc, fr, sub = d[7] & 0x1F, d[8], d[9], d[10], d[11]
    return hr * 3600 + mn * 60 + sc + (fr + sub / 100.0) / 30.0

def OnSysEx(event):
    d = bytes(event.sysex)
    if len(d) < 6 or d[1:4] != b'\x7f\x7f\x06':
        return
    cmd = d[4]
    if cmd == 0x44 and len(d) >= 13 and d[5] == 0x06 and d[6] == 0x01: 
        transport.setSongPos(_locate_seconds(d), midi.SONGLENGTH_S)
    elif cmd == 0x02 and not transport.isPlaying():
        transport.start()
    elif cmd == 0x01 and transport.isPlaying(): 
        transport.start()
    else:
        return
    event.handled = True
