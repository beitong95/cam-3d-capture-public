//
//  Camera.swift
//  cam-3d-capture
//
//  Created by Beitong Tian on 9/27/23.
//
/*
See the License.txt file for this sample’s licensing information.
*/

import AVFoundation
import CoreImage
import UIKit
import os.log
import ARKit

class Camera: NSObject {
    private var sessionQueue: DispatchQueue!
//    private let width: Int = 720 // set image size here 540
//    private let height: Int = 540
    private let width: Int = 1280 // set image size here 540
    private let height: Int = 720
    var arSessionConfiguration = ARWorldTrackingConfiguration()
    var arSession = ARSession()
        
    private var currentARState: ARCamera.TrackingState = .notAvailable
    
    var getCurrentARState: String {
        switch self.currentARState {
        case ARCamera.TrackingState.notAvailable: return "notAvailable"
        case ARCamera.TrackingState.limited(let reason): return "limited \(reason)"
        case ARCamera.TrackingState.normal: return "normal"
        }
    }
    
    
    private var addToDataCaptureStream: (((CIImage, simd_float3x3, simd_float4x4, Int, String)) -> Void)?

    
    var isPreviewPaused = false
    var isTakingVideo = false
    
    lazy var videoStream: AsyncStream<(CIImage, simd_float3x3, simd_float4x4, Int, String)> = { // lazy, will only be initialized when this variable is called
        AsyncStream { continuation in
            addToDataCaptureStream = { data in // when take video, disable the button
                if !self.isPreviewPaused {
                    continuation.yield((data.0, data.1, data.2, data.3, data.4))
                }
            }
        }
    }()
    
    override init() {
        super.init()
        initialize()
    }
    
    private func initialize() {
        sessionQueue = DispatchQueue(label: "session queue")
    }
    
    func resetSession() {
        arSessionConfiguration = ARWorldTrackingConfiguration()
        arSession = ARSession()
    }
    
    private func configureARSession(url: URL?, completionHandler: (_ success: Bool) -> Void) {
        var success = false
        
        defer {
            completionHandler(success)
        }
        
        // check if ARKit is supported
        if ARConfiguration.isSupported == false {
            logger.debug("AR is not supported on your device")
            return
        }
        for format in ARWorldTrackingConfiguration.supportedVideoFormats {
                print(format)
            }
        self.arSessionConfiguration.videoFormat = ARWorldTrackingConfiguration.supportedVideoFormats[5]
                
        // 2023-09-29 13:01:30.100396-0500 cam-3d-capture[7597:1422830] [Camera] <ARVideoFormat: 0x281ca7ca0 imageResolution=(1280, 720) pixelFormat=(420f) framesPerSecond=(30) captureDeviceType=AVCaptureDeviceTypeBuiltInWideAngleCamera captureDevicePosition=(1)>
        logger.debug("\(self.arSessionConfiguration.videoFormat.description)")

        // 0, The coordinate system's y-axis is parallel to gravity, and its origin is the initial position of the device.
        // https://developer.apple.com/documentation/arkit/arconfiguration/worldalignment/gravity
//        print("world alignment \(arSessionConfiguration.worldAlignment)")
        
        if let url = url {
            let worldMap: ARWorldMap = {
                guard let data = try? Data(contentsOf: url)
                    else { fatalError("Map data should already be verified to exist before Load button is enabled.") }
                do {
                    guard let worldMap = try NSKeyedUnarchiver.unarchivedObject(ofClass: ARWorldMap.self, from: data)
                        else { fatalError("No ARWorldMap in archive.") }
                    return worldMap
                } catch {
                    fatalError("Can't unarchive ARWorldMap from file data: \(error)")
                }
            }()
            self.arSessionConfiguration.initialWorldMap = worldMap
        }
        
        self.arSession.delegate = self
        self.arSession.delegateQueue = self.sessionQueue
        success = true
        
    }
    
    private func checkAuthorization() async -> Bool {
        
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            logger.debug("Camera access authorized.")
            return true
        case .notDetermined:
            logger.debug("Camera access not determined.")
            sessionQueue.suspend()
            let status = await AVCaptureDevice.requestAccess(for: .video)
            sessionQueue.resume()
            return status
        case .denied:
            logger.debug("Camera access denied.")
            return false
        case .restricted:
            logger.debug("Camera library access restricted.")
            return false
        @unknown default:
            return false
        }
    }
        
    func start(url: URL?) async {
        let authorized = await checkAuthorization()
        guard authorized else {
            logger.error("Camera access was not authorized.")
            return
        }
        
        sessionQueue.async { [self] in
            self.configureARSession(url: url) { success in
                guard success else { return }
                self.arSession.run(self.arSessionConfiguration, options: [.resetTracking, .removeExistingAnchors])
            }
        }
    }
    
    func stop() {
    }
}

extension Camera: ARSessionDelegate {
    func session(_ session: ARSession, didUpdate frame: ARFrame) {
        let cvPixelBuffer = frame.capturedImage
        let ciimage = CIImage(cvPixelBuffer: cvPixelBuffer)
        // https://stackoverflow.com/questions/52025727/does-arkit-consider-lens-distortion-in-iphone-and-ipad
        let instrinsics = frame.camera.intrinsics
        let extrinsics = frame.camera.transform.transpose
        self.currentARState = frame.camera.trackingState
        let timestampInMs = Int(Date().timeIntervalSince1970 * 1000)
        let ARStateStr = getCurrentARState
        addToDataCaptureStream?((ciimage, instrinsics, extrinsics, timestampInMs, ARStateStr))
    }
}

//fileprivate extension UIScreen {
//
//    var orientation: UIDeviceOrientation {
//        let point = coordinateSpace.convert(CGPoint.zero, to: fixedCoordinateSpace)
//        if point == CGPoint.zero {
//            return .portrait
//        } else if point.x != 0 && point.y != 0 {
//            return .portraitUpsideDown
//        } else if point.x == 0 && point.y != 0 {
//            return .landscapeRight //.landscapeLeft
//        } else if point.x != 0 && point.y == 0 {
//            return .landscapeLeft //.landscapeRight
//        } else {
//            return .unknown
//        }
//    }
//}

fileprivate let logger = Logger(subsystem: "com.apple.swiftplaygroundscontent.capturingphotos", category: "Camera")
