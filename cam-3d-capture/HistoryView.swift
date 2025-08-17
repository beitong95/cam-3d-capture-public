//
//  HistoryView.swift
//  cam-3d-capture
//
//  Created by Beitong Tian on 9/28/23.
//

import Foundation
import SwiftUI
import os.log
import UIKit
import ZIPFoundation


struct HistoryView: View {
    var url: URL
    @State var urls: [URL] = []
    @EnvironmentObject var fileController: FileController
    @State private var showAlert = false
    @State var showLoadWorldAlert = false
    @EnvironmentObject var model: DataModel
    @State var isButtonShow = false
    @State var isZipButtonShow = false
    @State var mapURL = URL(string: "")
    
    var body: some View {
        ZStack {
            VStack {
                List {
                    ForEach(urls, id: \.self) { url in
                        if url.pathExtension == "jpg" {
                            NavigationLink(url.lastPathComponent, destination: ImageView(url: url))
                        } else if url.pathExtension == "txt" {
                            NavigationLink(url.lastPathComponent, destination: TextView(url: url))
                        }
                        else if url.pathExtension == "arexperience" {
                            Text(url.lastPathComponent)
                        }
                        else {
                            NavigationLink(url.lastPathComponent, destination: HistoryView(url: url))
                        }
                    }
                }
                .onAppear {
                    urls = fileController.getContentsOfDirectory(url: url)
                    isButtonShow = urls.contains { url in
                        return url.absoluteString.contains("map.arexperience")
                    }
                    isZipButtonShow = urls.contains { url in
                        return url.absoluteString.contains("calibration")
                    }
                    if let _mapURL = urls.first(where: { $0.absoluteString.contains("map.arexperience") }) {
                        mapURL = _mapURL
                        //                        print(mapURL)
                    }
                }
                .navigationTitle(url.lastPathComponent)
                .navigationBarTitleDisplayMode(.inline)
                
                .toolbar {
                    ToolbarItemGroup {
                        Button {
                            let activityViewController = UIActivityViewController(activityItems: [url], applicationActivities: [])
                            UIApplication.shared.windows.first?.rootViewController?.present(activityViewController, animated: true, completion: nil)
                        } label: {
                            Image(systemName: "square.and.arrow.up")
                                .font(.body) // Adjust the icon size as needed
                                .foregroundColor(.blue) // Adjust the icon color
                        }
                        Button {
                            showAlert = true
                        } label: {
                            Image(systemName: "trash.fill")
                                .font(.body) // Adjust the icon size as needed
                                .foregroundColor(.red) // Adjust the icon color
                        }
                        .alert("Remove all contents", isPresented: $showAlert) {
                            Button("Cancel") {}
                            Button("OK") {
                                try? FileManager.default.removeItem(at: url)
                                urls = fileController.getContentsOfDirectory(url: url)
                            }
                        } message: {
                            Text("Do you want to remove the content in the current folder?")
                        }
                    }
                }
                VStack{
                    if isButtonShow {
                        Button("Apply this model") {
                            //                    showLoadWorldAlert.toggle()
                            model.isResetWorldEnabled = false
                            if let mapURL = mapURL {
                                model.loadPreviousWorld(url: mapURL)
                            }
                            showLoadWorldAlert = true
                            DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
                                showLoadWorldAlert = false
                            }
                        }
                    }
//                    if isZipButtonShow {
//                        Button("Zip the data") {
//                            let zipFileName = url.lastPathComponent + ".zip"
//                            let zipDestinationURL = FileManager.default.temporaryDirectory.appendingPathComponent(zipFileName)
//                            
//                            // Remove existing zip if it exists
//                            try? FileManager.default.removeItem(at: zipDestinationURL)
//                            
//                            do {
//                                let archive = try Archive(url: zipDestinationURL, accessMode: .create)
//                                
//                                let resourceKeys: [URLResourceKey] = [.isDirectoryKey]
//                                let enumerator = FileManager.default.enumerator(at: url, includingPropertiesForKeys: resourceKeys)!
//                                
//                                for case let fileURL as URL in enumerator {
//                                    let resourceValues = try fileURL.resourceValues(forKeys: Set(resourceKeys))
//                                    if resourceValues.isDirectory == true { continue }
//                                    
//                                    let relativePath = fileURL.path.replacingOccurrences(of: url.path + "/", with: "")
//                                    try archive.addEntry(with: relativePath, fileURL: fileURL)
//                                }
//                                
//                                // Present share sheet
//                                let activityViewController = UIActivityViewController(activityItems: [zipDestinationURL], applicationActivities: [])
//                                UIApplication.shared.windows.first?.rootViewController?.present(activityViewController, animated: true, completion: nil)
//                                
//                            } catch {
//                                print("Zipping failed: \(error)")
//                            }
//                        }
                        
                        
                        
//                    }
                }
            }
//            .alert(isPresented: $showAlert) {
//                // Create and configure the alert
//                Alert(
//                    title: Text("Remove all contents"),
//                    message: Text("Do you want to remove the content in the current folder?"),
//                    primaryButton: .default(Text("OK")) {
//                        try? FileManager.default.removeItem(at: url)
//                        urls = fileController.getContentsOfDirectory(url: url)
//                    },
//                    secondaryButton: .cancel()
//                )
//            }
            if showLoadWorldAlert {
                RoundedRectangle(cornerRadius: 3)
                    .foregroundColor(Color.gray)
                    .frame(width: 100, height: 30)
                    .overlay(
                        VStack {
                            Text("Map Applied").font(.footnote)
                        }
                    )
            }
        }
    }
    
    private func TextView(url: URL) -> some View {
        var text = "Read Fail"
        do {
            text = try String(contentsOf: url, encoding: .utf8)
        }
        catch {
        }
        return HStack {
            VStack(alignment: .leading) {
                Text(text)
                    .font(.system(size: 10))
                Spacer()
            }
            Spacer()
        }
    }
    
    private func ImageView(url: URL) -> some View {
        GeometryReader { geometry in
            AsyncImage(url: url) { image in
                image.resizable().aspectRatio(contentMode: .fit)
            } placeholder: {
                ProgressView()
            }
            .frame(width: geometry.size.width, height: geometry.size.height)
        }
    }
}


