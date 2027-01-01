// One device-only Keychain item per pairing and HTTPS origin. Never mutate other accounts.
#import <Foundation/Foundation.h>
#import <Security/Security.h>
#include "gdextension_interface.h"
#if TARGET_OS_IOS
#import <UIKit/UIKit.h>
#import <Network/Network.h>
#include <stdatomic.h>
#endif

static NSString *credential(NSString *action, NSString *scope, NSString *token) {
    if (scope.length != 64) return @"";
    NSDictionary *query = @{ (__bridge id)kSecAttrAccount: scope, (__bridge id)kSecClass: (__bridge id)kSecClassGenericPassword,
                              (__bridge id)kSecAttrService: @"com.yysun.peekpal.sites" };
    if ([action isEqual:@"clear"]) {
        OSStatus s = SecItemDelete((__bridge CFDictionaryRef)query);
        return s == errSecSuccess || s == errSecItemNotFound ? @"ok" : @"";
    }
    if ([action isEqual:@"get"]) {
        NSMutableDictionary *find = query.mutableCopy;
        find[(__bridge id)kSecReturnData] = @YES;
        CFTypeRef data = NULL;
        if (SecItemCopyMatching((__bridge CFDictionaryRef)find, &data) != errSecSuccess) return @"";
        return [[NSString alloc] initWithData:CFBridgingRelease(data) encoding:NSUTF8StringEncoding] ?: @"";
    }
    if (![action isEqual:@"set"] || token.length < 16 || token.length > 2048) return @"";
    NSDictionary *fields = @{ (__bridge id)kSecValueData: [token dataUsingEncoding:NSUTF8StringEncoding],
                               (__bridge id)kSecAttrAccessible: (__bridge id)kSecAttrAccessibleWhenUnlockedThisDeviceOnly };
    OSStatus status = SecItemUpdate((__bridge CFDictionaryRef)query, (__bridge CFDictionaryRef)fields);
    if (status == errSecItemNotFound) {
        NSMutableDictionary *insert = query.mutableCopy;
        [insert addEntriesFromDictionary:fields];
        status = SecItemAdd((__bridge CFDictionaryRef)insert, NULL);
    }
    return status == errSecSuccess ? @"ok" : @"";
}

// Expose Callables through Engine metadata. Use the running Godot's C
// interface, so the iOS export needs no separate C++ bindings or SDK checkout.
static GDExtensionInterfaceGetProcAddress api;
static void *library;
#define FN(type, name) ((GDExtensionInterface##type)api(#name))
#define TYPE(name) GDEXTENSION_VARIANT_TYPE_##name
#define FROM(name) FN(GetVariantFromTypeConstructor, get_variant_from_type_constructor)(TYPE(name))
#define DROP(name) FN(VariantGetPtrDestructor, variant_get_ptr_destructor)(TYPE(name))
typedef struct { uint64_t words[8]; } Slot;

static void string_variant(void *out, const char *text) {
    Slot s;
    FN(StringNewWithUtf8Chars, string_new_with_utf8_chars)(&s, text);
    FROM(STRING)(out, &s);
    DROP(STRING)(&s);
}

static NSString *argument(const void *variant) {
    if (FN(VariantGetType, variant_get_type)(variant) != TYPE(STRING)) return @"";
    Slot s;
    FN(GetVariantToTypeConstructor, get_variant_to_type_constructor)(TYPE(STRING))(&s, (void *)variant);
    char bytes[2048];
    int64_t n = FN(StringToUtf8Chars, string_to_utf8_chars)(&s, bytes, sizeof(bytes));
    DROP(STRING)(&s);
    if (n < 0 || n > sizeof(bytes)) return @"";
    return [[NSString alloc] initWithBytes:bytes length:n encoding:NSUTF8StringEncoding] ?: @"";
}

