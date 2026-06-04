//
//  PhotosView.swift
//  CameraUtils
//
//  Created by Peter Harding on 2026-06-03.
//

import SwiftUI
import Combine


struct PhotosView: View {
    @StateObject private var photoStore = PhotoStore.shared
    @State private var selectedPhotoIndex: Int?
    
    let columns = [
        GridItem(.flexible()),
        GridItem(.flexible()),
        GridItem(.flexible())
    ]
    
    var body: some View {
        NavigationStack {
            Group {
                if photoStore.capturedPhotos.isEmpty {
                    emptyStateView
                } else {
                    photosGridView
                }
            }
            .navigationTitle("Photos")
            .fullScreenCover(item: Binding(
                get: { selectedPhotoIndex.map { PhotoIndexWrapper(index: $0) } },
                set: { selectedPhotoIndex = $0?.index }
            )) { wrapper in
                PhotoDetailView(
                    currentIndex: wrapper.index,
                    photoStore: photoStore,
                    onDismiss: { selectedPhotoIndex = nil }
                )
            }
        }
    }
    
    private var emptyStateView: some View {
        VStack(spacing: 20) {
            Image(systemName: "photo.stack")
                .font(.system(size: 60))
                .foregroundStyle(.secondary)
            
            Text("No Photos Yet")
                .font(.title2)
                .fontWeight(.semibold)
            
            Text("Photos you capture will appear here.")
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding()
    }
    
    private var photosGridView: some View {
        GeometryReader { geometry in
            let itemSize = max(1, (geometry.size.width - 4) / 3)
            
            ScrollView {
                LazyVGrid(columns: columns, spacing: 2) {
                    ForEach(Array(photoStore.capturedPhotos.enumerated()), id: \.element.id) { index, photo in
                        Button {
                            selectedPhotoIndex = index
                        } label: {
                            Image(uiImage: photo.image)
                                .resizable()
                                .scaledToFill()
                                .frame(width: itemSize,
                                       height: itemSize)
                                .clipped()
                        }
                    }
                }
            }
        }
    }
}

// Helper struct to make index identifiable for fullScreenCover
struct PhotoIndexWrapper: Identifiable {
    let id = UUID()
    let index: Int
}

struct PhotoDetailView: View {
    @State private var currentIndex: Int
    let photoStore: PhotoStore
    let onDismiss: () -> Void
    
    @State private var showingDeleteAlert = false
    @State private var showingImageEditor = false
    
    init(currentIndex: Int, photoStore: PhotoStore, onDismiss: @escaping () -> Void) {
        _currentIndex = State(initialValue: currentIndex)
        self.photoStore = photoStore
        self.onDismiss = onDismiss
    }
    
    private var currentPhoto: CapturedPhoto? {
        guard currentIndex >= 0 && currentIndex < photoStore.capturedPhotos.count else {
            return nil
        }
        return photoStore.capturedPhotos[currentIndex]
    }
    
    private func formattedDate(_ date: Date) -> String {
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "yyyy-MM-dd HH:mm:ss"
        return dateFormatter.string(from: date)
    }
    
    var body: some View {
        NavigationStack {
            ZStack {
                Color.black.ignoresSafeArea()
                
                // Use TabView for smooth paging between photos
                TabView(selection: $currentIndex) {
                    ForEach(0..<photoStore.capturedPhotos.count, id: \.self) { index in
                        ZoomableImageView(image: photoStore.capturedPhotos[index].image)
                            .tag(index)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                .ignoresSafeArea()
                
                // Page indicator and metadata overlay
                VStack {
                    Spacer()
                    
                    // Metadata biscuit
                    if let photo = currentPhoto {
                        Text(formattedDate(photo.date))
                            .font(.subheadline)
                            .foregroundStyle(.white)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 10)
                            .background(
                                Capsule()
                                    .fill(.black.opacity(0.6))
                            )
                            .padding(.bottom, 8)
                    }
                    
                    // Page indicator dots
                    if photoStore.capturedPhotos.count > 1 {
                        HStack(spacing: 6) {
                            ForEach(0..<photoStore.capturedPhotos.count, id: \.self) { index in
                                Circle()
                                    .fill(index == currentIndex ? Color.white : Color.white.opacity(0.4))
                                    .frame(width: 7, height: 7)
                            }
                        }
                        .padding(.bottom, 60)
                    }
                }
            }
            .navigationTitle("")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") {
                        onDismiss()
                    }
                }
                
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        showingImageEditor = true
                    } label: {
                        Image(systemName: "slider.horizontal.3")
                    }
                }
                
