#include "my_application.h"

int main(int argc, char** argv) {
  // The small assistant card (top right, always on top) needs to place its own window, which
  // Wayland does not allow; XWayland does. KOMA_ASIST_WAYLAND=1 keeps native Wayland.
  if (g_getenv("WAYLAND_DISPLAY") != nullptr && g_getenv("DISPLAY") != nullptr &&
      g_getenv("KOMA_ASIST_WAYLAND") == nullptr) {
    g_setenv("GDK_BACKEND", "x11", FALSE);
  }
  g_autoptr(MyApplication) app = my_application_new();
  return g_application_run(G_APPLICATION(app), argc, argv);
}
