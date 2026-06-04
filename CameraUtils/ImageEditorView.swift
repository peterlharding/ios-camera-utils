//
//  ImageEditorView.swift
//  CameraUtils
//
//  Created by Peter Harding on 2026-06-04.
//

import SwiftUI

struct ImageEditorView: View {
    let photo: CapturedPhoto
    let onSave: (UIImage) -> Void
    let onCancel: () -> Void
    
    @State private var editedImage: UIImage
    @State private var selectedTool: EditTool = .crop
    @State private var showingSaveAlert = false
    
    // Crop properties
    @State private var cropRect: CGRect = .zero
    @State private var imageFrame: CGRect = .zero
    
    // Rotation properties
    @State private var rotationAngle: Angle = .zero
    
    // Resize properties
    @State private var resizeScale: CGFloat = 1.0
    
    // Filters
    @State private var brightness: Double = 0.0
    @State private var contrast: Double = 1.0
    @State private var saturation: Double = 1.0
    
    init(photo: CapturedPhoto, onSave: @escaping (UIImage) -> Void, onCancel: @escaping () -> Void) {
        self.photo = photo
        self.onSave = onSave
        self.onCancel = onCancel
        _editedImage = State(initialValue: photo.image)
    }
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Tool picker
                Picker("Tool", selection: $selectedTool) {
                    ForEach(EditTool.allCases) { tool in
                        Label(tool.rawValue, systemImage: tool.icon)
                            .tag(tool)
                    }
                }
                .pickerStyle(.segmented)
                .padding()
                .onChange(of: selectedTool) { oldValue, newValue in
                    if newValue == .crop {
                        // Reset crop state when switching to crop tool
                        cropRect = .zero
                        imageFrame = .zero
                    }
                }
                
                // Image canvas
                ZStack {
                    Color.black.opacity(0.9)
                    
                    switch selectedTool {
                    case .crop:
                        CropImageView(
                            image: editedImage,
                            cropRect: $cropRect,
                            imageFrame: $imageFrame
                        )
                        .id("crop-\(editedImage.hash)")
                    case .rotate:
                        RotateImageView(
                            image: editedImage,
                            rotationAngle: $rotationAngle
                        )
                    case .resize:
                        ResizeImageView(
                            image: editedImage,
                            scale: $resizeScale
                        )
                    case .filters:
                        FilterImageView(
                            image: editedImage,
                            brightness: $brightness,
                            contrast: $contrast,
                            saturation: $saturation
                        )
                    }
                }
                .frame(maxHeight: .infinity)
                
