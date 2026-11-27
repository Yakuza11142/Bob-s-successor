/* android/src/main/cpp/native_stub.c */
#include <stdint.h>

/* Pure-code C bridge stub for Android NDK / CMake native builds */
int32_t heist_android_bridge_ready(void) {
    return 1;
}
