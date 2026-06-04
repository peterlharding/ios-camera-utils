//
//  PhotoStore.swift
//  CameraUtils
//
//  Created by Peter Harding on 2026-06-03.
//

import SwiftUI
import UIKit
import Combine

@MainActor
class PhotoStore: ObservableObject {
    @Published var capturedPhotos: [CapturedPhoto] = []
    
    static let shared = PhotoStore()
    
    private init() {
        loadPhotos()
    }
    
    func addPhoto(_ image: UIImage) {
        let photo = CapturedPhoto(image: image, date: Date())
        capturedPhotos.insert(photo, at: 0) // Add to beginning
        savePhotos()
    }
    
    func deletePhoto(_ photo: CapturedPhoto) {
        capturedPhotos.removeAll { $0.id == photo.id }
        savePhotos()
    }
    
    func updatePhoto(_ photo: CapturedPhoto, withImage newImage: UIImage) {
        if let index = capturedPhotos.firstIndex(where: { $0.id == photo.id }) {
            capturedPhotos[index] = CapturedPhoto(
                id: photo.id,
                image: newImage,
                date: photo.date
            )
            savePhotos()
        }
    }
    
    private func savePhotos() {
        // Save photos to Documents directory
        let fileManager = FileManager.default
        guard let documentsURL = fileManager.urls(for: .documentDirectory, in: .userDomainMask).first else {
            return
        }
        
        let photosURL = documentsURL.appendingPathComponent("CapturedPhotos")
        
        // Create directory if needed
        try? fileManager.createDirectory(at: photosURL, withIntermediateDirectories: true)
        
        // Save each photo
        for photo in capturedPhotos {
            let photoURL = photosURL.appendingPathComponent("\(photo.id.uuidString).jpg")
            if let imageData = photo.image.jpegData(compressionQuality: 0.8) {
                try? imageData.write(to: photoURL)
            }
        }
        
        // Save metadata
        let metadataURL = photosURL.appendingPathComponent("metadata.json")
        let metadata = capturedPhotos.map { PhotoMetadata(id: $0.id, date: $0.date) }
        if let data = try? JSONEncoder().encode(metadata) {
            try? data.write(to: metadataURL)
        }
    }
    
    private func loadPhotos() {
        let fileManager = FileManager.default
        guard let documentsURL = fileManager.urls(for: .documentDirectory, in: .userDomainMask).first else {
            return
        }
        
        let photosURL = documentsURL.appendingPathComponent("CapturedPhotos")
        let metadataURL = photosURL.appendingPathComponent("metadata.json")
        
        // Load metadata
        guard let metadataData = try? Data(contentsOf: metadataURL),
              let metadata = try? JSONDecoder().decode([PhotoMetadata].self, from: metadataData) else {
            return
        }
        
        // Load photos
        var loadedPhotos: [CapturedPhoto] = []
        for meta in metadata {
            let photoURL = photosURL.appendingPathComponent("\(meta.id.uuidString).jpg")
            if let imageData = try? Data(contentsOf: photoURL),
               let image = UIImage(data: imageData) {
                loadedPhotos.append(CapturedPhoto(id: meta.id, image: image, date: meta.date))
            }
        }
        
        capturedPhotos = loadedPhotos
    }
}

struct CapturedPhoto: Identifiable {
    var id = UUID()
    let image: UIImage
    let date: Date
}

struct PhotoMetadata: Codable {
    let id: UUID
    let date: Date
}
