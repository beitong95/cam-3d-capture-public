/*
See the License.txt file for this sample’s licensing information.
*/

import SwiftUI

struct ViewfinderView: View {
    @Binding var image: Image?
    
    var body: some View {
        GeometryReader { geometry in
            if let image = image {
                image
                    .resizable() // SwiftUI can scale the image to fit in the UI
                    .aspectRatio(contentMode: .fit) // This setting ensures you capture what you see in the viewfinder.
                    .frame(width: geometry.size.width, height: geometry.size.height, alignment: .center)
            }
        }
    }
}
