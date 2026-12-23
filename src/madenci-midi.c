// madenci-midi: kalıcı CoreMIDI loopback. "MADENCI" hedefine (destination) yazılan her şey "MADENCI" kaynağından (source) çıkar.
// Eklenti hedefe yazar (HostSeek::open -> "MADENCI" içeren çıkış), DAW kaynağı MIDI girişi olarak görür.
//   madenci-midi          portu açar ve çalışır (LaunchAgent bunu çalıştırır)
//   madenci-midi --list   CoreMIDI uç noktalarını yazar
//   madenci-midi --test   çalışan portu uçtan uca sınar (SysEx yollar, kaynaktan geri gelmesini bekler); 0 = tamam
// CoreMIDI/CoreFoundation dlopen ile yüklenir: SDK olmadan her yerden (zig/clang) çapraz derlenir.
// shortcut: midiserver yeniden başlarsa port kaybolur, bildirim dinlenmiyor; oturum yeniden açılınca/launchd ile döner.
#include <dlfcn.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

#define NAME "MADENCI"
#define UTF8 0x08000100
#define ID_DST 0x4D444E31 /* "MDN1": FL/DAW uç noktayı yeniden başlatmalar arasında aynı sayar */
#define ID_SRC 0x4D444E32

typedef const void *CFStringRef;
typedef uint32_t Ref;
typedef void (*ReadProc)(const void *pktlist, void *refCon, void *srcRef);

static CFStringRef (*CFStr)(void *, const char *, uint32_t);
static unsigned char (*CFGet)(CFStringRef, char *, long, uint32_t);
static void (*CFRel)(const void *);
static void (*RunLoop)(void);
static CFStringRef kName, kUID;
static int32_t (*ClientCreate)(CFStringRef, void *, void *, Ref *);
static int32_t (*DestCreate)(Ref, CFStringRef, ReadProc, void *, Ref *);
static int32_t (*SrcCreate)(Ref, CFStringRef, Ref *);
static int32_t (*Received)(Ref, const void *);
static int32_t (*InPort)(Ref, CFStringRef, ReadProc, void *, Ref *);
static int32_t (*OutPort)(Ref, CFStringRef, Ref *);
static int32_t (*Connect)(Ref, Ref, void *);
static int32_t (*Send)(Ref, Ref, const void *);
static int32_t (*SetInt)(Ref, CFStringRef, int32_t);
static int32_t (*GetStr)(Ref, CFStringRef, CFStringRef *);
static unsigned long (*NumSrc)(void), (*NumDst)(void);
static Ref (*GetSrc)(unsigned long), (*GetDst)(unsigned long);

static void *sym(void *h, const char *n) {
  void *p = dlsym(h, n);
  if (!p) { fprintf(stderr, "CoreMIDI sembolü yok: %s\n", n); exit(1); }
  return p;
}
static void load(void) {
  void *m = dlopen("/System/Library/Frameworks/CoreMIDI.framework/CoreMIDI", RTLD_NOW);
  void *c = dlopen("/System/Library/Frameworks/CoreFoundation.framework/CoreFoundation", RTLD_NOW);
  if (!m || !c) { fprintf(stderr, "CoreMIDI yüklenemedi (macOS değil mi?)\n"); exit(1); }
  CFStr = sym(c, "CFStringCreateWithCString"); CFGet = sym(c, "CFStringGetCString");
  CFRel = sym(c, "CFRelease"); RunLoop = sym(c, "CFRunLoopRun");
  kName = *(CFStringRef *)sym(m, "kMIDIPropertyName"); kUID = *(CFStringRef *)sym(m, "kMIDIPropertyUniqueID");
  ClientCreate = sym(m, "MIDIClientCreate"); DestCreate = sym(m, "MIDIDestinationCreate"); SrcCreate = sym(m, "MIDISourceCreate");
  Received = sym(m, "MIDIReceived"); InPort = sym(m, "MIDIInputPortCreate"); OutPort = sym(m, "MIDIOutputPortCreate");
  Connect = sym(m, "MIDIPortConnectSource"); Send = sym(m, "MIDISend");
  SetInt = sym(m, "MIDIObjectSetIntegerProperty"); GetStr = sym(m, "MIDIObjectGetStringProperty");
  NumSrc = sym(m, "MIDIGetNumberOfSources"); NumDst = sym(m, "MIDIGetNumberOfDestinations");
  GetSrc = sym(m, "MIDIGetSource"); GetDst = sym(m, "MIDIGetDestination");
}

