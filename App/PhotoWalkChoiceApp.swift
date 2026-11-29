import SwiftUI

@main
struct PhotoWalkChoiceApp: App {
    @State private var model = ComparisonModel(comparator: OnDevicePhotoComparator())

    var body: some Scene {
        WindowGroup {
            ComparisonView(model: model)
        }
    }
}
