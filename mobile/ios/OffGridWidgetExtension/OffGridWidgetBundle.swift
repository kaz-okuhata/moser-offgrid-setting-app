import SwiftUI
import WidgetKit

@main
struct OffGridWidgetBundle: WidgetBundle {
  var body: some Widget {
    OffGridHomeWidget()
    if #available(iOS 16.2, *) {
      OffGridLiveActivity()
    }
  }
}
