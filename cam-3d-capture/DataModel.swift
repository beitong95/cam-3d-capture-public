/*
See the License.txt file for this sample’s licensing information.
*/

import AVFoundation
import SwiftUI
import os.log
import CoreImage
import CoreGraphics
import CocoaMQTT


//TODO: save all camera matrix into one txt file. -- for faster copy behavior


final class DataModel: ObservableObject {
    let camera = Camera()

    let path = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
    
    @Published var viewfinderImage: Image?
    
    @Published var extrinsicMatrixStr: String = ""
    
    @Published var isResetWorldEnabled: Bool = true
    
    @Published var fileCountStr: String = ""
    
    @Published var fileCountWarning: Bool = false
    
    @Published var recordingName: String = ""
    
    @Published var mqttBrokerAddress: String = "test.mosquitto.org"
    
    @Published var saveFrameInterval: String = "1"
        
    

    var isPhotosLoaded = false
    var currnetFolderPath = ""
    var currentFrameNumber: Int32 = 0
    
    let dateFormatter = DateFormatter()
    
    init() {
        dateFormatter.dateFormat = "yyyy-MM-dd_HH-mm-ss"
        Task {
            await handleCameraVideos() // we can re-use preview stream to save the video
        }
    }
    
    func loadPreviousWorld(url: URL) {
        camera.arSession.pause()
        camera.resetSession()
        Task {
            await camera.start(url: url)
        }
    }
    
    func startTakingVideo() {
        if isResetWorldEnabled {
            camera.arSession.pause()
            camera.resetSession()
            Task {
                await camera.start(url: nil)
            }
        }
        camera.isTakingVideo = true
    }
    
    func stopTakingVideo() {
        camera.isTakingVideo = false
        saveExperience()

        
    }
    
    func handleCameraVideos() async {
        let imageStream = camera.videoStream
            .map {($0.0.uiimage, $0.1, $0.2, $0.3, $0.4)}
        
        for await data in imageStream {
            Task { @MainActor in
                viewfinderImage = data.0.1 // show preview
                extrinsicMatrixStr = simd_float4x4ToString_display(matrix: data.2) // show pose as floating window
            }
            if self.camera.isTakingVideo {
                self.currentFrameNumber += 1
                var saveFrameIntevalInt32 = Int32(saveFrameInterval) ?? 1
                if saveFrameIntevalInt32 < 1 || saveFrameIntevalInt32 > 30 {
                    saveFrameIntevalInt32 = 1
                }
                if self.currentFrameNumber % saveFrameIntevalInt32 == 0 {
                    Task {
                        //                    saveUIImage(uiimage: data.0.0, index: currentFrameNumber)
                        //                    saveIntrinsics(mat: data.1, index: currentFrameNumber)
                        //                    saveExtrinsics(mat: data.2, index: currentFrameNumber)
                        saveAll(intrinsics: data.1, extrinsics: data.2, rgb: data.0.0, timestampInMs: data.3, status: data.4, index: currentFrameNumber)
                        
                    }
                }
            }
        }
    }
    
    func updateDataFolder() {
        let currentDate = Date()
        let formattedDateString = self.dateFormatter.string(from: currentDate)
        if recordingName.isEmpty {
            currnetFolderPath = formattedDateString
                } else {
            currnetFolderPath = "\(recordingName)_\(formattedDateString)"
        }
        try? FileManager.default.createDirectory(atPath: self.path.appendingPathComponent(currnetFolderPath).appendingPathComponent("rgb").path, withIntermediateDirectories: true, attributes: nil)
        try? FileManager.default.createDirectory(atPath: self.path.appendingPathComponent(currnetFolderPath).appendingPathComponent("poses").path, withIntermediateDirectories: true, attributes: nil)
        try? FileManager.default.createDirectory(atPath: self.path.appendingPathComponent(currnetFolderPath).appendingPathComponent("calibration").path, withIntermediateDirectories: true, attributes: nil)
        
        currentFrameNumber = -1
    }
    
    
    func simd_float3x3ToString(matrix: simd_float3x3) -> String {
        var matrixString = ""
        for row in 0..<3 {
            for col in 0..<3 {
                let element = matrix[row][col]
                matrixString += "\(element)\t"
            }
            matrixString += "\n"
        }
        return matrixString
    }
    
    func simd_float4x4ToString(matrix: simd_float4x4) -> String {
        var matrixString = ""
        for row in 0..<4 {
            for col in 0..<4 {
                let element = matrix[row][col]
                matrixString += "\(element)\t"
            }
            matrixString += "\n"
        }
        return matrixString
    }
    
    func simd_float4x4ToString_display(matrix: simd_float4x4) -> String {
        var matrixString = ""
        for row in 0..<4 {
            for col in 0..<4 {
                let element = matrix[row][col]
                if element >= 0 {
                    let element_string = String(format: "%.2f", element).padding(toLength: 6, withPad: " ", startingAt: 0)
                    matrixString += " \(element_string)"
                } else {
                    let element_string = String(format: "%.2f", element).padding(toLength: 7, withPad: " ", startingAt: 0)
                    matrixString += "\(element_string)"
                }
            }
            if row != 3 {
                matrixString += "\n"
            }
        }
        return matrixString
    }
    
