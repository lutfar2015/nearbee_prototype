import Flutter
import Security
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "NearBeeSecureStorage")
    let channel = FlutterMethodChannel(
      name: "nearbee/secure_storage",
      binaryMessenger: registrar.messenger()
    )
    channel.setMethodCallHandler { call, result in
      guard let arguments = call.arguments as? [String: String] else {
        if call.method == "clear" {
          self.clearSecureValues(result: result)
          return
        }
        result(FlutterError(code: "invalid_arguments", message: "Invalid secure storage arguments.", details: nil))
        return
      }

      switch call.method {
      case "read":
        guard let key = arguments["key"] else {
          result(FlutterError(code: "invalid_key", message: "A storage key is required.", details: nil))
          return
        }
        self.readSecureValue(key: key, result: result)
      case "write":
        guard let key = arguments["key"], let value = arguments["value"] else {
          result(FlutterError(code: "invalid_value", message: "A key and value are required.", details: nil))
          return
        }
        self.writeSecureValue(key: key, value: value, result: result)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  private func secureQuery(key: String? = nil) -> [String: Any] {
    var query: [String: Any] = [
      kSecClass as String: kSecClassGenericPassword,
      kSecAttrService as String: Bundle.main.bundleIdentifier ?? "com.nearbee.nearbee",
    ]
    if let key {
      query[kSecAttrAccount as String] = key
    }
    return query
  }

  private func readSecureValue(key: String, result: FlutterResult) {
    var query = secureQuery(key: key)
    query[kSecReturnData as String] = true
    query[kSecMatchLimit as String] = kSecMatchLimitOne
    var item: CFTypeRef?
    let status = SecItemCopyMatching(query as CFDictionary, &item)
    if status == errSecItemNotFound {
      result(nil)
    } else if status == errSecSuccess, let data = item as? Data,
              let value = String(data: data, encoding: .utf8) {
      result(value)
    } else {
      result(FlutterError(code: "secure_storage_failure", message: "Secure storage read failed.", details: status))
    }
  }

  private func writeSecureValue(key: String, value: String, result: FlutterResult) {
    let query = secureQuery(key: key)
    let data = Data(value.utf8)
    let updateStatus = SecItemUpdate(
      query as CFDictionary,
      [kSecValueData as String: data] as CFDictionary
    )
    if updateStatus == errSecSuccess {
      result(nil)
      return
    }

    var item = query
    item[kSecValueData as String] = data
    item[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
    let status = SecItemAdd(item as CFDictionary, nil)
    if status == errSecSuccess {
      result(nil)
    } else {
      result(FlutterError(code: "secure_storage_failure", message: "Secure storage write failed.", details: status))
    }
  }

  private func clearSecureValues(result: FlutterResult) {
    let status = SecItemDelete(secureQuery() as CFDictionary)
    if status == errSecSuccess || status == errSecItemNotFound {
      result(nil)
    } else {
      result(FlutterError(code: "secure_storage_failure", message: "Secure storage clear failed.", details: status))
    }
  }
}
