#import <Flutter/Flutter.h>

@interface FlutterBackgroundServicePlugin : NSObject<FlutterPlugin>
+ (void)registerEngine:(FlutterEngine*)engine;
/// Tên class plugin KHÔNG đăng ký lên engine nền (plugin singleton giữ channel của engine đăng ký sau cùng).
/// Mặc định: FLTFirebaseMessagingPlugin, firebase_app_check.
@property (class, nonatomic, copy) NSArray<NSString *> *skippedPluginClassNames;
@end
