import SwiftUI
import PDFKit
import UniformTypeIdentifiers

struct LibraryView: View {
    @StateObject var viewModel: LibraryViewModel
    @State private var isImporting: Bool = false

    init(viewModel: LibraryViewModel) {
        _viewModel = StateObject(wrappedValue: viewModel)
    }

    var body: some View {
        NavigationStack {
            Group {
                if viewModel.books.isEmpty {
                    VStack(spacing: 16) {
                        Image(systemName: "doc.richtext")
                            .imageScale(.large)
                            .font(.system(size: 48))
                            .foregroundColor(.secondary)
                        Text("Import a PDF to begin.")
                            .foregroundColor(.secondary)
                        Button("Import from Files") {
                            isImporting = true
                        }
                        .buttonStyle(.borderedProminent)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    List(viewModel.books) { book in
                        NavigationLink(value: book) {
                            BookRowView(book: book)
                        }
                    }
                    .listStyle(.plain)
                }
            }
            .navigationTitle("Library")
            .toolbar {
                ToolbarItemGroup(placement: .navigationBarTrailing) {
                    NavigationLink(destination: SettingsView(store: viewModel.settingsStore)) {
                        Image(systemName: "gearshape")
                    }
                    Button {
                        isImporting = true
                    } label: {
                        Image(systemName: "square.and.arrow.down")
                    }
                    .accessibilityLabel("Import PDF")
                }
            }
            .navigationDestination(for: Book.self) { book in
                ReaderView(viewModel: ReaderViewModel(book: book,
                                                      settingsStore: viewModel.settingsStore,
                                                      libraryViewModel: viewModel))
            }
        }
        .onAppear {
            viewModel.refreshImports()
        }
        .sheet(isPresented: $isImporting) {
            DocumentPicker { urls in
                if !urls.isEmpty {
                    viewModel.importDocuments(from: urls)
                }
            }
        }
    }
}

private struct BookRowView: View {
    let book: Book
    @State private var cover: UIImage? = nil

    var body: some View {
        HStack(spacing: 16) {
            coverImage
                .resizable()
                .frame(width: 64, height: 96)
                .cornerRadius(8)
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.primary.opacity(0.1)))
            VStack(alignment: .leading, spacing: 4) {
                Text(book.title)
                    .font(.headline)
                if let lastOpened = book.lastOpenedAt {
                    Text("Opened \(lastOpened.formatted(.relative(presentation: .named)))")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
        }
        .task {
            if cover == nil {
                cover = generateCover()
            }
        }
    }

    private var coverImage: Image {
        if let cover {
            return Image(uiImage: cover)
        }
        return Image(systemName: "doc.text")
    }

    private func generateCover() -> UIImage? {
        guard let document = PDFDocument(url: book.fileURL),
              let page = document.page(at: 0) else { return nil }
        let size = CGSize(width: 128, height: 192)
        return page.thumbnail(of: size, for: .artBox)
    }
}

private struct DocumentPicker: UIViewControllerRepresentable {
    var completion: ([URL]) -> Void

    func makeUIViewController(context: Context) -> UIDocumentPickerViewController {
        let controller = UIDocumentPickerViewController(forOpeningContentTypes: [UTType.pdf], asCopy: false)
        controller.delegate = context.coordinator
        controller.allowsMultipleSelection = true
        return controller
    }

    func updateUIViewController(_ uiViewController: UIDocumentPickerViewController, context: Context) {}

    func makeCoordinator() -> Coordinator {
        Coordinator(completion: completion)
    }

    final class Coordinator: NSObject, UIDocumentPickerDelegate {
        let completion: ([URL]) -> Void

        init(completion: @escaping ([URL]) -> Void) {
            self.completion = completion
        }

        func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
            completion(urls)
        }

        func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
            completion([])
        }
    }
}
