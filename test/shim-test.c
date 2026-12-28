// CoreMIDI'yi süreç içi sahte uygulamayla değiştirip madenci-midi.c mantığını Linux'ta sınar (gerçek CoreMIDI değil).
#include <dlfcn.h>
#include <pthread.h>
#include <assert.h>
static void *fake_dlopen(const char *p, int f);
static void *fake_dlsym(void *h, const char *n);
#define main madenci_main
#define dlopen fake_dlopen
#define dlsym fake_dlsym
#include "../src/madenci-midi.c"
#undef main
#undef dlopen
#undef dlsym

static struct { char name[64]; int dst; ReadProc cb; void *rc; } eps[16]; static int ne;
static struct { ReadProc cb; void *rc; Ref con; } ports[16]; static int np;
static CFStringRef kn = "name", ku = "uid";
static CFStringRef f_cfstr(void *a, const char *s, uint32_t e) { (void)a; (void)e; return strdup(s); }
static unsigned char f_cfget(CFStringRef s, char *b, long n, uint32_t e) { (void)e; snprintf(b, n, "%s", (const char *)s); return 1; }
static void f_rel(const void *p) { free((void *)p); }
static void f_rl(void) {}
static int32_t f_client(CFStringRef n, void *a, void *b, Ref *o) { (void)n; (void)a; (void)b; *o = 1; return 0; }
static int32_t add(CFStringRef n, int dst, ReadProc cb, void *rc, Ref *o) { snprintf(eps[ne].name, 64, "%s", (const char *)n); eps[ne].dst = dst; eps[ne].cb = cb; eps[ne].rc = rc; *o = ++ne; return 0; }
static int32_t f_src(Ref c, CFStringRef n, Ref *o) { (void)c; return add(n, 0, 0, 0, o); }
static int32_t f_dst(Ref c, CFStringRef n, ReadProc cb, void *rc, Ref *o) { (void)c; return add(n, 1, cb, rc, o); }
static int32_t f_recv(Ref s, const void *pl) { for (int i = 0; i < np; i++) if (ports[i].con == s) ports[i].cb(pl, ports[i].rc, 0); return 0; }
static int32_t f_in(Ref c, CFStringRef n, ReadProc cb, void *rc, Ref *o) { (void)c; (void)n; ports[np].cb = cb; ports[np].rc = rc; *o = ++np; return 0; }
static int32_t f_out(Ref c, CFStringRef n, Ref *o) { (void)c; (void)n; *o = 1; return 0; }
static int32_t f_conn(Ref p, Ref s, void *rc) { (void)rc; ports[p - 1].con = s; return 0; }
static int32_t f_send(Ref p, Ref d, const void *pl) { (void)p; eps[d - 1].cb(pl, eps[d - 1].rc, 0); return 0; }
static int32_t f_setint(Ref o, CFStringRef k, int32_t v) { (void)o; (void)k; (void)v; return 0; }
static int32_t f_getstr(Ref e, CFStringRef k, CFStringRef *o) { (void)k; *o = strdup(eps[e - 1].name); return 0; }
static unsigned long cnt(int dst) { unsigned long n = 0; for (int i = 0; i < ne; i++) n += eps[i].dst == dst; return n; }
static Ref nth(int dst, unsigned long k) { for (int i = 0; i < ne; i++) if (eps[i].dst == dst && !k--) return i + 1; return 0; }
static unsigned long f_nsrc(void) { return cnt(0); } static unsigned long f_ndst(void) { return cnt(1); }
static Ref f_gsrc(unsigned long k) { return nth(0, k); } static Ref f_gdst(unsigned long k) { return nth(1, k); }

static void *fake_dlopen(const char *p, int f) { (void)f; return (void *)p; }
static void *fake_dlsym(void *h, const char *n) {
  (void)h;
  static const struct { const char *n; void *p; } T[] = {
    {"CFStringCreateWithCString", f_cfstr}, {"CFStringGetCString", f_cfget}, {"CFRelease", f_rel}, {"CFRunLoopRun", f_rl},
    {"kMIDIPropertyName", &kn}, {"kMIDIPropertyUniqueID", &ku}, {"MIDIClientCreate", f_client}, {"MIDIDestinationCreate", f_dst},
    {"MIDISourceCreate", f_src}, {"MIDIReceived", f_recv}, {"MIDIInputPortCreate", f_in}, {"MIDIOutputPortCreate", f_out},
    {"MIDIPortConnectSource", f_conn}, {"MIDISend", f_send}, {"MIDIObjectSetIntegerProperty", f_setint},
    {"MIDIObjectGetStringProperty", f_getstr}, {"MIDIGetNumberOfSources", f_nsrc}, {"MIDIGetNumberOfDestinations", f_ndst},
    {"MIDIGetSource", f_gsrc}, {"MIDIGetDestination", f_gdst}};
  for (unsigned i = 0; i < sizeof T / sizeof *T; i++) if (!strcmp(T[i].n, n)) return T[i].p;
  return 0;
}
static void *dthread(void *a) { (void)a; char *av[] = {"x", 0}; madenci_main(1, av); return 0; }

int main(void) {
  char *t[] = {"x", "--test", 0}, *l[] = {"x", "--list", 0};
  assert(madenci_main(2, t) == 2);            // port yokken test başarısız olmalı
  pthread_t th; pthread_create(&th, 0, dthread, 0);
  for (int i = 0; i < 100 && ne < 2; i++) usleep(10000);
  assert(cnt(0) == 1 && cnt(1) == 1);          // 1 kaynak + 1 hedef
  assert(madenci_main(2, t) == 0);            // uçtan uca loopback
  assert(madenci_main(1, (char *[]){"x", 0}) == 0 && ne == 2); // ikinci kopya yeni port açmaz
  madenci_main(2, l);
  puts("OK");
  return 0;
}
