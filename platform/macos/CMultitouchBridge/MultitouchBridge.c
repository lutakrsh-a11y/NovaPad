#include "MultitouchBridge.h"

#include <CoreFoundation/CoreFoundation.h>
#include <dlfcn.h>
#include <pthread.h>
#include <stdio.h>
#include <string.h>

typedef CFArrayRef (*MTDeviceCreateListFn)(void);
typedef int (*MTRegisterContactFrameCallbackFn)(const void *device, NovaMTContactHandler callback);
typedef int (*MTUnregisterContactFrameCallbackFn)(const void *device, NovaMTContactHandler callback);
typedef int (*MTDeviceStartFn)(const void *device, int mode);
typedef int (*MTDeviceStopFn)(const void *device);

static pthread_mutex_t g_mt_lock = PTHREAD_MUTEX_INITIALIZER;
static void *g_mt_handle = NULL;
static MTDeviceCreateListFn g_create_list = NULL;
static MTRegisterContactFrameCallbackFn g_register_cb = NULL;
static MTUnregisterContactFrameCallbackFn g_unregister_cb = NULL;
static MTDeviceStartFn g_start_device = NULL;
static MTDeviceStopFn g_stop_device = NULL;

static NovaMTContactHandler g_active_handler = NULL;
static CFArrayRef g_devices = NULL;
static char g_status[256] = "Not initialized";

static void set_status(const char *msg) {
    snprintf(g_status, sizeof(g_status), "%s", msg ? msg : "");
}

static bool load_symbols_locked(void) {
    if (g_mt_handle != NULL) {
        return g_create_list && g_register_cb && g_start_device && g_stop_device;
    }

    const char *fw_path = "/System/Library/PrivateFrameworks/MultitouchSupport.framework/MultitouchSupport";
    g_mt_handle = dlopen(fw_path, RTLD_NOW);
    if (!g_mt_handle) {
        set_status("MultitouchSupport.framework could not be loaded");
        return false;
    }

    g_create_list = (MTDeviceCreateListFn)dlsym(g_mt_handle, "MTDeviceCreateList");
    g_register_cb = (MTRegisterContactFrameCallbackFn)dlsym(g_mt_handle, "MTRegisterContactFrameCallback");
    g_unregister_cb = (MTUnregisterContactFrameCallbackFn)dlsym(g_mt_handle, "MTUnregisterContactFrameCallback");
    g_start_device = (MTDeviceStartFn)dlsym(g_mt_handle, "MTDeviceStart");
    g_stop_device = (MTDeviceStopFn)dlsym(g_mt_handle, "MTDeviceStop");

    if (!g_create_list || !g_register_cb || !g_start_device || !g_stop_device) {
        set_status("Required MultitouchSupport symbols missing");
        dlclose(g_mt_handle);
        g_mt_handle = NULL;
        g_create_list = NULL;
        g_register_cb = NULL;
        g_unregister_cb = NULL;
        g_start_device = NULL;
        g_stop_device = NULL;
        return false;
    }

    set_status("MultitouchSupport ready");
    return true;
}

static void trampoline_callback(
    const void *device,
    const NovaMTTouch *touches,
    int32_t count,
    double timestamp,
    int32_t frame
) {
    NovaMTContactHandler handler = g_active_handler;
    if (handler != NULL && touches != NULL && count > 0) {
        handler(device, touches, count, timestamp, frame);
    }
}

bool nova_mt_is_available(void) {
    pthread_mutex_lock(&g_mt_lock);
    bool ok = load_symbols_locked();
    pthread_mutex_unlock(&g_mt_lock);
    return ok;
}

static void stop_locked(void) {
    if (g_devices != NULL) {
        CFIndex n = CFArrayGetCount(g_devices);
        for (CFIndex i = 0; i < n; i++) {
            const void *dev = CFArrayGetValueAtIndex(g_devices, i);
            if (dev != NULL) {
                if (g_unregister_cb) {
                    g_unregister_cb(dev, trampoline_callback);
                }
                if (g_stop_device) {
                    g_stop_device(dev);
                }
            }
        }
        CFRelease(g_devices);
        g_devices = NULL;
    }
    g_active_handler = NULL;
}

int32_t nova_mt_start(NovaMTContactHandler handler) {
    if (handler == NULL) {
        return 0;
    }

    pthread_mutex_lock(&g_mt_lock);
    if (!load_symbols_locked()) {
        pthread_mutex_unlock(&g_mt_lock);
        return 0;
    }

    stop_locked();
    g_active_handler = handler;

    CFArrayRef list = g_create_list();
    if (!list) {
        g_active_handler = NULL;
        set_status("MTDeviceCreateList returned NULL");
        pthread_mutex_unlock(&g_mt_lock);
        return 0;
    }

    CFIndex n = CFArrayGetCount(list);
    int32_t started = 0;
    for (CFIndex i = 0; i < n; i++) {
        const void *dev = CFArrayGetValueAtIndex(list, i);
        if (dev != NULL) {
            g_register_cb(dev, trampoline_callback);
            if (g_start_device(dev, 0) == 0) {
                started++;
            }
        }
    }

    g_devices = list;
    char msg[128];
    snprintf(msg, sizeof(msg), "Listening on %d multitouch device(s)", started);
    set_status(msg);

    pthread_mutex_unlock(&g_mt_lock);
    return started;
}

void nova_mt_stop(void) {
    pthread_mutex_lock(&g_mt_lock);
    stop_locked();
    set_status("Stopped");
    pthread_mutex_unlock(&g_mt_lock);
}

const char *nova_mt_last_status(void) {
    return g_status;
}