                ToolbarItem(placement: .destructiveAction) {
                    Button(role: .destructive) {
                        showingDeleteAlert = true
                    } label: {
                        Image(systemName: "trash")
                    }
                }
            }
            .fullScreenCover(isPresented: $showingImageEditor) {
                if let photo = currentPhoto {
                    ImageEditorView(
                        photo: photo,
                        onSave: { editedImage in
                            photoStore.updatePhoto(photo, withImage: editedImage)
                            showingImageEditor = false
                        },
                        onCancel: {
                            showingImageEditor = false
                        }
                    )
                }
            }
            .alert("Delete Photo?", isPresented: $showingDeleteAlert) {
                Button("Cancel", role: .cancel) { }
                Button("Delete", role: .destructive) {
                    if let photo = currentPhoto {
                        photoStore.deletePhoto(photo)
                        
                        // Adjust index after deletion
                        if photoStore.capturedPhotos.isEmpty {
                            onDismiss()
                        } else if currentIndex >= photoStore.capturedPhotos.count {
                            currentIndex = photoStore.capturedPhotos.count - 1
                        }
                    }
                }
            } message: {
                Text("This photo will be permanently deleted from the app.")
            }
        }
    }
}

// MARK: - Zoomable Image View

struct ZoomableImageView: View {
    let image: UIImage
    
    @State private var scale: CGFloat = 1.0
    @State private var lastScale: CGFloat = 1.0
    @State private var offset: CGSize = .zero
    @State private var lastOffset: CGSize = .zero
    
    private let minScale: CGFloat = 1.0
    private let maxScale: CGFloat = 5.0
    
    var body: some View {
        GeometryReader { geometry in
            Image(uiImage: image)
                .resizable()
                .scaledToFit()
                .scaleEffect(scale)
                .offset(offset)
                .frame(width: geometry.size.width, height: geometry.size.height)
                .gesture(
                    MagnificationGesture()
                        .onChanged { value in
                            let delta = value / lastScale
                            lastScale = value
                            
                            // Calculate new scale
                            var newScale = scale * delta
                            newScale = min(max(newScale, minScale), maxScale)
                            scale = newScale
                        }
                        .onEnded { _ in
                            lastScale = 1.0
                            
                            // Reset if zoomed out
                            if scale <= minScale {
                                withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                    scale = minScale
                                    offset = .zero
                                    lastOffset = .zero
                                }
                            } else {
                                // Constrain offset after zoom
                                offset = constrainOffset(offset, scale: scale, in: geometry.size)
                                lastOffset = offset
                            }
                        }
                )
                .gesture(
                    DragGesture()
                        .onChanged { value in
                            // Only allow dragging when zoomed in
                            guard scale > minScale else { return }
                            
                            let newOffset = CGSize(
                                width: lastOffset.width + value.translation.width,
                                height: lastOffset.height + value.translation.height
                            )
                            offset = constrainOffset(newOffset, scale: scale, in: geometry.size)
                        }
                        .onEnded { _ in
                            lastOffset = offset
                        }
                )
                .onTapGesture(count: 2) {
                    // Double tap to toggle zoom
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                        if scale > minScale {
                            // Reset zoom
                            scale = minScale
                            offset = .zero
                            lastOffset = .zero
                        } else {
                            // Zoom to 2x
                            scale = 2.0
                            offset = .zero
                            lastOffset = .zero
                        }
                    }
                }
        }
    }
    
    // Constrain offset to prevent image from going off screen when zoomed
    private func constrainOffset(_ offset: CGSize, scale: CGFloat, in size: CGSize) -> CGSize {
        guard scale > minScale else { return .zero }
        
        // Calculate the scaled image dimensions
        let imageSize = image.size
        let aspectRatio = imageSize.width / imageSize.height
        let viewAspectRatio = size.width / size.height
        
        var scaledWidth: CGFloat
        var scaledHeight: CGFloat
        
        if aspectRatio > viewAspectRatio {
            // Image is wider
            scaledWidth = size.width * scale
            scaledHeight = scaledWidth / aspectRatio
        } else {
            // Image is taller
            scaledHeight = size.height * scale
            scaledWidth = scaledHeight * aspectRatio
        }
        
        // Calculate maximum allowed offset
        let maxOffsetX = max(0, (scaledWidth - size.width) / 2)
        let maxOffsetY = max(0, (scaledHeight - size.height) / 2)
        
        let constrainedWidth = min(max(offset.width, -maxOffsetX), maxOffsetX)
        let constrainedHeight = min(max(offset.height, -maxOffsetY), maxOffsetY)
        
        return CGSize(width: constrainedWidth, height: constrainedHeight)
    }
}

#Preview {
    PhotosView()
}
