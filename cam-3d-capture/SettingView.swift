//
//  SettingView.swift
//  cam-3d-capture
//
//  Created by Beitong Tian on 11/12/23.
//

import SwiftUI

struct SettingView: View {
    @Binding var isResetWorldEnabled: Bool
    @Binding var recordingName: String
    @Binding var mqttBrokerAddress: String
    @Binding var saveFrameInterval: String
    @State private var warningMessage: String? = nil

    let minInterval = 1
    let maxInterval = 30
    var body: some View {
        Form {
            Section(header: Text("AR Session"), footer: Text("Reset World: If enabled, reset world origin for every video capture.")) {
                Toggle("Reset World", isOn: $isResetWorldEnabled)
            }
            Section(header: Text("Recording Setting"), footer: Text("Set the next recording name. Default is just timestamp")) {
                TextField("Enter recording name prefix", text: $recordingName)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                TextField("Enter save interval", text: $saveFrameInterval)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                    .keyboardType(.numberPad) // Restricts to numeric input
                    .onChange(of: saveFrameInterval) { newValue in
                        validateInput()
                    }
                    .background(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(warningMessage == nil ? Color.gray : Color.red, lineWidth: 2)
                    )
                if let message = warningMessage {
                                Text(message)
                                    .foregroundColor(.red)
                                    .font(.caption)
                                    .padding(.top, 2)
                            }

            }
            Section(header: Text("MultiDevice Setting"), footer: Text("Setting for MultiDevice")) {
                TextField("Enter MQTT Broker Address", text: $mqttBrokerAddress)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
            }
        }
    }
    private func validateInput() {
        if let value = Int(saveFrameInterval) {
            if (minInterval...maxInterval).contains(value) {
                warningMessage = nil // Valid input, remove warning
            } else {
                warningMessage = "Value must be between \(minInterval) and \(maxInterval)."
            }
        } else if !saveFrameInterval.isEmpty {
            warningMessage = "Please enter a valid number."
        } else {
            warningMessage = nil
        }
    }
}

