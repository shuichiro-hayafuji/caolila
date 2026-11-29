import SwiftUI

@main
struct PhotoWalkChoiceApp: App {
    @State private var store = ComparisonStore(comparator: OnDevicePhotoComparator(), loadPhoto: PhotoLoader.load)

    var body: some Scene {
        WindowGroup {
            ComparisonView(store: store)
        }
    }
}