                // Tool controls
                toolControlsView
                    .padding()
                    .background(.regularMaterial)
            }
            .navigationTitle("Edit Photo")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        onCancel()
                    }
                }
                
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        showingSaveAlert = true
                    }
                }
            }
            .alert("Save Changes?", isPresented: $showingSaveAlert) {
                Button("Cancel", role: .cancel) { }
                Button("Save") {
                    applyEditsAndSave()
                }
            } message: {
                Text("This will save your edits and replace the original photo.")
            }
        }
    }
    
    @ViewBuilder
    private var toolControlsView: some View {
        VStack(spacing: 16) {
            switch selectedTool {
            case .crop:
                VStack(spacing: 8) {
                    Text("Crop")
                        .font(.headline)
                    
                    HStack(spacing: 12) {
                        Button {
                            resetCrop()
                        } label: {
                            Label("Reset", systemImage: "arrow.counterclockwise")
                        }
                        .buttonStyle(.bordered)
                        
                        Button {
                            applyCrop()
                        } label: {
                            Label("Apply Crop", systemImage: "checkmark")
                        }
                        .buttonStyle(.borderedProminent)
                    }
                }
                
            case .rotate:
                VStack(spacing: 8) {
                    Text("Rotate")
                        .font(.headline)
                    
                    HStack(spacing: 12) {
                        Button {
                            withAnimation {
                                rotationAngle = .degrees(rotationAngle.degrees - 90)
                            }
                        } label: {
                            Image(systemName: "rotate.left")
                        }
                        .buttonStyle(.bordered)
                        
                        Button {
                            withAnimation {
                                rotationAngle = .degrees(rotationAngle.degrees + 90)
                            }
                        } label: {
                            Image(systemName: "rotate.right")
                        }
                        .buttonStyle(.bordered)
                        
                        Button {
                            applyRotation()
                        } label: {
                            Label("Apply", systemImage: "checkmark")
                        }
                        .buttonStyle(.borderedProminent)
                    }
                    
                    Slider(value: Binding(
                        get: { rotationAngle.degrees },
                        set: { rotationAngle = .degrees($0) }
                    ), in: -180...180)
                    .padding(.horizontal)
                }
                
            case .resize:
                VStack(spacing: 8) {
                    Text("Resize: \(Int(resizeScale * 100))%")
                        .font(.headline)
                    
                    Slider(value: $resizeScale, in: 0.25...2.0)
                    
                    HStack(spacing: 12) {
                        Button {
                            resizeScale = 1.0
                        } label: {
                            Label("Reset", systemImage: "arrow.counterclockwise")
                        }
                        .buttonStyle(.bordered)
                        
                        Button {
                            applyResize()
                        } label: {
                            Label("Apply", systemImage: "checkmark")
                        }
                        .buttonStyle(.borderedProminent)
                    }
                }
                
            case .filters:
                VStack(spacing: 12) {
                    Text("Filters")
                        .font(.headline)
                    
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Image(systemName: "sun.max")
                                .frame(width: 30)
                            Text("Brightness")
                                .frame(width: 100, alignment: .leading)
                            Slider(value: $brightness, in: -1...1)
                        }
                        
                        HStack {
                            Image(systemName: "circle.lefthalf.filled")
                                .frame(width: 30)
                            Text("Contrast")
                                .frame(width: 100, alignment: .leading)
                            Slider(value: $contrast, in: 0...2)
                        }
                        
                        HStack {
                            Image(systemName: "paintpalette")
                                .frame(width: 30)
                            Text("Saturation")
                                .frame(width: 100, alignment: .leading)
                            Slider(value: $saturation, in: 0...2)
                        }
                    }
                    .font(.subheadline)
                    
                    HStack(spacing: 12) {
                        Button {
                            resetFilters()
                        } label: {
                            Label("Reset", systemImage: "arrow.counterclockwise")
                        }
                        .buttonStyle(.bordered)
                        
                        Button {
                            applyFilters()
                        } label: {
                            Label("Apply", systemImage: "checkmark")
                        }
                        .buttonStyle(.borderedProminent)
                    }
                }
            }
        }
    }
    
    // MARK: - Editing Actions
    
    private func resetCrop() {
        // Force reinit by resetting to zero
        cropRect = .zero
        imageFrame = .zero
        
        // Small delay to ensure the view updates
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
            // This will trigger re-initialization in CropImageView
            print("🔄 Reset triggered")
        }
    }
    
    private func applyCrop() {
        guard cropRect != .zero, imageFrame != .zero else { return }
        
        // First, normalize the image orientation
        let normalizedImage = editedImage.normalized()
        
        // Calculate the scale factor between display and actual image
        let imageSize = normalizedImage.size
        let displaySize = imageFrame.size
        
        let scaleX = imageSize.width / displaySize.width
        let scaleY = imageSize.height / displaySize.height
        
        // Convert crop rect from display coordinates to image coordinates
        let cropOriginX = (cropRect.origin.x - imageFrame.origin.x) * scaleX
        let cropOriginY = (cropRect.origin.y - imageFrame.origin.y) * scaleY
        let cropWidth = cropRect.width * scaleX
        let cropHeight = cropRect.height * scaleY
        
        let imageCropRect = CGRect(
            x: cropOriginX,
            y: cropOriginY,
            width: cropWidth,
            height: cropHeight
        )
        
        print("📐 Image size: \(imageSize)")
        print("📐 Display size: \(displaySize)")
        print("📐 Crop rect (display): \(cropRect)")
        print("📐 Crop rect (image): \(imageCropRect)")
        
        // Crop the image using Core Graphics
        guard let cgImage = normalizedImage.cgImage,
              let croppedCGImage = cgImage.cropping(to: imageCropRect) else {
            print("❌ Failed to crop image")
            return
        }
        
        editedImage = UIImage(cgImage: croppedCGImage)
        
        // Reset crop state
        cropRect = .zero
        imageFrame = .zero
    }
    
    private func applyRotation() {
        let rotatedImage = editedImage.rotated(by: rotationAngle)
        editedImage = rotatedImage
        rotationAngle = .zero
    }
    
    private func applyResize() {
        let newSize = CGSize(
            width: editedImage.size.width * resizeScale,
            height: editedImage.size.height * resizeScale
        )
        
        let renderer = UIGraphicsImageRenderer(size: newSize)
        let resizedImage = renderer.image { _ in
            editedImage.draw(in: CGRect(origin: .zero, size: newSize))
        }
        
        editedImage = resizedImage
        resizeScale = 1.0
    }
    
    private func resetFilters() {
        brightness = 0.0
        contrast = 1.0
        saturation = 1.0
    }
    
    private func applyFilters() {
        guard let ciImage = CIImage(image: editedImage) else { return }
        
        var outputImage = ciImage
        
        // Apply brightness and contrast
        if let colorControls = CIFilter(name: "CIColorControls") {
            colorControls.setValue(outputImage, forKey: kCIInputImageKey)
            colorControls.setValue(brightness, forKey: kCIInputBrightnessKey)
            colorControls.setValue(contrast, forKey: kCIInputContrastKey)
            colorControls.setValue(saturation, forKey: kCIInputSaturationKey)
            
            if let output = colorControls.outputImage {
                outputImage = output
            }
        }
        
        let context = CIContext()
        if let cgImage = context.createCGImage(outputImage, from: outputImage.extent) {
            editedImage = UIImage(cgImage: cgImage)
        }
        
        resetFilters()
    }
    
    private func applyEditsAndSave() {
        onSave(editedImage)
    }
}

