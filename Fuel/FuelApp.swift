import SwiftUI

@main struct FuelApp: App {
  @StateObject var store = Store()
  var body: some Scene {
    WindowGroup { RootView().environmentObject(store) }
  }
}
