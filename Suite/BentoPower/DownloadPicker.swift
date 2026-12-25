import AppKit
import SwiftUI

struct DownloadPicker: View {
  @ObservedObject var model: PowerModel
  @State private var items: [PartialDownload] = []
  @State private var loading = false
  @State private var issue: String?
  @State private var refreshID = UUID()
  private let folder = FileManager.default.urls(for: .downloadsDirectory, in: .userDomainMask).first

  var body: some View {
    VStack(alignment: .leading, spacing: 14) {
      HStack {
        Label("Choose a download", systemImage: "arrow.down.circle.fill").font(.title2.bold())
        Spacer()
        Button {
          refreshID = UUID()
        } label: {
          Image(systemName: "arrow.clockwise")
        }
        .disabled(loading).help("Refresh downloads").accessibilityLabel("Refresh downloads")
      }
      Text(
        "These items in Downloads may still be downloading. Paused or abandoned downloads can also appear."
      ).foregroundColor(.secondary).fixedSize(horizontal: false, vertical: true)
      Group {
        if loading {
          ProgressView().controlSize(.small)
        } else if items.isEmpty {
          VStack(spacing: 8) {
            Image(systemName: "tray").font(.title).foregroundColor(.secondary)
            Text(issue == nil ? "No downloads found" : "No downloads to show").font(.headline)
            Text("Start a download and refresh, or choose a file elsewhere.").foregroundColor(
              .secondary)
          }
        } else {
          ScrollView {
            LazyVStack(spacing: 0) {
              ForEach(items) { item in
                Button {
                  select(item)
                } label: {
                  HStack(spacing: 12) {
                    Image(systemName: "arrow.down.doc").font(.title2).foregroundColor(.indigo)
                    VStack(alignment: .leading, spacing: 3) {
                      Text(item.name).fontWeight(.semibold).lineLimit(1).truncationMode(.middle)
                      Text(
                        "Updated \(item.modified, style: .relative) ago · .\(item.url.pathExtension)"
                      ).foregroundColor(.secondary).font(.caption)
                    }
                    Spacer()
                    Image(systemName: "chevron.right").foregroundColor(.secondary)
                  }.padding(12).contentShape(Rectangle())
                }.buttonStyle(.plain).help(item.url.lastPathComponent)
                Divider()
              }
            }
          }
        }
      }.frame(maxWidth: .infinity, minHeight: 170, maxHeight: 210)
        .background(Color.secondary.opacity(0.06)).cornerRadius(10)
      if let issue {
        Text(issue).foregroundColor(.secondary).fixedSize(horizontal: false, vertical: true)
      }
      HStack {
        Button("Browse…") { browse() }
        Spacer()
        Button("Cancel") { model.pickingDownload = false }.keyboardShortcut(.cancelAction)
      }
    }.frame(width: 460).padding(22).task(id: refreshID) {
      guard let folder else {
        issue = "Choose a file with Browse."
        return
      }
      loading = true
      issue = nil
      do {
        let found = try await Task.detached(priority: .userInitiated) {
          try PartialDownload.list(in: folder)
        }.value
        if !Task.isCancelled { items = found }
      } catch {
        items = []
        issue = "BentoPower couldn’t list Downloads. Use Browse to pick a file directly."
      }
      loading = false
    }
  }

  private func select(_ item: PartialDownload) {
    guard item.matches(item.url) else {
      issue = "That download has changed. Refresh the list and try again."
      return
    }
    model.sessionNote = nil
    model.draft.mode = .download
    model.draft.file = item.url
    model.pickingDownload = false
  }
  private func browse() {
    let panel = NSOpenPanel()
    panel.canChooseDirectories = true
    panel.directoryURL = folder
    panel.prompt = "Choose"
    panel.message = "Choose a download in progress ending in .download, .crdownload or .part."
    guard panel.runModal() == .OK, let url = panel.url else { return }
    guard let item = PartialDownload(url) else {
      issue = "Choose an in-progress .download, .crdownload or .part item."
      return
    }
    select(item)
  }
}
