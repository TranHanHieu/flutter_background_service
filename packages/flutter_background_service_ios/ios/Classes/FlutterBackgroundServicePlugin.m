#import "FlutterBackgroundServicePlugin.h"
#if __has_include(<flutter_background_service_ios/flutter_background_service_ios-Swift.h>)
#import <flutter_background_service_ios/flutter_background_service_ios-Swift.h>
#else
// Support project import fallback if the generated compatibility header
// is not copied when this plugin is created as a library.
// https://forums.swift.org/t/swift-static-libraries-dont-copy-generated-objective-c-header/19816
#import "flutter_background_service_ios-Swift.h"
#endif
#import <objc/runtime.h>

@interface GeneratedPluginRegistrant : NSObject
+ (void)registerWithRegistry:(NSObject<FlutterPluginRegistry>*)registry;
@end


@implementation FlutterBackgroundServicePlugin
+ (void)registerWithRegistrar:(NSObject<FlutterPluginRegistrar>*)registrar {
  [SwiftFlutterBackgroundServicePlugin registerWithRegistrar:registrar];
}

+ (void)setPluginRegistrantCallback:(FlutterPluginRegistrantCallback)callback {
    [SwiftFlutterBackgroundServicePlugin setPluginRegistrantCallback:callback];
}

+ (nullable Class)lookupGeneratedPluginRegistrant {
    NSString* classNameToCompare = @"GeneratedPluginRegistrant";
    return NSClassFromString(classNameToCompare);
}

// Plugin dạng singleton (giữ MethodChannel/EventChannel của engine đăng ký SAU CÙNG) KHÔNG được đăng ký lên
// engine nền: FLTFirebaseMessagingPlugin.configureWithFlutterMethodChannel ghi đè `_channel` bằng channel của
// engine nền; khi engine đó bị destroyContext/dealloc, push FCM tới sau đó gọi sendOnChannel trên engine
// đã chết -> NSAssertionHandler "Sending a message before the FlutterEngine has been run" (SIGABRT), và
// push không còn tới Dart của engine chính. firebase_app_check tương tự (setStreamHandler trên engine đã chết).
static NSArray<NSString *> *_skippedPluginClassNames;

+ (NSArray<NSString *> *)skippedPluginClassNames {
    if (_skippedPluginClassNames == nil) {
        // Swift class không có @objc(name) thì tên runtime là "<module>.<Class>".
        _skippedPluginClassNames = @[
            @"FLTFirebaseMessagingPlugin",
            @"firebase_app_check.FirebaseAppCheckPlugin",
            @"FirebaseAppCheckPlugin",
        ];
    }
    return _skippedPluginClassNames;
}

+ (void)setSkippedPluginClassNames:(NSArray<NSString *> *)names {
    _skippedPluginClassNames = [names copy];
}

+ (void)registerEngine:(FlutterEngine*)engine {
    Class registrant = [FlutterBackgroundServicePlugin lookupGeneratedPluginRegistrant];
    SEL sel = @selector(registerWithRegistrar:);
    NSMutableArray<NSValue *> *swizzled = [NSMutableArray array];
    NSMutableArray<NSValue *> *originals = [NSMutableArray array];

    // Chạy đồng bộ trên main thread (cùng thread với đăng ký plugin của engine chính) nên không có
    // đăng ký nào khác xen vào giữa lúc tạm vô hiệu hoá; luôn khôi phục ngay sau đó.
    @synchronized (self) {
        IMP noop = imp_implementationWithBlock(^(id _self, id registrar) {
            NSLog(@"[flutter_background_service_ios] skip %@ registration on background engine", _self);
        });
        for (NSString *name in [FlutterBackgroundServicePlugin skippedPluginClassNames]) {
            Class cls = NSClassFromString(name);
            Method m = cls ? class_getClassMethod(cls, sel) : NULL;
            if (m == NULL) continue;
            // Chỉ vô hiệu hoá method do chính class đó định nghĩa (không chạm method kế thừa của lớp cha).
            Class sup = class_getSuperclass(object_getClass(cls));
            if (sup != NULL && class_getInstanceMethod(sup, sel) == m) continue;
            [swizzled addObject:[NSValue valueWithPointer:m]];
            [originals addObject:[NSValue valueWithPointer:(void *)method_getImplementation(m)]];
            method_setImplementation(m, noop);
        }
        @try {
            [registrant registerWithRegistry:engine];
        } @finally {
            for (NSUInteger i = 0; i < swizzled.count; i++) {
                method_setImplementation((Method)[swizzled[i] pointerValue], (IMP)[originals[i] pointerValue]);
            }
            imp_removeBlock(noop);
        }
    }
}
@end
