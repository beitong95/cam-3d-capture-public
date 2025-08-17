//
//  MQTTManager.swift
//  cam-3d-capture
//
//  Created by Beitong Tian on 3/20/25.
//
import Foundation
import CocoaMQTT
import Combine

class MQTTManager: ObservableObject {

    private var mqtt: CocoaMQTT?
    private var brokerAddress: String
    private var connectedDevicesTimestamps: [String: Date] = [:]
    private var cleanupTimer: Timer?

    @Published var receivedMessage: String = "no message"
    @Published var connectedDevicesString: String = ""

    init(broker: String = "test.mosquitto.org") {
        self.brokerAddress = broker
        setupMQTT()
        startCleanupTimer()
    }
    
    deinit {
        cleanupTimer?.invalidate()
    }

    private func setupMQTT() {
        let clientID = "CocoaMQTT-" + String(ProcessInfo().processIdentifier)
        print("Client ID: \(clientID)")

        mqtt = CocoaMQTT(clientID: clientID, host: brokerAddress, port: 1883)
        mqtt?.keepAlive = 60
        mqtt?.connect()
        
        mqtt?.didConnectAck = { _, _ in
            print("connected")
            self.mqtt?.subscribe([("/controlIphone/1", .qos1)])
            self.mqtt?.subscribe([("testtbt", .qos1)])
        }

        mqtt?.didSubscribeTopics = { _, dict, _ in
            print("subscribed: \(dict)")
        }

        mqtt?.didReceiveMessage = { _, message, _ in
            guard let messageText = message.string else { return }
            self.receivedMessage = messageText
            print("Received message: \(messageText)")

            if messageText.contains("connected") {
                let components = messageText.components(separatedBy: " ")
                if components.count >= 2 {
                    let deviceName = components[0]
                    self.connectedDevicesTimestamps[deviceName] = Date()
                    self.updateConnectedDevicesString()
                }
            }
        }
        
        mqtt?.didPublishMessage = { _, message, id in
            print("Published message: \(message.string ?? ""), id: \(id)")
        }
    }
    
    func reconnect(to newBroker: String) {
        print("Reconnecting to new broker: \(newBroker)")
        mqtt?.disconnect()
        brokerAddress = newBroker
        setupMQTT()
    }

    func connectAndPublish() {
        publishMessage()
    }

    func startRecording(currentFolderPath: String) {
        mqtt?.publish("controlRPI_tbt", withString: "start,\(currentFolderPath)", qos: .qos1)
    }

    func stopRecording() {
        mqtt?.publish("controlRPI_tbt", withString: "stop", qos: .qos1)
    }
    
    private func publishMessage() {
        mqtt?.publish("controlRPI_tbt", withString: "123", qos: .qos1)
    }

    private func startCleanupTimer() {
        cleanupTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { _ in
            let now = Date()
            let timeout: TimeInterval = 10.0
            var removed = false

            for (device, timestamp) in self.connectedDevicesTimestamps {
                if now.timeIntervalSince(timestamp) > timeout {
                    print("Removing inactive device: \(device)")
                    self.connectedDevicesTimestamps.removeValue(forKey: device)
                    removed = true
                }
            }

            if removed {
                self.updateConnectedDevicesString()
            }
        }
    }

    private func updateConnectedDevicesString() {
        let deviceList = connectedDevicesTimestamps.keys.sorted()
        connectedDevicesString = deviceList.joined(separator: ", ")
        print("Connected devices: \(connectedDevicesString)")
    }
}