// MARK: - Edit Tool Enum

enum EditTool: String, CaseIterable, Identifiable {
    case crop = "Crop"
    case rotate = "Rotate"
    case resize = "Resize"
    case filters = "Filters"
    
    var id: String { rawValue }
    
    var icon: String {
        switch self {
        case .crop: return "crop"
        case .rotate: return "rotate.right"
        case .resize: return "arrow.up.left.and.arrow.down.right"
        case .filters: return "camera.filters"
        }
    }
}

// MARK: - Crop Image View

struct CropImageView: View {
    let image: UIImage
    @Binding var cropRect: CGRect
    @Binding var imageFrame: CGRect
    
    var body: some View {
        GeometryReader { geometry in
            let calculatedFrame = calculateImageFrame(containerSize: geometry.size)
            let _ = initializeIfNeeded(calculatedFrame: calculatedFrame)
            
            ZStack {
                // Dark background
                Color.black.opacity(0.5)
                    .ignoresSafeArea()
                
                // Display image centered
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .frame(width: geometry.size.width, height: geometry.size.height)
                
                // Crop overlay with handles
                if cropRect != .zero && imageFrame != .zero {
                    CropOverlayView(
                        cropRect: $cropRect,
                        imageFrame: imageFrame
                    )
                }
            }
        }
    }
    
    private func initializeIfNeeded(calculatedFrame: CGRect) {
        if cropRect == .zero && calculatedFrame != .zero {
            DispatchQueue.main.async {
                print("🔵 Initializing with frame: \(calculatedFrame)")
                imageFrame = calculatedFrame
                
                let padding: CGFloat = 20
                cropRect = CGRect(
                    x: calculatedFrame.minX + padding,
                    y: calculatedFrame.minY + padding,
                    width: calculatedFrame.width - padding * 2,
                    height: calculatedFrame.height - padding * 2
                )
                
                print("✅ cropRect set to: \(cropRect)")
                print("✅ imageFrame set to: \(imageFrame)")
            }
        }
    }
    
    private func calculateImageFrame(containerSize: CGSize) -> CGRect {
        guard containerSize.width > 0 && containerSize.height > 0 else {
            return .zero
        }
        
        let imageAspect = image.size.width / image.size.height
        let viewAspect = containerSize.width / containerSize.height
        
        let displayFrame: CGRect
        
        if imageAspect > viewAspect {
            // Image is wider - fit to width
            let displayWidth = containerSize.width
            let displayHeight = displayWidth / imageAspect
            let yOffset = (containerSize.height - displayHeight) / 2
            displayFrame = CGRect(
                x: 0,
                y: yOffset,
                width: displayWidth,
                height: displayHeight
            )
        } else {
            // Image is taller - fit to height
            let displayHeight = containerSize.height
            let displayWidth = displayHeight * imageAspect
            let xOffset = (containerSize.width - displayWidth) / 2
            displayFrame = CGRect(
                x: xOffset,
                y: 0,
                width: displayWidth,
                height: displayHeight
            )
        }
        
        return displayFrame
    }
}

// MARK: - Image Frame Preference Key (No longer used, keeping for compatibility)

