//
//  ContentView.swift
//  cam-3d-capture
//
//  Created by Beitong Tian on 9/26/23.
//

import SwiftUI
import AVFoundation

struct CameraView: View {
    @State private var mode = "video"
    @State private var isShowingSettingSheet = false
    @EnvironmentObject var model: DataModel
    @EnvironmentObject var mqttManager: MQTTManager

    
    private static let barHeightFactor = 0.10
    var body: some View {

        GeometryReader { geometry in
            VStack {
                Text("AR Tracking State: \(model.camera.getCurrentARState)").font(.system(size: 10, weight: .bold))
                ZStack(alignment: .topLeading) {
                    ViewfinderView(image:  $model.viewfinderImage)
                    VStack {
                        Text("Device List")
                        Text(mqttManager.connectedDevicesString).font(.system(size: 12, weight: .bold, design: .monospaced))
                        Text("Position")
                        Text(model.extrinsicMatrixStr).font(.system(size: 12, weight: .bold, design: .monospaced)) // use monospaced to make each digit has the same width
                        Text(model.fileCountStr).font(.system(size: 12, weight: .bold, design: .monospaced))
                            .foregroundStyle(model.fileCountWarning ? .red: .white)
                    }
                        .foregroundColor(.white)
                        .background(Color.black.opacity(0.5))
                }
//                    recordingModeView()
//                        .frame(width: geometry.size.width, height: geometry.size.height * Self.barHeightFactor/2, alignment:.center)
                buttonsView()
                    .frame(width: geometry.size.width, height: geometry.size.height * Self.barHeightFactor, alignment:.center)
            }
        }

        .navigationTitle("Data Collection")
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarHidden(false)
        .statusBar(hidden: true)
        .navigationBarItems(trailing:
            Button(action: {
                // Add your settings action here
                isShowingSettingSheet.toggle()
                print("Settings tapped!")
            }) {
                Image(systemName: "gear")
                    .imageScale(.large)
                    .padding()
            }
            .sheet(isPresented: $isShowingSettingSheet) {
                // Content of your sheet view goes here
                SettingView(isResetWorldEnabled: $model.isResetWorldEnabled, recordingName: $model.recordingName, mqttBrokerAddress: $model.mqttBrokerAddress, saveFrameInterval: $model.saveFrameInterval)
            }
        )
//        .gesture(
//            DragGesture()
//                .onEnded { gesture in
//                    if gesture.translation.width < -100 {
//                        // left swipe
//                        if self.mode == "video" {
//                            self.mode = "photo"
//                        }
//                    } else if gesture.translation.width > 100 {
//                        // right swipe
//                        if self.mode == "photo" {
//                            self.mode = "video"
//                        }
//                    }
//                }
//        )
    }
    
//    private func recordingModeView() -> some View {
//        HStack(spacing: 30) {
//            Spacer()
//            Text("video")
//                .font(.system(size: 15, weight: .bold))
//                .foregroundColor(self.mode == "video" ? .yellow : .white)
//            Text("photo")
//                .font(.system(size: 15, weight: .bold))
//                .foregroundColor(self.mode == "photo" ? .yellow : .white)
//            Spacer()
//        }
//    }
    
    
    private func buttonsView() -> some View {
        HStack(spacing: 40) {
            Spacer()
//            NavigationLink {
//                PhotoCollectionView(photoCollection: model.photoCollection)
//                    .onAppear {
//                        model.camera.isPreviewPaused = true
//                    }
//                    .onDisappear {
//                        model.camera.isPreviewPaused = false
//                    }
//            } label: {
//                Label {
//                    Text("Gallery")
//                } icon: {
//                    ThumbnailView(image: model.thumbnailImage)
//                }
//            }
            
            NavigationLink {
                HistoryView(url: model.path)
                    .onAppear {
                        model.camera.isPreviewPaused = true
                    }
                    .onDisappear {
                        model.camera.isPreviewPaused = false
                    }
            } label: {
                Text("History")
            }
            
            Button {
                if self.mode == "video" && model.camera.isTakingVideo == false {
                    model.updateDataFolder() // create a new folder
                    model.startTakingVideo()
                    mqttManager.startRecording(currentFolderPath: model.currnetFolderPath)
                }
                else if self.mode == "video" && model.camera.isTakingVideo == true {
                    mqttManager.stopRecording()
                    model.stopTakingVideo()
                }
                
//                if self.mode == "photo" {
//                    model.camera.takePhoto()
//                }
//                else if self.mode == "video" && model.camera.isTakingVideo == false {
//                    print("start video")
//                    model.updateDataFolder() // create a new folder
//                    model.camera.isTakingVideo = true // start the stream
//                }
//                else if self.mode == "video" && model.camera.isTakingVideo == true {
//                    model.camera.isTakingVideo = false // stop the stream
//                    print("stop video")
//                }
            } label: {
                Label {
                    Text("Take Photo")
                } icon: {
                    ZStack {
                        Circle()
                            .strokeBorder(self.model.camera.isTakingVideo ? .red : .white, lineWidth: 3)
                            .frame(width: 40, height: 40)
                        Circle()
                            .fill(self.model.camera.isTakingVideo ? .red : .white)
                            .frame(width: 30, height: 30)
                    }
                }
            }
            
            Button {
                model.updateFileCounterStr()
                mqttManager.connectAndPublish()
            } label: {
                Image(systemName: "list.number")
                    .imageScale(.large)
                    .padding()
            }
            
//            Button {
//                model.camera.switchCaptureDevice()
//            } label: {
//                if model.camera.captureDeviceName == "Back Camera" {
//                    Text("  Wide")
//                        .font(.system(size: 15, weight: .bold))
//                        .foregroundColor(.white)
//                }
//                else if model.camera.captureDeviceName == "Back Dual Wide Camera" {
//                    Text("Linear")
//                        .font(.system(size: 15, weight: .bold))
//                        .foregroundColor(.white)
//                }
//
//            }
            
            Spacer()
        
        }
        .buttonStyle(.plain)
        .labelStyle(.iconOnly)
    }
    
}