    func getFileCountFromFolder(_ name: String) -> Int? {
        do {
            let filePath = path.appendingPathComponent(self.currnetFolderPath).appendingPathComponent(name)
            let fileURLs = try FileManager.default.contentsOfDirectory(at: filePath, includingPropertiesForKeys: nil)
            let numberOfFiles = fileURLs.count
            return numberOfFiles
        }
        catch {
            return nil
        }

    }
    
//    func getFileCountFromFolder(_ name: String) -> Int? {
//        let filePath = path.appendingPathComponent(self.currnetFolderPath).appendingPathComponent(name)
//        do {
//            let fileEnumerator = FileManager.default.enumerator(at: filePath, includingPropertiesForKeys: nil)
//            var count = 0
//            while let file = fileEnumerator?.nextObject() as? NSURL {
//                var isDirectory: ObjCBool = false
//                if FileManager.default.fileExists(atPath: file.path!, isDirectory: &isDirectory) {
//                    if !isDirectory.boolValue {
//                        count += 1
//                    }
//                }
//            }
//            return count
//        } catch {
//            return nil
//        }
//    }
    
    func updateFileCounterStr() {
        fileCountStr = getFileCountStr()
    }
    
    
    private func getFileCountStr() -> String {
        var resultString = ""
        
        var numberOfCalibrationFiles = getFileCountFromFolder("calibration") ?? -1
        var numberOfPosesFiles = getFileCountFromFolder("poses") ?? -1
        var numberOfRGBFiles = getFileCountFromFolder("rgb") ?? -1
        
//        if numberOfRGBFiles == 300 {
//            numberOfRGBFiles += 1
//        }
        
        if numberOfRGBFiles != numberOfPosesFiles || numberOfPosesFiles != numberOfCalibrationFiles {
            fileCountWarning = true
        } else {
            fileCountWarning = false
        }
        
        var title = "C".padding(toLength: 7, withPad: " ", startingAt: 0)
        title += "P".padding(toLength: 7, withPad: " ", startingAt: 0)
        title += "R".padding(toLength: 7, withPad: " ", startingAt: 0)
        
        var countsStr = String(format: "%05d", numberOfCalibrationFiles).padding(toLength: 7, withPad: " ", startingAt: 0)
        countsStr += String(format: "%05d", numberOfPosesFiles).padding(toLength: 7, withPad: " ", startingAt: 0)
        countsStr += String(format: "%05d", numberOfRGBFiles).padding(toLength: 7, withPad: " ", startingAt: 0)
        resultString = title + "\n" + countsStr
        return resultString
    }
    
    func saveAll(intrinsics: simd_float3x3, extrinsics: simd_float4x4, rgb: UIImage, timestampInMs:Int, status: String, index: Int32) {
        saveIntrinsics(mat: intrinsics, timestampInMs: timestampInMs, status: status, index: index)
        saveExtrinsics(mat: extrinsics, timestampInMs: timestampInMs, status: status, index: index)
        saveUIImage(uiimage: rgb, timestampInMs: timestampInMs, status: status, index: index)
    }
    
    
    func saveIntrinsics(mat: simd_float3x3, timestampInMs: Int, status: String, index: Int32) {
        let filePath = path.appendingPathComponent(self.currnetFolderPath).appendingPathComponent("calibration").appendingPathComponent("\(String(format: "%05d", index))_\(timestampInMs)_\(status).txt")
        do {
            try self.simd_float3x3ToString(matrix: mat).write(to: filePath, atomically: true, encoding: .utf8)
        } catch {
            print("Error writing the matrix to the file: \(error.localizedDescription)")
        }
    }
    
    func saveExtrinsics(mat: simd_float4x4, timestampInMs: Int, status: String, index: Int32) {
        let filePath = path.appendingPathComponent(self.currnetFolderPath).appendingPathComponent("poses").appendingPathComponent("\(String(format: "%05d", index))_\(timestampInMs)_\(status).txt")
        do {
            try self.simd_float4x4ToString(matrix: mat).write(to: filePath, atomically: true, encoding: .utf8)
        } catch {
            print("Error writing the matrix to the file: \(error.localizedDescription)")
        }
    }
    
    func saveUIImage(uiimage: UIImage, timestampInMs: Int, status: String, index: Int32) {
        let filePath = path.appendingPathComponent(self.currnetFolderPath).appendingPathComponent("rgb").appendingPathComponent("\(String(format: "%05d", index))_\(timestampInMs)_\(status).jpg")
        if let data = uiimage.jpegData(compressionQuality: 0.8) {
            do {
                try data.write(to: filePath)
            } catch {
                print("Unexpected error: \(error)")
            }
        }
        
    }
    
    /// - Tag: GetWorldMap reference Apple exsample code
    private func saveExperience() {
        self.camera.arSession.getCurrentWorldMap { worldMap, error in
            guard let map = worldMap
            else {
                print("Can't get current world map \(error!.localizedDescription)")
                return
            }
            
            // Add a snapshot image indicating where the map was captured.
            guard let snapshotAnchor = SnapshotAnchor(capturing: self.camera.arSession)
                else { fatalError("Can't take snapshot") }
            map.anchors.append(snapshotAnchor)
            
            do {
                let data = try NSKeyedArchiver.archivedData(withRootObject: map, requiringSecureCoding: true)
                try data.write(to: self.path.appendingPathComponent(self.currnetFolderPath).appendingPathComponent("map.arexperience"), options: [.atomic])
            } catch {
                fatalError("Can't save map: \(error.localizedDescription)")
            }
        }
    }
}
    
fileprivate extension CIImage {
    
    var uiimage: (UIImage, Image) {
        let context = CIContext(options: nil)
        let cgImage = context.createCGImage(self, from: self.extent)!
        let uiimage = UIImage(cgImage: cgImage)
        let image = Image(decorative: cgImage, scale: 1, orientation: .right)
        return (uiimage, image)
    }
}

fileprivate let logger = Logger(subsystem: "com.apple.swiftplaygroundscontent.capturingphotos", category: "DataModel")