struct ImageFramePreferenceKey: PreferenceKey {
    static var defaultValue: CGRect = .zero
    static func reduce(value: inout CGRect, nextValue: () -> CGRect) {
        value = nextValue()
    }
}

// MARK: - Crop Overlay View

struct CropOverlayView: View {
    @Binding var cropRect: CGRect
    let imageFrame: CGRect
    
    @State private var activeHandle: CropHandle?
    @State private var dragStart: CGRect = .zero
    
    private let handleSize: CGFloat = 44
    private let cornerHandleVisualSize: CGFloat = 24
    private let edgeHandleLength: CGFloat = 50
    private let edgeHandleThickness: CGFloat = 6
    private let minCropSize: CGFloat = 80
    
    var body: some View {
        ZStack {
            // Dimmed overlay outside crop area
            DimmedOverlay(cropRect: cropRect)
            
            // Dashed border rectangle
            Rectangle()
                .strokeBorder(
                    style: StrokeStyle(
                        lineWidth: 2,
                        dash: [10, 5]
                    )
                )
                .foregroundColor(.white)
                .frame(width: cropRect.width, height: cropRect.height)
                .position(x: cropRect.midX, y: cropRect.midY)
            
            // Rule of thirds grid
            CropGridView(cropRect: cropRect)
            
            // Corner handles - 4 corners
            ForEach(CropHandle.corners, id: \.self) { handle in
                CornerHandleView()
                    .position(handlePosition(for: handle))
                    .highPriorityGesture(
                        DragGesture(minimumDistance: 0)
                            .onChanged { value in
                                handleDrag(handle: handle, value: value)
                            }
                            .onEnded { _ in
                                dragStart = .zero
                                activeHandle = nil
                            }
                    )
            }
            
            // Edge handles - 4 edges
            ForEach(CropHandle.edges, id: \.self) { handle in
                EdgeHandleView(isHorizontal: handle == .top || handle == .bottom)
                    .position(handlePosition(for: handle))
                    .highPriorityGesture(
                        DragGesture(minimumDistance: 0)
                            .onChanged { value in
                                handleDrag(handle: handle, value: value)
                            }
                            .onEnded { _ in
                                dragStart = .zero
                                activeHandle = nil
                            }
                    )
            }
            
            // Center drag area for moving entire crop box
            Rectangle()
                .fill(Color.clear)
                .contentShape(Rectangle())
                .frame(width: max(10, cropRect.width - 60), height: max(10, cropRect.height - 60))
                .position(x: cropRect.midX, y: cropRect.midY)
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { value in
                            if dragStart == .zero {
                                dragStart = cropRect
                            }
                            moveCropRect(value: value)
                        }
                        .onEnded { _ in
                            dragStart = .zero
                        }
                )
        }
    }
    
    private func handlePosition(for handle: CropHandle) -> CGPoint {
        switch handle {
        case .topLeft:
            return CGPoint(x: cropRect.minX, y: cropRect.minY)
        case .topRight:
            return CGPoint(x: cropRect.maxX, y: cropRect.minY)
        case .bottomLeft:
            return CGPoint(x: cropRect.minX, y: cropRect.maxY)
        case .bottomRight:
            return CGPoint(x: cropRect.maxX, y: cropRect.maxY)
        case .top:
            return CGPoint(x: cropRect.midX, y: cropRect.minY)
        case .bottom:
            return CGPoint(x: cropRect.midX, y: cropRect.maxY)
        case .left:
            return CGPoint(x: cropRect.minX, y: cropRect.midY)
        case .right:
            return CGPoint(x: cropRect.maxX, y: cropRect.midY)
        }
    }
    
    private func handleDrag(handle: CropHandle, value: DragGesture.Value) {
        if dragStart == .zero {
            dragStart = cropRect
            activeHandle = handle
            print("🟢 Started dragging \(handle), cropRect: \(cropRect)")
        }
        
        var newRect = dragStart
        let translation = value.translation
        
        print("🔵 Dragging \(handle), translation: \(translation)")
        
        switch handle {
        case .topLeft:
            newRect.origin.x += translation.width
            newRect.origin.y += translation.height
            newRect.size.width -= translation.width
            newRect.size.height -= translation.height
            
        case .topRight:
            newRect.origin.y += translation.height
            newRect.size.width += translation.width
            newRect.size.height -= translation.height
            
        case .bottomLeft:
            newRect.origin.x += translation.width
            newRect.size.width -= translation.width
            newRect.size.height += translation.height
            
        case .bottomRight:
            newRect.size.width += translation.width
            newRect.size.height += translation.height
            
        case .top:
            newRect.origin.y += translation.height
            newRect.size.height -= translation.height
            
        case .bottom:
            newRect.size.height += translation.height
            
        case .left:
            newRect.origin.x += translation.width
            newRect.size.width -= translation.width
            
        case .right:
            newRect.size.width += translation.width
        }
        
        // Enforce minimum size
        if newRect.width >= minCropSize && newRect.height >= minCropSize {
            // Constrain to image bounds
            newRect = constrainToImageBounds(newRect)
            print("🟡 New cropRect: \(newRect)")
            cropRect = newRect
        } else {
            print("🔴 Size too small: \(newRect.size)")
        }
    }
    
    private func moveCropRect(value: DragGesture.Value) {
        var newRect = dragStart
        newRect.origin.x += value.translation.width
        newRect.origin.y += value.translation.height
        
        // Constrain to image bounds
        newRect = constrainToImageBounds(newRect)
        cropRect = newRect
    }
    
    private func constrainToImageBounds(_ rect: CGRect) -> CGRect {
        var constrained = rect
        
        // Keep within image frame
        if constrained.minX < imageFrame.minX {
            constrained.origin.x = imageFrame.minX
        }
        if constrained.minY < imageFrame.minY {
            constrained.origin.y = imageFrame.minY
        }
        if constrained.maxX > imageFrame.maxX {
            constrained.origin.x = imageFrame.maxX - constrained.width
        }
        if constrained.maxY > imageFrame.maxY {
            constrained.origin.y = imageFrame.maxY - constrained.height
        }
        
        // Also constrain size if it extends beyond bounds
        if constrained.maxX > imageFrame.maxX {
            constrained.size.width = imageFrame.maxX - constrained.minX
        }
        if constrained.maxY > imageFrame.maxY {
            constrained.size.height = imageFrame.maxY - constrained.minY
        }
        
        return constrained
    }
}

