#ifndef NOVAPAD_MULTITOUCH_BRIDGE_H
#define NOVAPAD_MULTITOUCH_BRIDGE_H

#include <stdint.h>
#include <stddef.h>
#include <stdbool.h>

#ifdef __cplusplus
extern "C" {
#endif

typedef struct {
    float x;
    float y;
} NovaMTPoint;

typedef struct {
    NovaMTPoint position;
    NovaMTPoint velocity;
} NovaMTVector;

/*
 * Exact 96-byte ABI layout for Apple's MultitouchSupport.framework MTTouch struct
 * across macOS x86_64 and arm64.
 */
typedef struct {
    int32_t frame;
    double timestamp;
    int32_t pathIndex;
    int32_t state;
    int32_t fingerID;
    int32_t handID;
    NovaMTVector normalizedVector;
    float zTotal;
    int32_t field9;
    float angle;
    float majorAxis;
    float minorAxis;
    NovaMTVector absoluteVector;
    int32_t field14;
    int32_t field15;
    float zDensity;
} NovaMTTouch;

_Static_assert(sizeof(NovaMTPoint) == 8, "NovaMTPoint must be 8 bytes");
_Static_assert(sizeof(NovaMTVector) == 16, "NovaMTVector must be 16 bytes");
_Static_assert(sizeof(NovaMTTouch) == 96, "NovaMTTouch must be 96 bytes");

typedef void (*NovaMTContactHandler)(
    const void *device,
    const NovaMTTouch *touches,
    int32_t count,
    double timestamp,
    int32_t frame
);

/*
 * Dynamically loads MultitouchSupport.framework via dlopen/dlsym.
 * Returns true if the framework and required symbols are available.
 */
bool nova_mt_is_available(void);

/*
 * Starts listening to all connected multitouch trackpad devices.
 * Returns the number of devices started (0 if none or unavailable).
 */
int32_t nova_mt_start(NovaMTContactHandler handler);

/*
 * Stops listening and unregisters callbacks on all started devices.
 */
void nova_mt_stop(void);

/*
 * Returns the last human-readable status message from the bridge.
 */
const char *nova_mt_last_status(void);

#ifdef __cplusplus
}
#endif

#endif /* NOVAPAD_MULTITOUCH_BRIDGE_H */