static void call(void *unused, const void *const *args, GDExtensionInt count, void *out, GDExtensionCallError *error) {
    @autoreleasepool {
        NSString *value = count == 3 ? credential(argument(args[0]), argument(args[1]), argument(args[2])) : @"";
        FN(VariantDestroy, variant_destroy)(out);
        string_variant(out, value.UTF8String);
        error->error = GDEXTENSION_CALL_OK;
    }
}

// Godot 4.8 rotates Core Motion using the app delegate's window. With a
// scene-owned window that can be nil, leaving gravity in portrait axes.
// Only supply the missing rotation. Read on launch and after transitions.
static void gravity_frame(void *unused, const void *const *args, GDExtensionInt count, void *out, GDExtensionCallError *error) {
    const char *frame = "";
#if TARGET_OS_IOS
    UIApplication *app = UIApplication.sharedApplication;
    if (app.delegate.window.windowScene.interfaceOrientation == UIInterfaceOrientationUnknown) {
        for (UIScene *scene in app.connectedScenes) {
            if (![scene isKindOfClass:UIWindowScene.class] || scene.activationState == UISceneActivationStateBackground) continue;
            switch (((UIWindowScene *)scene).interfaceOrientation) {
                case UIInterfaceOrientationLandscapeLeft: frame = "left"; break;
                case UIInterfaceOrientationLandscapeRight: frame = "right"; break;
                case UIInterfaceOrientationPortraitUpsideDown: frame = "inverted"; break;
                default: break;
            }
            break;
        }
    }
#endif
    FN(VariantDestroy, variant_destroy)(out);
    string_variant(out, frame);
    error->error = GDEXTENSION_CALL_OK;
}

static void metadata(bool add, const char *name, GDExtensionCallableCustomCall handler) {
    Slot engine, method, object, key, callback, value, result;
    FN(StringNameNewWithUtf8Chars, string_name_new_with_utf8_chars)(&engine, "Engine");
    void *instance = FN(GlobalGetSingleton, global_get_singleton)(&engine);
    DROP(STRING_NAME)(&engine);
    if (!instance) return;
    FROM(OBJECT)(&object, &instance);
    FN(StringNameNewWithUtf8Chars, string_name_new_with_utf8_chars)(&method, add ? "set_meta" : "remove_meta");
    string_variant(&key, name);
    if (add) {
        GDExtensionCallableCustomInfo2 info = {0};
        info.token = library;
        info.object_id = FN(ObjectGetInstanceId, object_get_instance_id)(instance);
        info.call_func = handler;
        FN(CallableCustomCreate2, callable_custom_create2)(&callback, &info);
        FROM(CALLABLE)(&value, &callback);
        DROP(CALLABLE)(&callback);
    }
    const void *args[] = {&key, &value};
    GDExtensionCallError error;
    FN(VariantCall, variant_call)(&object, &method, args, add ? 2 : 1, &result, &error);
    DROP(STRING_NAME)(&method);
    if (add) FN(VariantDestroy, variant_destroy)(&value);
    FN(VariantDestroy, variant_destroy)(&key);
    FN(VariantDestroy, variant_destroy)(&object);
    FN(VariantDestroy, variant_destroy)(&result);
}