// MARK: - Crop Handle Enum

enum CropHandle: Hashable {
    case topLeft, topRight, bottomLeft, bottomRight
    case top, bottom, left, right
    
    static let corners: [CropHandle] = [.topLeft, .topRight, .bottomLeft, .bottomRight]
    static let edges: [CropHandle] = [.top, .bottom, .left, .right]
}

// MARK: - Corner Handle View

struct CornerHandleView: View {
    var body: some View {
        ZStack {
            // White outer circle with shadow
            Circle()
                .fill(Color.white)
                .frame(width: 24, height: 24)
                .shadow(color: .black.opacity(0.4), radius: 3, x: 0, y: 2)
            
            // Blue inner circle
            Circle()
                .fill(Color.blue)
                .frame(width: 18, height: 18)
        }
    }
}

// MARK: - Edge Handle View

struct EdgeHandleView: View {
    let isHorizontal: Bool
    
    var body: some View {
        RoundedRectangle(cornerRadius: 3)
            .fill(Color.white)
            .frame(
                width: isHorizontal ? 50 : 6,
                height: isHorizontal ? 6 : 50
            )
            .shadow(color: .black.opacity(0.4), radius: 3, x: 0, y: 2)
    }
}

// MARK: - Dimmed Overlay

struct DimmedOverlay: View {
    let cropRect: CGRect
    
    var body: some View {
        GeometryReader { geometry in
            // Create dimmed overlay with cutout
            ZStack {
                // Full screen dark overlay
                Rectangle()
                    .fill(Color.black.opacity(0.6))
                    .frame(width: geometry.size.width, height: geometry.size.height)
                
                // Clear cutout for crop area
                Rectangle()
                    .fill(Color.clear)
                    .frame(width: cropRect.width, height: cropRect.height)
                    .position(x: cropRect.midX, y: cropRect.midY)
                    .blendMode(.destinationOut)
            }
            .compositingGroup()
        }
    }
}

// MARK: - Crop Grid View

struct CropGridView: View {
    let cropRect: CGRect
    
