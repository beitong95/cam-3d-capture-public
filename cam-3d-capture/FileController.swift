//
//  FileController.swift
//  cam-3d-capture
//
//  Created by Beitong Tian on 9/28/23.
//

import Foundation
class FileController: ObservableObject {
    func getContentsOfDirectory(url: URL) -> [URL] {
        do {
            return try FileManager.default.contentsOfDirectory(at: url, includingPropertiesForKeys: nil).sorted {
                $0.absoluteString < $1.absoluteString
            }
        } catch {
            print(error)
            return []
        }
    }
}