// One short vibration. Questions and stopped turns use the system's own warning and error patterns.
static void vibrate(void *unused, const void *const *args, GDExtensionInt count, void *out, GDExtensionCallError *error) {
#if TARGET_OS_IOS
    @autoreleasepool {
        NSString *kind = count == 1 ? argument(args[0]) : @"";
        dispatch_async(dispatch_get_main_queue(), ^{
            static NSMutableArray *playing; // Released too early, it can stay silent. Keep the last one.
            if (!playing) playing = [NSMutableArray new];
            [playing removeAllObjects];
            if ([kind isEqual:@"question"] || [kind isEqual:@"stopped"]) {
                UINotificationFeedbackGenerator *notice = [UINotificationFeedbackGenerator new];
                [playing addObject:notice];
                [notice notificationOccurred:[kind isEqual:@"question"] ? UINotificationFeedbackTypeWarning : UINotificationFeedbackTypeError];
                return;
            }
            // Soft at 0.35 could not be felt while tilting the phone.
            UIImpactFeedbackStyle style = UIImpactFeedbackStyleLight; // A headline, or tilt and height in flight.
            if ([kind isEqual:@"done"]) style = UIImpactFeedbackStyleMedium;
            else if ([kind isEqual:@"cloud"]) style = UIImpactFeedbackStyleHeavy;
            UIImpactFeedbackGenerator *pulse = [[UIImpactFeedbackGenerator alloc] initWithStyle:style];
            [playing addObject:pulse];
            [pulse impactOccurredWithIntensity:1.0];
        });
    }
#endif
    error->error = GDEXTENSION_CALL_OK;
}

#if TARGET_OS_IOS
#include "listening.h"
#include <arpa/inet.h>

// Local Wi-Fi can work without a default route. Neither status reveals the
// Airplane Mode switch. The locked listener reads only these atomic values.
static nw_path_monitor_t wifiMonitor, defaultMonitor;
static atomic_int wifiState, defaultState;
static void observePath(nw_path_monitor_t monitor, atomic_int *state) {
    atomic_store(state, nw_path_status_invalid);
    if (!monitor) return;
    nw_path_monitor_set_queue(monitor, dispatch_get_main_queue());
    nw_path_monitor_set_update_handler(monitor, ^(nw_path_t path) {
        atomic_store(state, nw_path_get_status(path));
    });
    nw_path_monitor_start(monitor);
}

static void wifiStatus(void *unused, const void *const *args, GDExtensionInt count, void *out, GDExtensionCallError *error) {
    int value = atomic_load(&wifiState);
    FN(VariantDestroy, variant_destroy)(out);
    const char *status = "unknown";
    if (value == nw_path_status_satisfied) status = "available";
    if (value == nw_path_status_unsatisfied)
        status = atomic_load(&defaultState) == nw_path_status_unsatisfied ? "no_network" : "absent";
    string_variant(out, status);
    error->error = GDEXTENSION_CALL_OK;
}

// Keep DNS-SD on the main run loop. Godot polls only while seeking a connection.
// Service names and addresses are hints, never proof of identity.
@interface PeekPalBrowser : NSObject <NSNetServiceBrowserDelegate, NSNetServiceDelegate>
@property(nonatomic,strong) NSNetServiceBrowser *browser;
@property(nonatomic,strong) NSMutableDictionary<NSString *, NSNetService *> *found;
@end
@implementation PeekPalBrowser
- (instancetype)init {
    if ((self = [super init])) {
        _found = [NSMutableDictionary new];
        _browser = [NSNetServiceBrowser new];
        _browser.delegate = self;
        [_browser searchForServicesOfType:@"_peekpal._tcp." inDomain:@"local."];
    }
    return self;
}
- (void)netServiceBrowser:(NSNetServiceBrowser *)browser didFindService:(NSNetService *)service moreComing:(BOOL)more {
    if (self.found.count >= 64 || self.found[service.name]) return;
    if (![service.name isEqual:@"PeekPal"] && ![service.name hasPrefix:@"Windows-"] && ![service.name hasPrefix:@"Mac-"]) return;
    self.found[service.name] = service;
    service.delegate = self;
    [service resolveWithTimeout:5];
}
- (void)netServiceBrowser:(NSNetServiceBrowser *)browser didRemoveService:(NSNetService *)service moreComing:(BOOL)more {
    [self.found[service.name] stop];
    [self.found removeObjectForKey:service.name];
}
- (NSString *)snapshot {
    NSMutableDictionary *addresses = [NSMutableDictionary new];
    for (NSNetService *service in self.found.allValues) {
        if (service.port != 47631) continue;
        for (NSData *data in service.addresses) {
            const struct sockaddr_in *addr = data.bytes;
            if (data.length < sizeof(*addr) || addr->sin_family != AF_INET) continue;
            char ip[INET_ADDRSTRLEN];
            if (inet_ntop(AF_INET, &addr->sin_addr, ip, sizeof(ip))) {
                addresses[service.name] = [NSString stringWithUTF8String:ip];
                break;
            }
        }
    }
    NSData *json = [NSJSONSerialization dataWithJSONObject:addresses options:0 error:nil];
    return [[NSString alloc] initWithData:json encoding:NSUTF8StringEncoding];
}
- (void)stop {
    [self.browser stop];
    for (NSNetService *service in self.found.allValues) [service stop];
}
@end

