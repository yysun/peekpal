// One coarse fix per idle flight. No placemark lookup or location history.
#import <CoreLocation/CoreLocation.h>

@interface Flight : NSObject <CLLocationManagerDelegate>
@end
@implementation Flight
- (void)locationManagerDidChangeAuthorization:(CLLocationManager *)manager {
    switch (manager.authorizationStatus) {
        case kCLAuthorizationStatusNotDetermined: [manager requestWhenInUseAuthorization]; break;
        case kCLAuthorizationStatusAuthorized: [manager requestLocation]; break;
        default: exit(1);
    }
}
- (void)locationManager:(CLLocationManager *)manager didFailWithError:(NSError *)error {
    exit(1);
}
- (void)locationManager:(CLLocationManager *)manager didUpdateLocations:(NSArray<CLLocation *> *)locations {
    CLLocation *fix = locations.lastObject;
    if (!fix || fix.horizontalAccuracy < 0 || fix.horizontalAccuracy > 20000 ||
        fabs(fix.timestamp.timeIntervalSinceNow) > 300) exit(1);
    printf("%.1f %.1f\n", fix.coordinate.latitude, fix.coordinate.longitude);
    exit(0);
}
@end

int main(void) {
    @autoreleasepool {
        Flight *delegate = [Flight new];
        CLLocationManager *manager = [CLLocationManager new];
        manager.desiredAccuracy = kCLLocationAccuracyThreeKilometers;
        manager.delegate = delegate;
        [[NSRunLoop currentRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:45]];
    }
    return 1;
}