static void ep_name(Ref e, char *b, size_t n) {
  CFStringRef s = 0; b[0] = 0;
  int32_t err = GetStr(e, kName, &s);
  if (err) fprintf(stderr, "Ad okunamadı: %d\n", (int)err);
  else if (s) { CFGet(s, b, (long)n, UTF8); CFRel(s); }
}
static Ref find(int dst, const char *want) {
  unsigned long n = dst ? NumDst() : NumSrc();
  for (unsigned long i = 0; i < n; i++) {
    Ref e = dst ? GetDst(i) : GetSrc(i); char b[256];
    ep_name(e, b, sizeof b);
    if (!strcmp(b, want)) return e;
  }
  return 0;
}

// Hedefe gelen paket listesini olduğu gibi kaynağa aktarır (SysEx dahil)
static void forward(const void *pl, void *rc, void *src) { (void)src; Received(*(Ref *)rc, pl); }

static Ref g_src, g_cli;
static int daemon_run(void) {
  if (find(1, NAME)) { fprintf(stderr, "MADENCI portu zaten var.\n"); return 0; }
  Ref c = g_cli, d;
  if (SrcCreate(c, CFStr(0, NAME, UTF8), &g_src)) { fprintf(stderr, "Kaynak açılamadı.\n"); return 1; }
  SetInt(g_src, kUID, ID_SRC); // çakışırsa sistem kendi kimliğini verir; sorun değil
  if (DestCreate(c, CFStr(0, NAME, UTF8), forward, &g_src, &d)) { fprintf(stderr, "Hedef açılamadı.\n"); return 1; }
  SetInt(d, kUID, ID_DST);
  RunLoop();
  for (;;) sleep(3600); // run loop kaynak yokken hemen dönebilir; okuma geri çağrıları CoreMIDI'nin kendi iş parçacığında
}

static const unsigned char MSG[] = {0xF0, 0x7D, 'M', 'D', 'N', 'C', 0xF7}; // 0x7D = ticari olmayan SysEx kimliği; FL betiği yok sayar
static volatile int got;
// MIDIPacketList (pack 4): UInt32 sayı; sonra paketler: UInt64 zaman, UInt16 uzunluk, bayt[uzunluk]; ARM'da paketler 4'e hizalı
static void rx(const void *pl, void *rc, void *src) {
  (void)rc; (void)src;
  const unsigned char *p = (const unsigned char *)pl + 4; uint32_t n; memcpy(&n, pl, 4);
  for (uint32_t i = 0; i < n && i < 64; i++) {
    uint16_t len; memcpy(&len, p + 8, 2);
    for (size_t j = 0; j + sizeof MSG <= len; j++) if (!memcmp(p + 10 + j, MSG, sizeof MSG)) got = 1;
    p += 10 + len;
#if defined(__aarch64__)
    p = (const unsigned char *)(((uintptr_t)p + 3) & ~(uintptr_t)3);
#endif
  }
}
static int test_run(void) {
  Ref s = find(0, NAME), d = find(1, NAME), c = g_cli, ip, op;
  if (!s || !d) { fprintf(stderr, "Uç nokta eksik: kaynak=%s hedef=%s\n", s ? "var" : "YOK", d ? "var" : "YOK"); return 2; }
  if (InPort(c, CFStr(0, "in", UTF8), rx, 0, &ip) ||
      OutPort(c, CFStr(0, "out", UTF8), &op) || Connect(ip, s, 0)) { fprintf(stderr, "Test istemcisi kurulamadı.\n"); return 2; }
  unsigned char pkt[4 + 10 + sizeof MSG] = {0}; uint32_t one = 1; uint16_t len = sizeof MSG;
  memcpy(pkt, &one, 4); memcpy(pkt + 12, &len, 2); memcpy(pkt + 14, MSG, sizeof MSG); // zaman damgası 0 = hemen
  if (Send(op, d, pkt)) { fprintf(stderr, "Hedefe gönderilemedi.\n"); return 3; }
  for (int i = 0; i < 40 && !got; i++) usleep(50000);
  if (!got) { fprintf(stderr, "Hedefe yazılan mesaj kaynaktan geri gelmedi.\n"); return 3; }
  return 0;
}

int main(int argc, char **argv) {
  load();
  // istemci, uç noktalar sorgulanmadan ÖNCE açılır
  if (ClientCreate(CFStr(0, NAME, UTF8), 0, 0, &g_cli)) { fprintf(stderr, "CoreMIDI istemcisi açılamadı.\n"); return 1; }
  if (argc > 1 && !strcmp(argv[1], "--list")) {
    for (int dst = 0; dst < 2; dst++) {
      unsigned long n = dst ? NumDst() : NumSrc();
      for (unsigned long i = 0; i < n; i++) { char b[256]; ep_name(dst ? GetDst(i) : GetSrc(i), b, sizeof b); printf("%s %s\n", dst ? "DST" : "SRC", b); }
    }
    return 0;
  }
  if (argc > 1 && !strcmp(argv[1], "--test")) return test_run();
  return daemon_run();
}