static PeekPalBrowser *nearby;
static void browse(void *unused, const void *const *args, GDExtensionInt count, void *out, GDExtensionCallError *error) {
    @autoreleasepool {
        if (count == 1 && [argument(args[0]) isEqual:@"stop"]) {
            [nearby stop];
            nearby = nil;
        } else if (!nearby) nearby = [PeekPalBrowser new];
        FN(VariantDestroy, variant_destroy)(out);
        string_variant(out, nearby ? nearby.snapshot.UTF8String : "{}");
        error->error = GDEXTENSION_CALL_OK;
    }
}
#ifdef PEEKPAL_WATCH
// Swift copies these values before dispatching to the main queue.
extern void peekpal_watch(const char *, const char *, const char *, const char *);
static void watchUpdate(void *unused, const void *const *args, GDExtensionInt count, void *out, GDExtensionCallError *error) {
    @autoreleasepool {
        if (count == 4) peekpal_watch(argument(args[0]).UTF8String, argument(args[1]).UTF8String,
                                      argument(args[2]).UTF8String, argument(args[3]).UTF8String);
    }
    error->error = GDEXTENSION_CALL_OK;
}
#endif
#endif

static void register_callbacks(bool add) {
#if TARGET_OS_IOS
    if (!add) { [nearby stop]; nearby = nil; }
    if (add) {
        wifiMonitor = nw_path_monitor_create_with_type(nw_interface_type_wifi);
        defaultMonitor = nw_path_monitor_create();
        observePath(wifiMonitor, &wifiState);
        observePath(defaultMonitor, &defaultState);
    } else {
        if (wifiMonitor) nw_path_monitor_cancel(wifiMonitor);
        if (defaultMonitor) nw_path_monitor_cancel(defaultMonitor);
        wifiMonitor = defaultMonitor = nil;
    }
    metadata(add, "peekpal_wifi", wifiStatus);
    metadata(add, "peekpal_browse", browse);
    metadata(add, "peekpal_listen", listenAudio);
#ifdef PEEKPAL_WATCH
    if (@available(iOS 16.2, *)) {
        metadata(add, "peekpal_watch", watchUpdate);
        peekpal_watch("end", "", "", ""); // Clear any activity left by a terminated process.
    }
#endif
#endif
    metadata(add, "peekpal_sites_keychain", call);
    metadata(add, "peekpal_gravity_frame", gravity_frame);
    metadata(add, "peekpal_vibrate", vibrate);
}

static void start(void *unused, GDExtensionInitializationLevel level) {
    if (level == GDEXTENSION_INITIALIZATION_SCENE) register_callbacks(true);
}
static void stop(void *unused, GDExtensionInitializationLevel level) {
    if (level == GDEXTENSION_INITIALIZATION_SCENE) register_callbacks(false);
}
__attribute__((visibility("default")))
GDExtensionBool peekpal_keychain_init(GDExtensionInterfaceGetProcAddress get, void *lib, GDExtensionInitialization *init) {
    api = get;
    library = lib;
    init->minimum_initialization_level = GDEXTENSION_INITIALIZATION_SCENE;
    init->initialize = start;
    init->deinitialize = stop;
    return true;
}