    var body: some View {
        ZStack {
            // Vertical lines (rule of thirds)
            ForEach(1..<3) { i in
                Path { path in
                    let x = cropRect.minX + (cropRect.width / 3) * CGFloat(i)
                    path.move(to: CGPoint(x: x, y: cropRect.minY))
                    path.addLine(to: CGPoint(x: x, y: cropRect.maxY))
                }
                .stroke(Color.white.opacity(0.5), lineWidth: 1)
            }
            
            // Horizontal lines (rule of thirds)
            ForEach(1..<3) { i in
                Path { path in
                    let y = cropRect.minY + (cropRect.height / 3) * CGFloat(i)
                    path.move(to: CGPoint(x: cropRect.minX, y: y))
                    path.addLine(to: CGPoint(x: cropRect.maxX, y: y))
                }
                .stroke(Color.white.opacity(0.5), lineWidth: 1)
            }
        }
    }
}

// MARK: - Rotate Image View

struct RotateImageView: View {
    let image: UIImage
    @Binding var rotationAngle: Angle
    
    var body: some View {
        Image(uiImage: image)
            .resizable()
            .scaledToFit()
            .rotationEffect(rotationAngle)
            .padding()
    }
}

// MARK: - Resize Image View

struct ResizeImageView: View {
    let image: UIImage
    @Binding var scale: CGFloat
    
    var body: some View {
        VStack {
            Spacer()
            
            Image(uiImage: image)
                .resizable()
                .scaledToFit()
                .scaleEffect(scale)
            
            Spacer()
            
            Text("Original: \(Int(image.size.width))×\(Int(image.size.height))")
                .font(.caption)
                .foregroundStyle(.white)
                .padding(.bottom, 4)
            
            Text("New: \(Int(image.size.width * scale))×\(Int(image.size.height * scale))")
                .font(.caption)
                .foregroundStyle(.white)
        }
        .padding()
    }
}

// MARK: - Filter Image View

struct FilterImageView: View {
    let image: UIImage
    @Binding var brightness: Double
    @Binding var contrast: Double
    @Binding var saturation: Double
    
    var filteredImage: UIImage {
        guard let ciImage = CIImage(image: image) else { return image }
        
        var outputImage = ciImage
        
        if let colorControls = CIFilter(name: "CIColorControls") {
            colorControls.setValue(outputImage, forKey: kCIInputImageKey)
            colorControls.setValue(brightness, forKey: kCIInputBrightnessKey)
            colorControls.setValue(contrast, forKey: kCIInputContrastKey)
            colorControls.setValue(saturation, forKey: kCIInputSaturationKey)
            
            if let output = colorControls.outputImage {
                outputImage = output
            }
        }
        
        let context = CIContext()
        if let cgImage = context.createCGImage(outputImage, from: outputImage.extent) {
            return UIImage(cgImage: cgImage)
        }
        
        return image
    }
    
    var body: some View {
        Image(uiImage: filteredImage)
            .resizable()
            .scaledToFit()
            .padding()
    }
}

// MARK: - UIImage Extensions

extension UIImage {
    func rotated(by angle: Angle) -> UIImage {
        let radians = CGFloat(angle.radians)
        
        var newSize = CGRect(origin: .zero, size: size)
            .applying(CGAffineTransform(rotationAngle: radians))
            .size
        
        // Trim off the rounded corners
        newSize.width = floor(newSize.width)
        newSize.height = floor(newSize.height)
        
        let renderer = UIGraphicsImageRenderer(size: newSize)
        let rotatedImage = renderer.image { context in
            let cgContext = context.cgContext
            
            // Move origin to middle
            cgContext.translateBy(x: newSize.width / 2, y: newSize.height / 2)
            
            // Rotate around middle
            cgContext.rotate(by: radians)
            
            // Draw the image
            draw(in: CGRect(
                x: -size.width / 2,
                y: -size.height / 2,
                width: size.width,
                height: size.height
            ))
        }
        
        return rotatedImage
    }
    
    /// Returns a normalized version of the image with correct orientation
    func normalized() -> UIImage {
        // If image is already in correct orientation, return it
        if imageOrientation == .up {
            return self
        }
        
        // Render the image in correct orientation
        UIGraphicsBeginImageContextWithOptions(size, false, scale)
        draw(in: CGRect(origin: .zero, size: size))
        let normalizedImage = UIGraphicsGetImageFromCurrentImageContext() ?? self
        UIGraphicsEndImageContext()
        
        return normalizedImage
    }
}

#Preview {
    ImageEditorView(
        photo: CapturedPhoto(
            image: UIImage(systemName: "photo")!,
            date: Date()
        ),
        onSave: { _ in },
        onCancel: { }
    )
}
