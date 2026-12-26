import SwiftUI
import UIKit

struct ReceiverView: View {
    @State private var downloadedFile: URL?

    var body: some View {
        ReceiverWebView(downloadedFile: $downloadedFile)
            .ignoresSafeArea()
            .preferredColorScheme(.dark)
            .onAppear { UIApplication.shared.isIdleTimerDisabled = true }
            .onDisappear { UIApplication.shared.isIdleTimerDisabled = false }
            .sheet(isPresented: Binding(
                get: { downloadedFile != nil },
                set: { if !$0 { downloadedFile = nil } }
            )) {
                if let downloadedFile {
                    ShareSheet(url: downloadedFile)
                }
            }
    }
}

private struct ShareSheet: UIViewControllerRepresentable {
    let url: URL

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: [url], applicationActivities: nil)
    }

    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}
