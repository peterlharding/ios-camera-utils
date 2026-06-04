//
//  CameraManager.swift
//  CameraUtils
//
//  Created by Peter Harding on 2026-06-03.
//

import AVFoundation
import UIKit
import SwiftUI
import Combine


@MainActor
class CameraManager: NSObject, ObservableObject {
    @Published var isAuthorized = false
    @Published var capturedImage: UIImage?
    @Published var currentZoomFactor: CGFloat = 1.0
    
    let session = AVCaptureSession()
    private var photoOutput = AVCapturePhotoOutput()
    private var currentCameraPosition: AVCaptureDevice.Position = .back
    private var rotationCoordinator: AVCaptureDevice.RotationCoordinator?
    private var currentCamera: AVCaptureDevice?
    weak var previewLayer: AVCaptureVideoPreviewLayer? {
        didSet {
            // When preview layer is set, update rotation coordinator if camera is already set up
            if let camera = currentCamera {
                setupRotationCoordinator(for: camera)
            }
        }
    }
    private var rotationObservation: AnyCancellable?
    
    // Zoom-related properties
    private var initialZoomFactor: CGFloat = 1.0
    
    override init() {
        super.init()
    }
    
    func checkAuthorization() async {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            isAuthorized = true
            setupCamera()
            
        case .notDetermined:
            let granted = await AVCaptureDevice.requestAccess(for: .video)
            if granted {
                isAuthorized = true
                setupCamera()
            }
            
        default:
            isAuthorized = false
        }
    }
    
    private func setupCamera() {
        session.beginConfiguration()
        session.sessionPreset = .photo
        
        // Setup camera input
        guard let camera = AVCaptureDevice.default(.builtInWideAngleCamera, 
                                                   for: .video, 
                                                   position: currentCameraPosition),
              let input = try? AVCaptureDeviceInput(device: camera) else {
            session.commitConfiguration()
            return
        }
        
        currentCamera = camera
        
        if session.canAddInput(input) {
            session.addInput(input)
        }
        
        // Setup photo output
        if session.canAddOutput(photoOutput) {
            session.addOutput(photoOutput)
            photoOutput.maxPhotoQualityPrioritization = .quality
        }
        
        session.commitConfiguration()
        
        // Setup rotation coordinator (will be properly initialized when preview layer is set)
        if previewLayer != nil {
            setupRotationCoordinator(for: camera)
        }
        
        // Start session on background thread
        let captureSession = session
        Task.detached {
            captureSession.startRunning()
        }
    }
    
    private func setupRotationCoordinator(for camera: AVCaptureDevice) {
        // Create rotation coordinator with preview layer
        rotationCoordinator = AVCaptureDevice.RotationCoordinator(device: camera, previewLayer: previewLayer)
        
        // Cancel previous observation
        rotationObservation?.cancel()
        
        // Observe rotation changes and update preview layer automatically
        rotationObservation = rotationCoordinator?.publisher(for: \.videoRotationAngleForHorizonLevelPreview)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] angle in
                self?.updatePreviewLayerRotation(angle: angle)
            }
        
        // Apply initial rotation immediately and retry if connection not ready
        applyInitialRotation()
    }
    
    private func applyInitialRotation() {
        guard let rotationCoordinator = rotationCoordinator else { return }
        
        let angle = rotationCoordinator.videoRotationAngleForHorizonLevelPreview
        
        // Check if connection is available
        if previewLayer?.connection != nil {
            updatePreviewLayerRotation(angle: angle)
        } else {
            // Connection not ready yet, try again shortly
            Task { @MainActor in
                try? await Task.sleep(nanoseconds: 50_000_000) // 0.05 seconds
                applyInitialRotation()
            }
        }
    }
    
    private func updatePreviewLayerRotation(angle: CGFloat) {
        guard let previewLayer = previewLayer,
              let connection = previewLayer.connection else {
            return
        }
        
        connection.videoRotationAngle = angle
    }
    
    func capturePhoto() {
        let settings = AVCapturePhotoSettings()
        
        // Set the photo rotation using AVCaptureDeviceRotationCoordinator (iOS 17+)
        if let rotationCoordinator = rotationCoordinator {
            if let photoOutputConnection = photoOutput.connection(with: .video) {
                let videoRotationAngle = rotationCoordinator.videoRotationAngleForHorizonLevelCapture
                photoOutputConnection.videoRotationAngle = videoRotationAngle
            }
        }
        
        photoOutput.capturePhoto(with: settings, delegate: self)
    }
    
    func switchCamera() {
        session.beginConfiguration()
        
        // Remove existing inputs
        session.inputs.forEach { input in
            session.removeInput(input)
        }
        
        // Switch camera position
        currentCameraPosition = currentCameraPosition == .back ? .front : .back
        
        // Add new input
        guard let camera = AVCaptureDevice.default(.builtInWideAngleCamera,
                                                   for: .video,
                                                   position: currentCameraPosition),
              let input = try? AVCaptureDeviceInput(device: camera) else {
            session.commitConfiguration()
            return
        }
        
        currentCamera = camera
        
        if session.canAddInput(input) {
            session.addInput(input)
        }
        
        session.commitConfiguration()
        
        // Update rotation coordinator for the new camera
        if previewLayer != nil {
            setupRotationCoordinator(for: camera)
        }
    }
    
    // MARK: - Zoom Control
    
    func updateZoom(scale: CGFloat) {
        guard let camera = currentCamera else { return }
        
        do {
            try camera.lockForConfiguration()
            
            // Calculate new zoom factor based on pinch scale
            let newZoomFactor = min(max(initialZoomFactor * scale, camera.minAvailableVideoZoomFactor), camera.maxAvailableVideoZoomFactor)
            camera.videoZoomFactor = newZoomFactor
            currentZoomFactor = newZoomFactor
            
            camera.unlockForConfiguration()
        } catch {
            print("Error updating zoom: \(error)")
        }
    }
    
    func finalizeZoom() {
        guard let camera = currentCamera else { return }
        // Save the current zoom factor as the new baseline
        initialZoomFactor = camera.videoZoomFactor
        currentZoomFactor = camera.videoZoomFactor
    }
    
    func resetZoom() {
        guard let camera = currentCamera else { return }
        
        do {
            try camera.lockForConfiguration()
            camera.videoZoomFactor = 1.0
            camera.unlockForConfiguration()
            initialZoomFactor = 1.0
            currentZoomFactor = 1.0
        } catch {
            print("Error resetting zoom: \(error)")
        }
    }
}

extension CameraManager: AVCapturePhotoCaptureDelegate {
    nonisolated func photoOutput(_ output: AVCapturePhotoOutput, 
                                didFinishProcessingPhoto photo: AVCapturePhoto, 
                                error: Error?) {
        guard error == nil,
              let imageData = photo.fileDataRepresentation(),
              let image = UIImage(data: imageData) else {
            return
        }
        
        Task { @MainActor in
            // Save to photo library
            UIImageWriteToSavedPhotosAlbum(image, nil, nil, nil)
            
            // Save to app's photo store
            PhotoStore.shared.addPhoto(image)
            
            self.capturedImage = image
        }
    }
}
